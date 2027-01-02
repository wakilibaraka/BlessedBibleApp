import 'dart:async';
import '../data/let_read.dart';
import '../utils/prose.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local_storage/preferences_service.dart';
import '../services/content_sync_service.dart';
import '../data/models/home_data.dart';
import 'notes_provider.dart';
import '../state/commentary_provider.dart';
import '../state/bible_provider.dart';
import '../data/models/bible_model.dart';
import '../models/commentary_entry.dart';
import '../models/study_content_category.dart';
import 'package:collection/collection.dart'; // for firstOrNull

// How much of a commentary entry the home card shows: a short paragraph
// rather than a single clipped line. The character budget keeps the card a
// predictable height across sources with very uneven sentence lengths.
const _snippetMaxSentences = 6;
const _snippetMaxChars = 420;

// A daily card is a reflection, not a cross-reference. The packs carry entries
// whose whole text is a pointer ("Job 37:10.", "(Ec 9:2).") or a single
// clipped line; those verses stay out of the pool rather than becoming a day's
// commentary that says almost nothing.
const _minVotdCommentaryChars = 200;

/// Excerpt of a commentary entry shown on the Verse-of-the-Day card: whole
/// sentences up to [_snippetMaxSentences] / [_snippetMaxChars], so the card
/// shows a paragraph instead of a clipped first line. Never cuts mid-word.
///
/// Sentences keep coming until the excerpt is at least
/// [_minVotdCommentaryChars] long, even past the length budget: a one-line
/// opening sentence followed by a long one used to leave a 65-character
/// "commentary" on the card, which read as a source that had nothing to say.
String extractVotdSnippet(String text) {
  // Join the packs' hard wraps before splitting sentences; otherwise the
  // excerpt carries source line breaks and stray bold markers.
  final plain = normalizeProse(text)
      .replaceAll('**', '')
      .replaceAll('__', '')
      // The packs print pauses as " ... " ("your faith ... vain--"); the
      // sentence splitter would read each stop as its own one-word sentence and
      // the card would open with stray dots. One ellipsis, then split.
      .replaceAll(RegExp(r'\s*\.{2,}\s*'), ' \u2026 ');
  // A stop keeps the quotes and brackets that close it, so "saved." does not
  // come back as "saved. " when the sentences are rejoined.
  final matches = RegExp(r'[^.!?]+[.!?]["\u201d)\]]*').allMatches(plain);
  if (matches.isEmpty) return plain;

  // The splitter breaks on every stop, so abbreviations such as "A.D. 508"
  // arrive as stubs ("A.", "D.", "508."). Fold a stub back into the
  // sentence it belongs to; otherwise one date eats three excerpt slots and
  // the card visibly stops mid-thought.
  final sentences = <String>[];
  for (final match in matches) {
    final fragment = match.group(0)!.trim();
    // A stop on its own (a lone period) is punctuation left over from the
    // split, not a sentence to fold in. Digits count: "508." belongs to
    // "A. D. 508" and must not be dropped.
    if (!RegExp(r'[A-Za-z0-9]').hasMatch(fragment)) continue;
    final words = fragment.split(RegExp(r'\s+'));
    final isStub = fragment.length <= 12 && words.length <= 2;
    if (sentences.isNotEmpty && isStub) {
      sentences[sentences.length - 1] = '${sentences.last} $fragment';
    } else {
      sentences.add(fragment);
    }
  }

  final buffer = StringBuffer();
  var taken = 0;
  for (final sentence in sentences) {
    if (taken == _snippetMaxSentences) break;
    // Always keep the first sentence; stop before exceeding the budget, but
    // only once the excerpt is long enough to read as a reflection.
    final overBudget = buffer.length + 1 + sentence.length > _snippetMaxChars;
    if (taken > 0 && overBudget && buffer.length >= _minVotdCommentaryChars) {
      break;
    }
    if (taken > 0) buffer.write(' ');
    buffer.write(sentence);
    taken++;
  }
  return buffer.toString();
}

final votdPoolProvider = Provider<List<VerseOfTheDay>>((ref) {
  final commentaryState = ref.watch(commentaryProvider);
  final bibleState = ref.watch(bibleProvider);

  final defaultFallback = [
    VerseOfTheDay(
      'Revelation 14:12',
      'Here is the patience of the saints: here are they that keep the commandments of God, and the faith of Jesus.',
      commentarySnippet: 'Here is the patience of the saints.',
    )
  ];

  if (commentaryState.isLoading ||
      bibleState.isLoading ||
      bibleState.books.isEmpty) {
    return defaultFallback;
  }

  final commentaries = commentaryState.value ?? [];

  // Lookups by name and number instead of scanning the whole Bible for every
  // entry. With ~22k verse entries the old scans (plus a duplicate check
  // over the growing pool and an excerpt per entry) took seconds on the UI
  // isolate, which is the freeze people saw right as Home appeared.
  final booksByName = <String, BibleBook>{
    for (final b in bibleState.books) b.name.toLowerCase(): b,
  };
  final versesByChapter = <BibleChapter, Map<int, BibleVerse>>{};
  BibleVerse? findVerse(String bookName, int chapterNum, int verseNum) {
    final book = booksByName[bookName.toLowerCase()];
    if (book == null) return null;
    final chapter =
        book.chapters.firstWhereOrNull((c) => c.number == chapterNum);
    if (chapter == null) return null;
    final verses = versesByChapter.putIfAbsent(
        chapter, () => {for (final v in chapter.verses) v.number: v});
    return verses[verseNum];
  }

  // Several packs can comment on the same verse, and the first one is often a
  // heading or a two-word pointer, which is why some days showed a single
  // clipped line. Keep the fullest entry per verse, then drop verses whose best
  // entry is still too short to be worth the card.
  //
  // Compare raw lengths here. Normalizing every one of the ~22k entries on the
  // UI isolate took seconds (a visible freeze when Home first opened); the
  // actual excerpt is normalized lazily only for the day's card.
  final fullest = <String, CommentaryEntry>{};
  final fullestLength = <String, int>{};

  for (final entry in commentaries) {
    final isDevotional = entry.category == StudyContentCategory.devotional;
    final isCommentary = entry.category == StudyContentCategory.commentary;
    if (!isDevotional && !isCommentary) continue;

    final scope = entry.scope;
    if (scope.type != 'verse' ||
        scope.book == null ||
        scope.chapter == null ||
        scope.verse == null) {
      continue;
    }

    final refStr = '${scope.book} ${scope.chapter}:${scope.verse}';
    final length = entry.text.length;
    if ((fullestLength[refStr] ?? -1) >= length) continue;
    fullest[refStr] = entry;
    fullestLength[refStr] = length;
  }

  final byReference = <String, VerseOfTheDay>{};
  for (final candidate in fullest.entries) {
    final refStr = candidate.key;
    final entry = candidate.value;
    if ((fullestLength[refStr] ?? 0) < _minVotdCommentaryChars) continue;

    final scope = entry.scope;
    final verse = findVerse(scope.book!, scope.chapter!, scope.verse!);
    if (verse == null || verse.text.isEmpty) continue;

    final source = entry.text;
    byReference[refStr] = VerseOfTheDay.lazy(
      refStr,
      verse.text,
      commentarySnippet: () => extractVotdSnippet(source),
      author: entry.author,
      sourceTitle: entry.source,
      isDevotional: entry.category == StudyContentCategory.devotional,
    );
  }

  final pool = byReference.values.toList();

  if (pool.isEmpty) return defaultFallback;

  // Sort to make it deterministic and readable
  pool.sort((a, b) => a.reference.compareTo(b.reference));
  return pool;
});

class VotdOverrideNotifier extends AsyncNotifier<Map<String, String>> {
  late final ContentSyncService<String> _syncService;

  @override
  Future<Map<String, String>> build() async {
    _syncService = ContentSyncService<String>(
      collectionName: 'VOTD',
      cacheFileName: 'votd_overrides.json',
      fromJson: (json) => json['reference'] as String,
      toJson: (ref) => {'reference': ref},
    );

    final localCache = await _syncService.loadLocalCache();

    // Fire and forget background sync
    unawaited(_syncService.syncDeltas((newCache) {
      state = AsyncData(newCache);
    }));

    return localCache;
  }
}

final votdOverrideProvider =
    AsyncNotifierProvider<VotdOverrideNotifier, Map<String, String>>(
        VotdOverrideNotifier.new);

class HomeNotifier extends Notifier<HomeData> {
  @override
  HomeData build() {
    final notes = ref.watch(notesProvider);
    return _fetchData(notes);
  }

  HomeData _fetchData(List<PersonalNote> notes) {
    final prefs = ref.watch(preferencesProvider);
    final overridesAsync = ref.watch(votdOverrideProvider);
    final overrides = overridesAsync.value ?? {};

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayString =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final overrideRef = overrides[todayString];
    final cacheDateKey =
        overrideRef != null ? '$todayString:$overrideRef' : todayString;

    // Fast path: if today's Verse of the Day is already cached in
    // SharedPreferences, return it immediately without loading the 18.3 MB
    // commentary dataset on Frame 1.
    //
    // Key versioned so a fix to how the excerpt is chosen reaches readers the
    // same day instead of after the cache rolls over at midnight.
    final cachedJson = prefs.getDailyCacheJson('votd_v2', cacheDateKey);
    if (cachedJson != null &&
        (cachedJson['text'] as String? ?? '').isNotEmpty) {
      final recentNotes = notes.reversed.take(3).toList();
      return HomeData(
        verseOfTheDay: VerseOfTheDay.fromJson(cachedJson),
        activeStudy: null,
        quickLinks: const ["John 3:16", "Psalm 23:1", "Hebrews 11:1"],
        recentNotes: recentNotes,
        mostReadVerses: const [],
      );
    }

    final pool = ref.watch(votdPoolProvider);
    final bibleState = ref.watch(bibleProvider);

    VerseOfTheDay votd = pool[votdIndexFor(pool.length, today)];

    if (overrideRef != null) {
      final pooledOverride = pool.firstWhereOrNull(
          (v) => v.reference.toLowerCase() == overrideRef.toLowerCase());
      if (pooledOverride != null) {
        votd = pooledOverride;
      } else {
        final books = bibleState.books;
        if (books.isNotEmpty) {
          final lastSpace = overrideRef.lastIndexOf(' ');
          if (lastSpace != -1) {
            final bookName = overrideRef.substring(0, lastSpace);
            final parts = overrideRef.substring(lastSpace + 1).split(':');
            if (parts.isNotEmpty) {
              final chapterNum = int.tryParse(parts[0]) ?? 1;
              final verseNum =
                  int.tryParse(parts.length > 1 ? parts[1] : '1') ?? 1;

              final book = books.firstWhereOrNull(
                  (b) => b.name.toLowerCase() == bookName.toLowerCase());
              if (book != null) {
                final chapter = book.chapters
                    .firstWhereOrNull((c) => c.number == chapterNum);
                if (chapter != null) {
                  final verse = chapter.verses
                      .firstWhereOrNull((v) => v.number == verseNum);
                  if (verse != null && verse.text.isNotEmpty) {
                    votd = VerseOfTheDay(overrideRef, verse.text);
                  }
                }
              }
            }
          }
        }
      }
    }

    // Persist today's resolved VOTD once the full pool has loaded so all
    // subsequent launches today render instantaneously without loading
    // commentaryProvider.
    if (pool.length > 1 && votd.text.isNotEmpty) {
      unawaited(
          prefs.saveDailyCacheJson('votd_v2', cacheDateKey, votd.toJson()));
    }

    // Show the 3 most recent notes
    final recentNotes = notes.reversed.take(3).toList();

    return HomeData(
      verseOfTheDay: votd,
      activeStudy: null,
      quickLinks: ["John 3:16", "Psalm 23:1", "Hebrews 11:1"],
      recentNotes: recentNotes,
      mostReadVerses: [],
    );
  }
}

final homeProvider = NotifierProvider<HomeNotifier, HomeData>(HomeNotifier.new);
