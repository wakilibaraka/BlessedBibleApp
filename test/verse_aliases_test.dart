import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/widgets/verse_link_text.dart';
import 'package:the_blessed_bible/utils/passage.dart';
import 'package:the_blessed_bible/utils/verse_linker.dart';

List<String> _references(String text) {
  final refs = <String>[];
  VerseLinker.parse(
    text,
    recognizerBuilder: (reference) {
      refs.add(reference);
      return TapGestureRecognizer();
    },
  );
  return refs;
}

String _plain(InlineSpan span) => span.toPlainText();

class _JohnBible extends BibleNotifier {
  @override
  BibleState build() => BibleState(books: [
        BibleBook(name: 'John', abbreviation: 'Joh', chapters: [
          BibleChapter(number: 1, verses: [
            BibleVerse(number: 3, text: 'Verse three.'),
            BibleVerse(number: 10, text: 'Verse ten.'),
          ]),
        ]),
      ]);
}

void main() {
  testWidgets('a tapped comma list shows every named verse', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
        bibleProvider.overrideWith(_JohnBible.new),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme(16),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: VerseLinkText(text: 'See Joh 1:3, 10 for the list.'),
        ),
      ),
    ));

    TapGestureRecognizer? recognizer;
    final rich = tester.widget<RichText>(find.byType(RichText));
    rich.text.visitChildren((span) {
      if (span is TextSpan &&
          span.text == '1:3, 10' &&
          span.recognizer is TapGestureRecognizer) {
        recognizer = span.recognizer as TapGestureRecognizer;
        return false;
      }
      return true;
    });
    expect(recognizer, isNotNull);

    recognizer!.onTap!();
    await tester.pumpAndSettle();
    expect(find.textContaining('Verse three.'), findsOneWidget);
    expect(find.textContaining('Verse ten.'), findsOneWidget,
        reason: 'the second verse of the comma list did not resolve');
  });

  group('abbreviated references', () {
    test('links the packs’ abbreviations in canonical form', () {
      expect(_references('Heb 7:1'), ['Hebrews 7:1']);
      expect(_references('Ro 8:3 and 2Ti 3:5'), [
        'Romans 8:3',
        '2 Timothy 3:5',
      ]);
      expect(_references('Joh 5:26; Re 1:1'), [
        'John 5:26',
        'Revelation 1:1',
      ]);
    });

    test('accepts a trailing period after the book', () {
      expect(_references('See Heb. 7:1.'), ['Hebrews 7:1']);
    });

    test('links comma verse lists whole', () {
      expect(_references('Joh 1:3, 10'), ['John 1:3, 10']);
      expect(_references('Ge 1:1, 2'), ['Genesis 1:1, 2']);
      expect(_references('Ps 119:105, 130'), ['Psalms 119:105, 130']);
    });

    test('resolves comma lists to every named verse', () {
      final parsed = PassageRef.parse('Hebrews 7:1, 10')!;
      expect(parsed.bookName, 'Hebrews');
      expect(parsed.chapter, 7);
      expect(parsed.startVerse, 1);
      expect(parsed.moreVerses, [10]);
    });

    test('does not link ordinary prose that shares an alias', () {
      expect(_references('Am I my brother’s keeper?'), isEmpty);
      expect(_references('So 5:2 is a reference, so 5:2 is not.'),
          ['Song of Solomon 5:2']);
      expect(_references('re 1:1 is lower case and not a book'), isEmpty);
    });

    test('keeps the printer’s spelling in the page text', () {
      final spans = VerseLinker.parse('See Heb 7:1 now.');
      expect(_plain(spans[1]), 'Heb 7:1');
    });
  });
}
