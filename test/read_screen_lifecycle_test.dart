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
          chapters: List.generate(
            5,
            (i) => BibleChapter(
              number: i + 1,
              verses: [BibleVerse(number: 1, text: 'KJV chapter ${i + 1}')],
            ),
          ),
        ),
      ]);
}

void main() {
  testWidgets('Reader releases distant translations and reloads them on return',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'active_translation': 'web',
      'show_reading_tips': false,
    });
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    final container = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(prefs),
      bibleProvider.overrideWith(_TestBible.new),
      translationChapterProvider.overrideWith((ref, key) async => [
            BibleVerse(number: 1, text: 'WEB chapter ${key.chapterNumber}'),
          ]),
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
    final first = translationChapterProvider((
      translationId: 'web',
      bookNumber: 1,
      chapterNumber: 1,
    ));
    final controller =
        tester.widget<PageView>(find.byType(PageView)).controller!;
    expect(
        find.textContaining('WEB chapter 1', findRichText: true).hitTestable(),
        findsOneWidget);
    expect(container.exists(first), isTrue);

    controller.jumpToPage(4);
    await tester.pumpAndSettle();
    await container.pump();
    expect(
        find.textContaining('WEB chapter 5', findRichText: true).hitTestable(),
        findsOneWidget);
    expect(container.exists(first), isFalse);

    controller.jumpToPage(0);
    await tester.pumpAndSettle();
    expect(
        find.textContaining('WEB chapter 1', findRichText: true).hitTestable(),
        findsOneWidget);
  });
}
