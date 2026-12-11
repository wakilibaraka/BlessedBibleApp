import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/models/pericope_entry.dart';
import 'package:the_blessed_bible/models/study_content_category.dart';
import 'package:the_blessed_bible/data/models/home_data.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/commentary_provider.dart';
import 'package:the_blessed_bible/state/pericopes_provider.dart';
import 'package:the_blessed_bible/state/search_engine.dart';
import 'package:the_blessed_bible/state/translation_provider.dart';

void main() {
  test('SearchEngine builds index and executes query', () async {
    final books = [
      BibleBook(
        name: 'Genesis',
        abbreviation: 'Gen',
        chapters: [
          BibleChapter(
            number: 1,
            verses: [
              BibleVerse(
                  number: 1,
                  text:
                      "In the beginning God created the heaven and the earth."),
            ],
          ),
        ],
      ),
      BibleBook(
        name: 'John',
        abbreviation: 'John',
        chapters: [
          BibleChapter(
            number: 3,
            verses: [
              BibleVerse(number: 16, text: "For God so loved the world..."),
            ],
          ),
        ],
      )
    ];

    final commentary = <CommentaryEntry>[
      CommentaryEntry(
        id: 'uriah',
        author: 'Uriah Smith',
        source: 'Daniel and the Revelation',
        scope: CommentaryScope(
            type: 'verse', book: 'Daniel', chapter: 1, verse: 1),
        text: 'This is a test commentary by Uriah.',
        category: StudyContentCategory.commentary,
      ),
      CommentaryEntry(
        id: 'egw',
        author: 'EGW',
        source: 'Unknown',
        scope: CommentaryScope(
            type: 'verse', book: 'Daniel', chapter: 1, verse: 1),
        text: 'This should also be indexed.',
        category: StudyContentCategory.commentary,
      ),
      CommentaryEntry(
        id: 'new',
        author: 'New Author',
        source: 'Simulated',
        scope: CommentaryScope(
            type: 'verse', book: 'Daniel', chapter: 1, verse: 1),
        text: 'Simulated new commentary entry.',
        category: StudyContentCategory.commentary,
      ),
    ];

    final notes = [
      PersonalNote('test-id-123', 'My Note',
          'This is a test note about creation.', '2026-07-26'),
    ];

    final baseIndexFuture = compute(
      buildIndexIsolate,
      IndexBuildArgs(books, null, commentary, [], []),
    );
    final engine = SearchEngine(
        bibleBooks: books, baseIndexFuture: baseIndexFuture, notes: notes);

    // Test 1: Verse text query
    final res1 = await engine.search('beginning');
    expect(res1.isNotEmpty, isTrue);
    expect(res1.first.title, 'Genesis 1:1');

    // Test 2: Reference query
    final res2 = await engine.search('John 3:16');
    expect(res2.isNotEmpty, isTrue);
    expect(res2.first.type, SearchResultType.reference);

    // Test 3: Commentary query (Uriah)
    final res3 = await engine.search('uriah');
    expect(res3.isNotEmpty, isTrue);
    expect(res3.first.type, SearchResultType.commentary);

    // Test 4: EGW query (should be indexed now)
    final res4 = await engine.search('indexed');
    expect(res4.isNotEmpty, isTrue);
    expect(res4.first.type, SearchResultType.commentary);

    // Test 5: Simulated new author commentary
    final resNew = await engine.search('simulated');
    expect(resNew.isNotEmpty, isTrue);
    expect(resNew.first.type, SearchResultType.commentary);
    expect(resNew.first.subtitle, 'New Author Commentary');

    // Test 6: Note query
    final res5 = await engine.search('creation');
    expect(res5.isNotEmpty, isTrue);
    expect(res5.first.type, SearchResultType.note);
  });

  test('SearchWorker runs multiple queries in a resident isolate', () async {
    final books = [
      BibleBook(
        name: 'Genesis',
        abbreviation: 'Gen',
        chapters: [
          BibleChapter(
            number: 1,
            verses: [
              BibleVerse(
                number: 1,
                text: 'In the beginning God created the heaven and the earth.',
              ),
            ],
          ),
        ],
      ),
    ];
    final worker = await SearchWorker.spawn(
      IndexBuildArgs(books, null, const [], const [], const []),
    );
    addTearDown(worker.dispose);

    final engine = SearchEngine(
      bibleBooks: books,
      workerFuture: Future.value(worker),
    );
    final first = await engine.search('beginning');
    final second = await engine.search('created');
    expect(first.map((r) => r.title), contains('Genesis 1:1'));
    expect(second.map((r) => r.title), contains('Genesis 1:1'));
  });

  test('SearchWorker.dispose wakes in-flight queries with an empty list',
      () async {
    final books = [
      BibleBook(
        name: 'Genesis',
        abbreviation: 'Gen',
        chapters: [
          BibleChapter(
            number: 1,
            verses: [
              BibleVerse(
                number: 1,
                text: 'In the beginning God created the heaven and the earth.',
              ),
            ],
          ),
        ],
      ),
    ];
    final worker = await SearchWorker.spawn(
      IndexBuildArgs(books, null, const [], const [], const []),
    );

    final pending = worker.search(
      query: 'beginning',
      notes: const [],
      includeOt: true,
      includeNt: true,
      includeCommentary: false,
      includeNotes: false,
      exactMatch: false,
    );
    worker.dispose();

    final results = await pending.timeout(const Duration(seconds: 2));
    expect(results, isEmpty);
  });

  test('searchWorkerProvider handles disposal mid-async cleanly', () async {
    final books = [
      BibleBook(
        name: 'Genesis',
        abbreviation: 'Gen',
        chapters: [
          BibleChapter(
            number: 1,
            verses: [
              BibleVerse(
                number: 1,
                text: 'In the beginning God created the heaven and the earth.',
              ),
            ],
          ),
        ],
      ),
    ];

    final versesCompleter = Completer<List<Map<String, dynamic>>>();
    var loadCalled = false;
    final uncaughtErrors = <Object>[];

    await runZonedGuarded(() async {
      final container = ProviderContainer(overrides: [
        bibleProvider.overrideWith(() => _StubBibleNotifier(books)),
        activeTranslationProvider.overrideWith(_StubTranslationNotifier.new),
        commentaryProvider.overrideWith(_StubCommentaryNotifier.new),
        pericopesProvider.overrideWith(_StubPericopesNotifier.new),
        searchWorkerVerseLoaderProvider.overrideWithValue((_) {
          loadCalled = true;
          return versesCompleter.future;
        }),
      ]);

      final sub = container.listen(searchWorkerProvider, (_, __) {});
      await pumpEventQueue();
      expect(loadCalled, isTrue);

      container.dispose();
      sub.close();
      versesCompleter.complete(const []);
      await pumpEventQueue();
    }, (error, _) {
      uncaughtErrors.add(error);
    });

    expect(uncaughtErrors, isEmpty);
  });
}

class _StubBibleNotifier extends BibleNotifier {
  _StubBibleNotifier(this._books);
  final List<BibleBook> _books;

  @override
  BibleState build() => BibleState(books: _books);
}

class _StubTranslationNotifier extends TranslationNotifier {
  @override
  String build() => 'kjv';
}

class _StubCommentaryNotifier extends CommentaryNotifier {
  @override
  Future<List<CommentaryEntry>> build() async => const [];
}

class _StubPericopesNotifier extends PericopesNotifier {
  @override
  Map<String, List<PericopeEntry>> build() => const {};
}
