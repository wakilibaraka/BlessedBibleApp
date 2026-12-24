// Tappable scripture references as a reader meets them: in a commentary card
// and in the prose surface, including the print forms that used to stay dead
// text (an abbreviated book, a book-less "chap. 8:3", a bare "[Verse 26]" whose
// chapter the entry itself named earlier).

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/models/study_content_category.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/typography_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/theme/reading_tokens.dart';
import 'package:the_blessed_bible/ui/widgets/commentary_entry_card.dart';
import 'package:the_blessed_bible/ui/widgets/prose_text.dart';
import 'package:the_blessed_bible/ui/widgets/verse_link_text.dart';

/// Just enough of the canon to prove which passage a tap opens.
class _SampleBible extends BibleNotifier {
  @override
  BibleState build() {
    // Chapters are looked up by position, so the book carries 1..9.
    BibleChapter chapter(int number, Map<int, String> verses) => BibleChapter(
          number: number,
          verses: [
            for (final verse in verses.entries)
              BibleVerse(number: verse.key, text: verse.value),
          ],
        );
    return BibleState(books: [
      BibleBook(name: 'Hebrews', abbreviation: 'Hebrews', chapters: [
        for (var number = 1; number <= 9; number++)
          chapter(number, {
            if (number == 7) 1: 'Melchizedek met Abraham.',
            if (number == 8) 3: 'A better covenant.',
            if (number == 9) 24: 'He entered heaven itself.',
            if (number == 9) 26: 'He appeared to put away sin.',
          }),
      ]),
    ]);
  }
}

CommentaryEntry _entry(String text) => CommentaryEntry(
      id: 'heb-7-2',
      author: 'Robert Jamieson, A. Fausset and David Brown',
      source: 'Commentary Critical and Explanatory on the Whole Bible (1871)',
      scope:
          CommentaryScope(type: 'verse', book: 'Hebrews', chapter: 7, verse: 2),
      text: text,
      category: StudyContentCategory.commentary,
    );

Future<void> _pump(WidgetTester tester, Widget child) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      bibleProvider.overrideWith(_SampleBible.new),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme(16),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  ));
  await tester.pump();
}

/// The recognizer behind the link whose printed text is exactly [printed].
///
/// A link renders as consecutive leaf spans sharing one recognizer (the book,
/// the gap, the numbers), so a run of them spells the printed reference.
TapGestureRecognizer? _linkFor(WidgetTester tester, String printed) {
  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    final leaves = <TextSpan>[];
    rich.text.visitChildren((span) {
      if (span is TextSpan && span.text != null) leaves.add(span);
      return true;
    });
    for (var i = 0; i < leaves.length; i++) {
      final recognizer = leaves[i].recognizer;
      if (recognizer is! TapGestureRecognizer) continue;
      final run = StringBuffer();
      for (var j = i;
          j < leaves.length && identical(leaves[j].recognizer, recognizer);
          j++) {
        run.write(leaves[j].text);
      }
      if (run.toString() == printed) return recognizer;
    }
  }
  return null;
}

Future<void> _tapLink(WidgetTester tester, String printed) async {
  final recognizer = _linkFor(tester, printed);
  expect(recognizer, isNotNull, reason: '"$printed" is not a link');
  recognizer!.onTap!();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the commentary card links an abbreviated book reference',
      (tester) async {
    final tokens = AppTheme.lightTheme(16).extension<ReadingTokens>()!;
    await _pump(
      tester,
      CommentaryEntryCard(
        entry: _entry('The argument rests on Heb 7:1, as we have seen.'),
        typography: const TypographyState(),
        tokens: tokens,
        scopeLabel: 'Verse 2',
      ),
    );

    final semantics = tester.ensureSemantics();
    final labels = <String>[];
    void collect(SemanticsNode node) {
      node.visitChildren((child) {
        if (child.getSemanticsData().flagsCollection.isLink) {
          labels.add(child.label);
        }
        collect(child);
        return true;
      });
    }

    collect(tester.getSemantics(find.byType(VerseLinkText)));
    expect(labels, ['Hebrews 7, Verse 1']);
    semantics.dispose();
    await _tapLink(tester, 'Heb 7:1');
    expect(find.textContaining('Melchizedek met Abraham.'), findsOneWidget);
  });

  testWidgets('the prose surface links a book-less chap. N:V', (tester) async {
    await _pump(
      tester,
      ProseText(
        text: 'As in chap. 8:3, he speaks of a better covenant.',
        typography: const TypographyState(),
        accent: Colors.indigo,
        scopeBook: 'Hebrews',
        scopeChapter: 8,
      ),
    );

    await _tapLink(tester, 'chap. 8:3');
    expect(find.textContaining('A better covenant.'), findsOneWidget);
  });

  testWidgets('the prose surface links a bare verse to the chapter it named',
      (tester) async {
    await _pump(
      tester,
      ProseText(
        text: 'As Hebrews 9:24 says, he entered heaven itself. [Verse 26] '
            'shows what came of it.',
        typography: const TypographyState(),
        accent: Colors.indigo,
        scopeBook: 'Hebrews',
      ),
    );

    await _tapLink(tester, 'Verse 26');
    expect(find.textContaining('He appeared to put away sin.'), findsOneWidget);
  });

  testWidgets('without a scope the same prose keeps its references as text',
      (tester) async {
    await _pump(
      tester,
      ProseText(
        text: 'As in chap. 8:3, he speaks of a better covenant.',
        typography: const TypographyState(),
        accent: Colors.indigo,
      ),
    );

    expect(_linkFor(tester, 'chap. 8:3'), isNull,
        reason: 'a story or other unscoped surface must not invent a book');
  });
}
