// The compact commentary sheet: its header names the chapter once (the verse
// reference belongs to the pull-quote, which scrolls with the study), and in
// chapter mode every entry says which verse it is about, so consecutive studies
// for neighbouring verses are not mistaken for duplicates.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/models/study_content_category.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/commentary_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/widgets/commentary_view.dart';

const _verse2 = 'To whom also Abraham gave a tenth part of all.';
const _verse26 = 'And they shall pollute the sanctuary of strength.';
const _verse27 = 'And both these kings hearts shall be to do mischief.';

class _FakeBible extends BibleNotifier {
  @override
  BibleState build() => BibleState(books: [
        BibleBook(name: 'Hebrews', abbreviation: 'Heb', chapters: [
          BibleChapter(number: 7, verses: [
            BibleVerse(number: 1, text: 'For this Melchizedek, king of Salem.'),
            BibleVerse(number: 2, text: _verse2),
          ]),
        ]),
        BibleBook(name: 'Daniel', abbreviation: 'Dan', chapters: [
          for (var n = 1; n <= 11; n++)
            BibleChapter(number: n, verses: [
              if (n < 11) BibleVerse(number: 1, text: 'Chapter $n verse one.'),
              if (n == 11) ...[
                BibleVerse(number: 26, text: _verse26),
                BibleVerse(number: 27, text: _verse27),
              ],
            ]),
        ]),
      ]);
}

CommentaryEntry _entry({
  required String id,
  required String book,
  required int chapter,
  required int verse,
  required String text,
  String type = 'verse',
  StudyContentCategory category = StudyContentCategory.commentary,
}) =>
    CommentaryEntry(
      id: id,
      author: 'Robert Jamieson, A. R. Fausset and David Brown',
      source: 'Commentary Critical and Explanatory on the Whole Bible (1871)',
      scope: CommentaryScope(
          type: type, book: book, chapter: chapter, verse: verse),
      text: text,
      category: category,
    );

class _FakeCommentary extends CommentaryNotifier {
  _FakeCommentary(this.entries);
  final List<CommentaryEntry> entries;

  @override
  Future<List<CommentaryEntry>> build() async => entries;
}

Future<void> _pumpSheet(
  WidgetTester tester, {
  required List<CommentaryEntry> entries,
  required String book,
  required int chapter,
  int? verse,
  String? verseText,
  StudySheetTab initialTab = StudySheetTab.commentary,
  bool chapterOnly = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      bibleProvider.overrideWith(_FakeBible.new),
      commentaryProvider.overrideWith(() => _FakeCommentary(entries)),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme(16),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: SizedBox(
          height: 700,
          child: CommentaryView(
            book: book,
            chapter: chapter,
            verse: verse,
            verseText: verseText,
            isCompact: true,
            initialTab: initialTab,
            chapterOnly: chapterOnly,
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('compact header names the chapter; the verse sits on the card',
      (tester) async {
    await _pumpSheet(
      tester,
      entries: [
        _entry(
            id: 'jfb-58-7-2',
            book: 'Hebrews',
            chapter: 7,
            verse: 2,
            text: 'Melchizedek--king of righteousness.\n\n'
                'Abraham gave him the tenth.'),
      ],
      book: 'Hebrews',
      chapter: 7,
      verse: 2,
      verseText: _verse2,
    );

    // One chapter heading, one verse reference — not two pills saying 7:2.
    expect(find.text('Hebrews 7'), findsOneWidget);
    expect(find.text('Hebrews 7:2'), findsOneWidget);
    expect(find.text('1 entry'), findsOneWidget);
    expect(find.text('Melchizedek'), findsNothing);
    expect(
        find.textContaining('Abraham gave him the tenth.', findRichText: true),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Word Study tab shows terms and hides commentary prose',
      (tester) async {
    await _pumpSheet(
      tester,
      entries: [
        _entry(
            id: 'jfb-58-7-2',
            book: 'Hebrews',
            chapter: 7,
            verse: 2,
            text: 'Melchizedek--king of righteousness.\n\n'
                'Abraham gave him the tenth.'),
      ],
      book: 'Hebrews',
      chapter: 7,
      verse: 2,
      verseText: _verse2,
      initialTab: StudySheetTab.wordStudy,
    );

    expect(find.text('Melchizedek'), findsOneWidget);
    expect(find.textContaining('king of righteousness', findRichText: true),
        findsOneWidget);
    expect(
        find.textContaining('Abraham gave him the tenth.', findRichText: true),
        findsNothing);
    expect(find.text('1 term'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chapter mode labels each entry with its verse', (tester) async {
    await _pumpSheet(
      tester,
      entries: [
        _entry(
            id: 'dan-11-26',
            book: 'Daniel',
            chapter: 11,
            verse: 26,
            text: 'The first study in the chapter.'),
        _entry(
            id: 'dan-11-27',
            book: 'Daniel',
            chapter: 11,
            verse: 27,
            text: 'The second study in the chapter.'),
      ],
      book: 'Daniel',
      chapter: 11,
    );

    expect(find.text('Verse 26'), findsOneWidget);
    expect(find.text('Verse 27'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'verse sheet hides chapter studies and shows Bookmark and Share actions',
      (tester) async {
    await _pumpSheet(
      tester,
      entries: [
        _entry(
            id: 'heb-7-2',
            book: 'Hebrews',
            chapter: 7,
            verse: 2,
            text: 'Verse two study.'),
        _entry(
            id: 'heb-7-ch',
            book: 'Hebrews',
            chapter: 7,
            verse: 1,
            type: 'chapter',
            text: 'Chapter overview study.'),
        _entry(
            id: 'heb-7-2-dev',
            book: 'Hebrews',
            chapter: 7,
            verse: 2,
            text: 'Devotional note that must stay out of commentary.',
            category: StudyContentCategory.devotional),
      ],
      book: 'Hebrews',
      chapter: 7,
      verse: 2,
      verseText: _verse2,
    );

    expect(find.text('1 entry'), findsOneWidget);
    expect(find.textContaining('Verse two study', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('Chapter overview study', findRichText: true),
        findsNothing);
    expect(find.textContaining('Devotional note', findRichText: true),
        findsNothing);
    expect(find.byTooltip('Copy'), findsNothing);
    expect(find.byTooltip('Bookmark commentary'), findsOneWidget);
    expect(find.byTooltip('Share'), findsOneWidget);
    expect(find.byTooltip('Expand to full screen'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'definition-only verse opens Word study instead of empty commentary',
      (tester) async {
    await _pumpSheet(
      tester,
      entries: [
        _entry(
            id: 'heb-7-2',
            book: 'Hebrews',
            chapter: 7,
            verse: 2,
            text: 'gave--a gloss for this verse.'),
      ],
      book: 'Hebrews',
      chapter: 7,
      verse: 2,
      verseText: _verse2,
    );

    expect(find.text('1 term'), findsOneWidget);
    expect(find.text('gave'), findsOneWidget);
    expect(find.textContaining('a gloss for this verse.', findRichText: true),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('heavy chapter switches tabs and scrolls without error',
      (tester) async {
    final entries = [
      for (var verse = 1; verse <= 2; verse++)
        for (var i = 0; i < 60; i++)
          _entry(
              id: 'heb-7-$verse-$i',
              book: 'Hebrews',
              chapter: 7,
              verse: verse,
              text: i.isEven
                  ? 'Term $verse$i--a short gloss.'
                  : 'Prose study $verse$i with enough words to read.'),
    ];
    await _pumpSheet(
      tester,
      entries: entries,
      book: 'Hebrews',
      chapter: 7,
    );

    await tester.tap(find.byKey(const ValueKey('study_tab_word_study')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Term 10'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('study_tab_commentary')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Hebrews 7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chapter-only sheet shows chapter commentary, not verse entries',
      (tester) async {
    await _pumpSheet(
      tester,
      entries: [
        _entry(
            id: 'heb-7-2',
            book: 'Hebrews',
            chapter: 7,
            verse: 2,
            text: 'Verse two study.'),
        _entry(
            id: 'heb-7-ch',
            book: 'Hebrews',
            chapter: 7,
            verse: 1,
            type: 'chapter',
            text: 'Chapter overview study.'),
      ],
      book: 'Hebrews',
      chapter: 7,
      chapterOnly: true,
    );

    expect(find.textContaining('Chapter overview study', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('Verse two study', findRichText: true),
        findsNothing);
    expect(tester.takeException(), isNull);
  });
}
