// Verses that only carry word-study definitions show a Word study icon and
// open the Word Study tab, never an empty Commentary tab.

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
import 'package:the_blessed_bible/ui/screens/read_screen.dart';

class _TestBible extends BibleNotifier {
  @override
  BibleState build() => BibleState(books: [
        BibleBook(
          name: 'Genesis',
          abbreviation: 'Genesis',
          chapters: [
            BibleChapter(number: 1, verses: [
              BibleVerse(number: 1, text: 'In the beginning God created.'),
              BibleVerse(number: 2, text: 'And the earth was without form.'),
            ]),
          ],
        ),
      ]);
}

CommentaryEntry _entry(int verse, String text) => CommentaryEntry(
      id: 'gen-1-$verse',
      author: 'JFB',
      source: 'Commentary Critical and Explanatory on the Whole Bible (1871)',
      scope: CommentaryScope(
          type: 'verse', book: 'Genesis', chapter: 1, verse: verse),
      text: text,
      category: StudyContentCategory.commentary,
    );

class _TestCommentary extends CommentaryNotifier {
  @override
  Future<List<CommentaryEntry>> build() async => [
        _entry(1, 'created--made out of nothing.'),
        _entry(2, 'The earth was without form and empty.'),
      ];
}

void main() {
  testWidgets(
      'word-study-only verse uses the pen-commentary icon and opens Word study',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'default_start_tab': 1,
      'show_reading_tips': false,
      'read_settings_view_mode': 'full',
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        bibleProvider.overrideWith(_TestBible.new),
        commentaryProvider.overrideWith(_TestCommentary.new),
        jfbMarkersProvider.overrideWith((ref) async => <String>{}),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.lightTheme(1.0),
        home: const ReadScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.rate_review_rounded), findsOneWidget);
    expect(find.byIcon(Icons.library_books_rounded), findsOneWidget);

    final iconCenter = tester.getCenter(find.byIcon(Icons.rate_review_rounded));
    await tester.tapAt(iconCenter);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('1 term'), findsOneWidget);
    expect(find.text('created'), findsOneWidget);
    expect(find.textContaining('made out of nothing', findRichText: true),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
