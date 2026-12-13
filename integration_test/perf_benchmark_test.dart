import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/ui/widgets/commentary_view.dart';
import 'package:the_blessed_bible/ui/screens/bible_stories_screen.dart';
import 'package:the_blessed_bible/main.dart' as app;
import 'package:the_blessed_bible/models/share_content.dart';
import 'package:the_blessed_bible/state/typography_provider.dart';
import 'package:the_blessed_bible/ui/widgets/share_sheet.dart';
import 'package:the_blessed_bible/ui/widgets/audio_bible_sheet.dart';
import 'package:the_blessed_bible/services/window_mode.dart';
import 'package:the_blessed_bible/state/audio_bible_provider.dart';
import 'package:the_blessed_bible/state/nav_provider.dart';
import 'package:the_blessed_bible/state/read_location_provider.dart';
import 'package:the_blessed_bible/state/surface_style_provider.dart';
import 'package:the_blessed_bible/state/theme_provider.dart';
import 'package:the_blessed_bible/ui/screens/commentary_hub_screen.dart';
import 'package:the_blessed_bible/ui/screens/concordance_screen.dart';
import 'package:the_blessed_bible/ui/screens/plans_library_screen.dart';
import 'package:the_blessed_bible/ui/screens/present_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('profile the live Bible reader', (tester) async {
    expect(kProfileMode, isTrue, reason: 'Run with --profile.');
    binding.reportData = {'platform': Platform.operatingSystem};
    SharedPreferences.setMockInitialValues({
      'onboarding_complete': true,
      'default_start_tab': 1,
      'show_reading_tips': false,
      'app_locale': 'en',
      'app_surface_style': 0,
      'app_theme_mode': AppThemeMode.light.index,
    });
    final lists = find.byType(ScrollablePositionedList).hitTestable();
    Future<void> waitFor(Finder finder) async {
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(finder, findsWidgets);
    }

    Future<void> pause([int ms = 750]) =>
        Future<void>.delayed(Duration(milliseconds: ms));

    Future<void> measure(String name, Future<void> Function() action) async {
      await pause(1100);
      final frames = <FrameTiming>[];
      final watch = Stopwatch();
      final rss = <int>[ProcessInfo.currentRss];
      void collect(List<FrameTiming> batch) => frames.addAll(batch);
      binding.addTimingsCallback(collect);
      debugPrintSynchronously('PERF_START $name');
      final sampler = Timer.periodic(const Duration(milliseconds: 100),
          (_) => rss.add(ProcessInfo.currentRss));
      try {
        watch.start();
        await action();
        watch.stop();
        await pause(1100);
      } finally {
        sampler.cancel();
        binding.removeTimingsCallback(collect);
      }
      final data = {
        'elapsed_ms': watch.elapsedMilliseconds,
        'build_us': frames.map((f) => f.buildDuration.inMicroseconds).toList(),
        'raster_us':
            frames.map((f) => f.rasterDuration.inMicroseconds).toList(),
        'rss_bytes': rss,
      };
      (binding.reportData ??= {})[name] = data;
      // Emit each scenario so a later device disconnect preserves completed rows.
      debugPrintSynchronously('PERF_ROW ${jsonEncode({name: data})}');
    }

    final genesis = find
        .textContaining('In the beginning', findRichText: true)
        .hitTestable();
    await measure('dart_entry_to_visible_genesis', () async {
      app.main();
      await waitFor(genesis);
    });
    final container = ProviderScope.containerOf(tester.element(genesis.first));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    Future<void> scroll() async {
      await waitFor(lists);
      await tester.fling(lists.first, const Offset(0, -420), 2100);
      await pause();
    }

    if (const bool.fromEnvironment('PERF_SUPPLEMENT')) {
      binding.reportData!['platform'] =
          '${Platform.operatingSystem}_supplement';
      await measure('inline_commentary', () async {
        showCommentaryBottomSheet(nav.context,
            book: 'Genesis', chapter: 1, verse: 1);
        await waitFor(find.byType(DraggableScrollableSheet));
        await pause();
        nav.pop();
        await pause();
      });
      for (final screen in <Widget>[
        const CommentaryHubScreen(book: 'Genesis', chapter: 1),
        const BibleStoriesScreen(),
      ]) {
        final isStories = screen is BibleStoriesScreen;
        await measure(
            isStories ? 'story_plate_thumbnails' : 'commentary_scroll',
            () async {
          unawaited(nav.push<void>(MaterialPageRoute(builder: (_) => screen)));
          final list = find.descendant(
              of: find.byType(screen.runtimeType),
              matching: find.byType(CustomScrollView));
          await waitFor(list);
          await pause();
          for (var i = 0; i < 3; i++) {
            await tester.fling(list.first, const Offset(0, -320), 1600);
            await pause();
          }
          nav.pop();
          await pause();
        });
      }
      if (Platform.isMacOS) {
        await measure('reader_five_minute_residency', () => pause(300000));
      }
      return;
    }
    await measure('verse_selection', () async {
      await tester.tap(genesis.first);
      await pause();
      await tester.tap(genesis.first);
      await pause();
    });
    await measure('font_size_changes', () async {
      final typography = container.read(typographyProvider.notifier);
      final original = container.read(typographyProvider).fontSize;
      for (final size in [original + 2, original + 4, original]) {
        await typography.setFontSize(size);
        await pause(150);
      }
    });
    await measure('share_sheet', () async {
      unawaited(showShareSheet(
          context: nav.context,
          content: ShareContent.verse(
              reference: 'Genesis 1:1',
              texts: const [
                'In the beginning God created the heaven and the earth.'
              ],
              translationTag: 'KJV')));
      await pause();
      nav.pop();
      await pause();
    });
    await measure('genesis_scroll', scroll);
    container.read(readLocationProvider.notifier).updateLocation(
          bookName: 'Psalms',
          chapter: 119,
          verse: 1,
        );
    await waitFor(
        find.textContaining('undefiled', findRichText: true).hitTestable());
    await measure('psalm_119_scroll', scroll);
    await measure('ten_chapter_swipes', () async {
      final before = container.read(readLocationProvider).chapter;
      for (var i = 0; i < 10; i++) {
        final page = find.byType(PageView).first;
        final width = tester.getSize(page).width;
        await tester.fling(page, Offset(-width * 0.65, 0), 1800);
        await pause(500);
        expect(container.read(readLocationProvider).chapter, before + i + 1);
      }
    });
    container
        .read(readLocationProvider.notifier)
        .updateLocation(bookName: 'Psalms', chapter: 119, verse: 1);
    await pause();
    for (final mode in AppThemeMode.values) {
      await measure('theme_${mode.name}', () async {
        await container.read(themeProvider.notifier).setTheme(mode);
        await scroll();
      });
    }
    for (final style in EarthHeavenStyle.values) {
      await measure('surface_${style.name}', () async {
        await container.read(earthHeavenStyleProvider.notifier).setStyle(style);
        await scroll();
      });
    }
    Future<void> visit(String name, Widget screen,
        {Future<void> Function()? interact}) async {
      await measure(name, () async {
        unawaited(nav.push<void>(MaterialPageRoute(builder: (_) => screen)));
        await waitFor(find.byType(screen.runtimeType));
        await pause();
        await interact?.call();
        nav.pop();
        await pause();
      });
    }

    await visit('commentary_hub',
        const CommentaryHubScreen(book: 'Genesis', chapter: 1),
        interact: () async {
      final filter = find.byWidgetPredicate(
          (w) => w is DropdownButton<String> && w.value == 'All Contexts');
      await waitFor(filter);
      await tester.ensureVisible(filter.first);
      await tester.tap(filter.first);
      await pause();
      await tester.tap(find.text('Verse level').last);
      await pause();
    });
    await visit(
        'concordance_grace', const ConcordanceScreen(initialWord: 'grace'));
    await measure('study_tab', () async {
      container.read(navProvider.notifier).setIndex(3);
      await pause();
    });
    await visit('plans_library', const PlansLibraryScreen());
    await measure('audio_sheet', () async {
      unawaited(showAudioBibleSheet(nav.context, book: 'Genesis', chapter: 1));
      await waitFor(find.byType(AudioBibleSheet));
      await pause(2000);
      nav.pop();
      await container.read(audioBibleProvider.notifier).stop();
      await pause();
    });
    await measure('audio_follow_toggle', () async {
      await container.read(audioBibleProvider.notifier).toggleFollowAudio();
      await pause();
    });
    for (final entry in {'home': 0, 'read': 1}.entries) {
      container.read(navProvider.notifier).setIndex(entry.value);
      await pause(2000);
      await measure('idle_${entry.key}', () => pause(10000));
    }
    if (Platform.isMacOS) {
      await measure('projector_open_key_close', () async {
        unawaited(nav.push<void>(MaterialPageRoute(
            builder: (_) => const PresentScreen(
                bookNumber: 1, bookName: 'Genesis', chapterNumber: 1))));
        await waitFor(find.byType(PresentScreen));
        await pause();
        expect(await WindowMode.isFullScreen(), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight,
            physicalKey: PhysicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape,
            physicalKey: PhysicalKeyboardKey.escape);
        await pause();
        expect(find.byType(PresentScreen), findsNothing);
        expect(await WindowMode.isFullScreen(), isFalse);
      });
    }
  }, timeout: const Timeout(Duration(minutes: 18)));
}
