import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/main.dart' as app;
import 'package:the_blessed_bible/state/home_provider.dart';
import 'package:the_blessed_bible/state/nav_provider.dart';
import 'package:the_blessed_bible/state/theme_provider.dart';
import 'package:the_blessed_bible/state/wotd_provider.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('profile navigation, prewarm and daily cards', (tester) async {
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
    Future<void> waitFor(Finder finder, {int seconds = 60}) async {
      final deadline = DateTime.now().add(Duration(seconds: seconds));
      while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(finder, findsWidgets);
    }

    Future<void> pause([int ms = 750]) =>
        Future<void>.delayed(Duration(milliseconds: ms));

    Future<void> measure(String name, Future<void> Function() action,
        {int prePause = 1100, int postPause = 750}) async {
      if (prePause > 0) await pause(prePause);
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
        if (postPause > 0) await pause(postPause);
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
      debugPrintSynchronously('PERF_ROW ${jsonEncode({name: data})}');
    }

    final genesis = find
        .textContaining('In the beginning', findRichText: true)
        .hitTestable();
    await measure('cold_start_to_genesis', () async {
      app.main();
      await waitFor(genesis);
    }, prePause: 0, postPause: 100);
    final container = ProviderScope.containerOf(tester.element(genesis.first));
    final nav = container.read(navProvider.notifier);
    await measure('first_read_to_study_early', () async {
      nav.setIndex(3);
      await waitFor(find.byKey(const Key('studyGreetingTitle')));
    }, prePause: 0, postPause: 800);

    // Settle, then inspect whether the daily cards are already in memory.
    await pause(3000);
    final wotd = container.read(wordOfTheDayProvider);
    final votd = container.read(homeProvider).verseOfTheDay;
    final prewarm = {
      'wotd_loaded': wotd is AsyncData && wotd.value != null,
      'votd_loaded': votd.text.isNotEmpty && votd.reference.isNotEmpty,
    };
    (binding.reportData ??= {})['prewarm_state'] = prewarm;
    debugPrintSynchronously('PERF_PREWARM ${jsonEncode(prewarm)}');

    final wotdWord = wotd is AsyncData ? wotd.value?.word : null;
    final votdText = votd.text;
    bool wotdOnFirstFrame = false;
    bool votdOnFirstFrame = false;
    await measure('first_home_votd_wotd', () async {
      nav.setIndex(0);
      await pause(100);
      wotdOnFirstFrame = wotdWord != null &&
          find
              .textContaining(wotdWord, findRichText: true)
              .evaluate()
              .isNotEmpty;
      votdOnFirstFrame = find
          .textContaining(votdText.substring(0, 20), findRichText: true)
          .hitTestable()
          .evaluate()
          .isNotEmpty;
      await pause(500);
    }, prePause: 0, postPause: 500);
    (binding.reportData ??= {})['daily_first_frame'] = {
      'wotd_on_first_frame': wotdOnFirstFrame,
      'votd_on_first_frame': votdOnFirstFrame,
    };
    debugPrintSynchronously(
        'PERF_DAILY ${jsonEncode(binding.reportData!['daily_first_frame'])}');

    await measure('read_study_home_10_cycles', () async {
      for (var i = 0; i < 10; i++) {
        nav.setIndex(1);
        await pause(120);
        nav.setIndex(3);
        await pause(120);
        nav.setIndex(0);
        await pause(120);
        nav.setIndex(1);
        await pause(120);
      }
    }, prePause: 800, postPause: 500);

    await measure('wotd_dictionary_open', () async {
      nav.setIndex(0);
      await pause(300);
      final button = find.text('Read full definition');
      await tester.ensureVisible(button.last);
      await pause(250);
      await tester.tap(button.last);
      await pause(700);
      Navigator.of(tester.element(button.last)).pop();
      await pause(300);
    }, prePause: 800);

    await measure('votd_tap_read', () async {
      nav.setIndex(0);
      await pause(300);
      final verse = find
          .textContaining(votdText.substring(0, 20), findRichText: true)
          .hitTestable();
      await tester.tap(verse.first);
      await pause(600);
    }, prePause: 500);
    (binding.reportData ??= {})['final_rss'] = ProcessInfo.currentRss;
  }, timeout: const Timeout(Duration(minutes: 12)));
}
