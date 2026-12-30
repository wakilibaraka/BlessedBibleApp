import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/immersive_mode_provider.dart';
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
  testWidgets('verse share uses the displayed text and translation tag',
      (tester) async {
    SharedPreferences.setMockInitialValues({'active_translation': 'web'});
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    late WidgetRef readerRef;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        bibleProvider.overrideWith(_TestBible.new),
        translationChapterProvider.overrideWith((ref, key) async =>
            key.translationId == 'web' && key.chapterNumber == 1
                ? [BibleVerse(number: 3, text: 'WEB numbered verse')]
                : []),
      ],
      child: Consumer(builder: (_, ref, __) {
        readerRef = ref;
        return const SizedBox.shrink();
      }),
    ));

    await tester.runAsync(() async {
      final translated = await VerseActionLogic.verseShareContent(
          readerRef, 'Genesis', 1, [1, 3]);
      expect(translated.plain, '“WEB numbered verse”\n\n— Genesis 1:3 (WEB)');

      final fallback = await VerseActionLogic.verseShareContent(
          readerRef, 'Genesis', 2, [1]);
      expect(fallback.plain, '“KJV chapter 2”\n\n— Genesis 2:1 (KJV)');
    });
  });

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

  testWidgets('Reader top scrim stays with the floating top bar',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'active_translation': 'web',
      'show_reading_tips': false,
      'read_settings_view_mode': 'full',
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

    final scrim = find.byKey(const ValueKey('readerTopScrim'));
    expect(scrim, findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(scrim).opacity, 1.0);

    container.read(chromeHiddenProvider.notifier).set(true);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(scrim).opacity, 0.0);

    container.read(chromeHiddenProvider.notifier).set(false);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(scrim).opacity, 1.0);
  });

  testWidgets('Select text keeps the current chapter', (tester) async {
    SharedPreferences.setMockInitialValues({'show_reading_tips': false});
    final prefs = PreferencesService(await SharedPreferences.getInstance());
    final container = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(prefs),
      bibleProvider.overrideWith(_TestBible.new),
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

    final controller =
        tester.widget<PageView>(find.byType(PageView)).controller!;
    await tester
        .longPress(find.textContaining('KJV chapter 1', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select text'));
    await tester.pumpAndSettle();

    expect(find.byType(SelectionArea), findsOneWidget);
    expect(controller.page, 0);
    expect(find.text('Genesis 1'), findsOneWidget);

    await tester.tap(find.text('Done').first);
    await tester.pumpAndSettle();
    expect(find.byType(SelectionArea), findsNothing);
    expect(controller.page, 0);
    expect(find.text('Genesis 1'), findsOneWidget);
  });
}
