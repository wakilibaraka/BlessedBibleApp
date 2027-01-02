import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/read_screen.dart';

class _TestBible extends BibleNotifier {
  @override
  BibleState build() => BibleState(books: [
        BibleBook(
          name: 'Genesis',
          abbreviation: 'gn',
          chapters: [
            BibleChapter(
              number: 1,
              verses: [BibleVerse(number: 1, text: 'KJV chapter 1')],
            ),
          ],
        ),
      ]);
}

Future<void> _pumpReader(WidgetTester tester, Map<String, Object> prefsMap,
    Map<int, String> strongs) async {
  SharedPreferences.setMockInitialValues(prefsMap);
  final prefs = PreferencesService(await SharedPreferences.getInstance());
  final container = ProviderContainer(overrides: [
    preferencesProvider.overrideWithValue(prefs),
    bibleProvider.overrideWith(_TestBible.new),
    strongsChapterProvider.overrideWith((ref, key) async => strongs),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.lightTheme(1.0),
      home: const ReadScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('old KJV Strong\'s selection becomes KJV with Strong\'s enabled',
      () async {
    SharedPreferences.setMockInitialValues({
      'active_translation': 'kjv_strongs',
      'secondary_translation': 'kjv_strongs',
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    expect(prefs.getActiveTranslation(), 'kjv');
    expect(prefs.getSecondaryTranslation(), 'kjv');
    expect(prefs.prefs.getBool('show_strongs_numbers'), isTrue);
  });

  test('explicit Strong\'s off choice is kept during migration', () async {
    SharedPreferences.setMockInitialValues({
      'active_translation': 'kjv_strongs',
      'show_strongs_numbers': false,
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    expect(prefs.getActiveTranslation(), 'kjv');
    expect(prefs.prefs.getBool('show_strongs_numbers'), isFalse);
  });

  testWidgets('KJV shows Strong\'s numbers only when the option is on',
      (tester) async {
    const strongs = {
      1: 'In the beginning[H7225] God[H430] created the heaven and the earth.',
    };
    await _pumpReader(
      tester,
      {
        'active_translation': 'kjv',
        'show_strongs_numbers': false,
        'show_reading_tips': false,
      },
      strongs,
    );
    expect(find.textContaining('H7225', findRichText: true), findsNothing);
    expect(find.textContaining('KJV chapter 1', findRichText: true),
        findsOneWidget);

    await _pumpReader(
      tester,
      {
        'active_translation': 'kjv',
        'show_strongs_numbers': true,
        'strongs_indicator_style': 'number',
        'show_reading_tips': false,
      },
      strongs,
    );
    expect(find.textContaining('H7225', findRichText: true), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
