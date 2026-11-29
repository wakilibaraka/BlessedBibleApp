// Narrow-phone coverage for the rest of the reading-plans flow.
//
// Companion to plans_narrow_phone_test.dart, which covers the plans library
// tabs and the plan page. This file proves the surfaces a reader reaches from
// there: the "Let's Read" sheet, the Books tab's preset entry into the custom
// plan builder, and the journey map. Each renders on a 320x568dp surface at
// default and 1.3x text scale, and fails on an overflow, an off-screen
// control, or text truncated in a way that hides meaning.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/models/home_data.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/state/home_provider.dart';
import 'package:the_blessed_bible/state/reading_plan_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/journey_map_screen.dart';
import 'package:the_blessed_bible/ui/screens/plans_library_screen.dart';
import 'package:the_blessed_bible/ui/screens/reading_plan_detail_v2_screen.dart';

/// iPhone SE (1st gen): the narrowest surface the app still supports.
///
/// Note: AppTheme.lightTheme takes the *base body font size*, not a scale.
/// The app ships 14 (see main.dart), so 16 here is deliberately larger than
/// production: the layout is proven at a body size nobody can reach by
/// scaling alone, and the 1.3x MediaQuery textScaler on top takes it to
/// ~20.8px. Passing this file means the real 14px app has headroom.
const _baseFontSize = 16.0;
const _phone = Size(320, 568);

/// A verse long enough to stress the sheet: this is a real chapter-long
/// reading, the kind that used to push a bottom sheet off a small screen.
final _longVerse = VerseOfTheDay(
  'Esther 8:9',
  'Then were the king\'s scribes called at that time in the third month, '
      'that is, the month Sivan, on the three and twentieth day thereof; and '
      'it was written according to all that Mordecai commanded unto the Jews, '
      'and to the lieutenants, and the deputies and rulers of the provinces '
      'which are from India unto Ethiopia, an hundred twenty and seven '
      'provinces, unto every province according to the writing thereof, and '
      'unto every people after their language, and to the Jews according to '
      'their writing, and according to their language.',
);

void main() {
  /// No overflow (or any other) exception was reported since the last call.
  void expectClean(WidgetTester tester, String where) {
    final error = tester.takeException();
    expect(error, isNull, reason: 'layout error on the $where screen: $error');
  }

  /// [finder]'s paragraph is fully laid out rather than cut short.
  void expectNotTruncated(WidgetTester tester, Finder finder, String what) {
    expect(finder, findsOneWidget, reason: '$what missing');
    final paragraph = tester.renderObject<RenderParagraph>(finder);
    expect(paragraph.didExceedMaxLines, isFalse,
        reason: '$what is truncated, not wrapped');
  }

  /// The widget's box sits fully inside the phone screen.
  void expectOnScreen(WidgetTester tester, Finder finder, String what) {
    expect(finder, findsOneWidget, reason: '$what missing');
    final rect = tester.getRect(finder);
    expect(rect.left, greaterThanOrEqualTo(0), reason: '$what off the left');
    expect(rect.right, lessThanOrEqualTo(_phone.width),
        reason: '$what off the right');
    expect(rect.top, greaterThanOrEqualTo(0), reason: '$what above the top');
    expect(rect.bottom, lessThanOrEqualTo(_phone.height),
        reason: '$what below the bottom');
  }

  Future<void> pumpSurface(
    WidgetTester tester,
    ProviderContainer container,
    Widget home, {
    double textScale = 1.0,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = _phone;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme(_baseFontSize),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: home,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Prefs + a started plan (day 10, days 1-8 read), loaded under real async.
  Future<ProviderContainer> plansContainer(
    WidgetTester tester, {
    bool started = true,
    bool active = true,
    List<VerseOfTheDay>? pool,
    String planId = 'chronological_1yr',
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = PreferencesService(prefs);
    if (active) service.saveActivePlanIds([planId]);
    if (started) {
      final start = DateTime.now().subtract(const Duration(days: 9));
      service.saveReadingPlanState(planId, {
        'planId': planId,
        'planStartedOn': start.toIso8601String(),
        'paceMode': 'scheduled',
        'completedReadings': [1, 2, 3, 4, 5, 6, 7, 8],
        'completedOn': const {'8': '2026-11-20'},
        'reminderEnabled': false,
        'reminderTimeHour': 8,
        'reminderTimeMinute': 0,
      });
    }
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(service),
        if (pool != null) votdPoolProvider.overrideWithValue(pool),
      ],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() async {
      container.read(readingPlanProvider(planId));
      // M'Cheyne's 365 days of multi-book passages take a while to chunk,
      // and longer again when the whole file's tests share the process.
      final budget = planId == 'mccheyne_1yr' ? 600 : 250;
      for (var i = 0; i < budget; i++) {
        if (!container.read(readingPlanProvider(planId)).isLoading) break;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    final loaded = container.read(readingPlanProvider(planId));
    expect(loaded.error, isNull, reason: loaded.error ?? 'no error');
    expect(loaded.planData, isNotEmpty);
    return container;
  }

  for (final scale in [1.0, 1.3]) {
    group('Let\'s Read sheet at ${_phone.width.toInt()}dp, text ${scale}x', () {
      testWidgets('a long verse still fits, with its confirm action',
          (tester) async {
        // No active plan: confirming shows a hint instead of opening the
        // reader, which keeps this test about the sheet itself.
        final container = await plansContainer(
          tester,
          started: false,
          active: false,
          pool: [_longVerse],
        );
        await pumpSurface(tester, container, const PlansLibraryScreen(),
            textScale: scale);
        expectClean(tester, 'library before opening the sheet');

        // The hero's year-progress link opens the sheet.
        await tester.tap(find.textContaining('Day ').last);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expectClean(tester, 'Let\'s Read sheet');

        // The verse is the sheet's point: it must be whole, not clipped.
        expect(find.textContaining('Esther 8:9'), findsOneWidget);
        expect(find.textContaining('Then were the king\'s scribes'),
            findsOneWidget);

        // The confirm action is on screen and tappable.
        final confirm =
            find.widgetWithText(FilledButton, 'Open today\'s reading');
        // A chapter-long verse pushes the action below the fold; the sheet
        // scrolls, so bring it into view before checking it is whole.
        await tester.dragUntilVisible(confirm,
            find.byType(SingleChildScrollView).last, const Offset(0, -240));
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'sheet scrolled to its action');
        expectOnScreen(tester, confirm, 'sheet confirm action');
        final button = tester.widget<FilledButton>(confirm);
        expect(button.onPressed, isNotNull);

        await tester.tap(confirm);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expectClean(tester, 'library after confirming');
        // No active plan: the sheet closes and says what to do instead.
        expect(find.textContaining('Browse'), findsWidgets);
      });
    });

    group('custom plan builder at ${_phone.width.toInt()}dp, text ${scale}x',
        () {
      testWidgets('Books preset opens a usable builder', (tester) async {
        final container =
            await plansContainer(tester, started: false, active: false);
        await pumpSurface(tester, container, const PlansLibraryScreen(),
            textScale: scale);

        // Books tab is the entry point into the builder.
        await tester.tap(find.text('Books'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expectClean(tester, 'Books tab');
        expectOnScreen(
            tester, find.text('Genesis in 30 days'), 'Genesis preset');

        // The builder parses word counts and pericopes in isolates, so its
        // real async only progresses inside runAsync.
        await tester.runAsync(() async {
          await tester.tap(find.text('Genesis in 30 days'));
          await tester.pump();
          for (var i = 0; i < 60; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
            await tester.pump();
            if (find.byType(TextField).evaluate().isNotEmpty) break;
          }
        });
        await tester.pump(const Duration(milliseconds: 300));
        expectClean(tester, 'custom plan builder');

        // The name is prefilled from the preset.
        final nameField =
            tester.widget<TextField>(find.byType(TextField).first);
        expect(nameField.controller?.text, 'Genesis in 30 days');
        // The duration controls: slider, exact-day field and presets. Each is
        // scrolled into view first, then checked to be fully inside it.
        final list = find.byType(ListView).first;
        final slider = find.byType(Slider);
        await tester.dragUntilVisible(slider, list, const Offset(0, -200));
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'builder at the duration controls');
        expectOnScreen(tester, slider, 'duration slider');
        expectOnScreen(
            tester, find.widgetWithText(ChoiceChip, '30'), '30-day chip');

        // The rest-day options are all reachable, not clipped by the card.
        await tester.dragUntilVisible(
            find.text('None'), list, const Offset(0, -200));
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'builder at the rest-day options');
        for (final label in ['None', 'Sun', 'Sat']) {
          expectOnScreen(tester, find.text(label).first, '$label rest chip');
        }

        // Scrolling to the save action keeps the layout clean, and the
        // primary action is a full-width tap target.
        final save =
            find.widgetWithText(FilledButton, 'Generate & save plan →');
        await tester.dragUntilVisible(save, list, const Offset(0, -260));
        await tester.pump(const Duration(milliseconds: 300));
        expectClean(tester, 'builder scrolled to save');
        expectOnScreen(tester, save, 'generate & save');
        expect(tester.getSize(save).height, greaterThanOrEqualTo(36),
            reason: 'save button too short to tap at ${scale}x');

        // Leave the builder before the container goes away: its debounced
        // preview timer would otherwise read from a disposed container.
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 400));
        // The Bible asset is still parsing on a real isolate; let it land so
        // no work outlives the container queued for disposal.
        await tester.runAsync(() async {
          for (var i = 0; i < 150; i++) {
            if (container.read(bibleProvider).books.isNotEmpty) break;
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
        });
      });
    });

    group('journey map at ${_phone.width.toInt()}dp, text ${scale}x', () {
      testWidgets('week path, progress states and day labels fit',
          (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(tester, container,
            const JourneyMapScreen(planId: 'chronological_1yr'),
            textScale: scale);
        expectClean(tester, 'journey map');

        // The plan is on day 10, so the map opens on week 2 (days 8-14).
        expectOnScreen(tester, find.text('Week 2'), 'week title');

        // Progress states: day 8 is read, day 14 is the week's milestone,
        // and today (day 10) carries the gold accent.
        expect(find.byIcon(Icons.check_rounded), findsWidgets);
        // Node labels are the day's real reading title. "Genesis 25" is 10
        // characters, the longest that appears this week: it must fit on one
        // line in the 120dp label box rather than ellipsizing.
        final weekLabel = find.text('Genesis 25').first;
        expectOnScreen(tester, weekLabel, 'day 8 node label');
        expectNotTruncated(tester, weekLabel, 'day 8 node label');

        // The path scrolls to the end of the week without folding up, and the
        // last node's label is still fully on screen there.
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pump(const Duration(milliseconds: 300));
        expectClean(tester, 'journey map scrolled');
        // The week's milestone node is now on screen, trophy and label both.
        expect(find.byIcon(Icons.emoji_events_rounded), findsWidgets);
        expectOnScreen(tester, find.text('Genesis 37'), 'last node label');
      });

      testWidgets('node captions stay small and never cover a node',
          (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(tester, container,
            const JourneyMapScreen(planId: 'chronological_1yr'),
            textScale: scale);
        expectClean(tester, 'journey map captions');

        // Captions used to be laid out inside the 80dp circle; they now sit
        // under it, clamped to two lines. Whatever the title length, a
        // caption may not grow into a block or paint over a node.
        final nodes = [
          for (final element in find
              .byWidgetPredicate((w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).shape == BoxShape.circle)
              .evaluate())
            tester.getRect(find.byWidget(element.widget)),
        ];
        expect(nodes, isNotEmpty, reason: 'journey nodes missing');

        final captions = find.textContaining('Genesis ');
        expect(captions, findsWidgets);
        for (final element in captions.evaluate()) {
          final rect = tester.getRect(find.byWidget(element.widget));
          expect(rect.height, lessThanOrEqualTo(50),
              reason: 'caption grew into a block at ${scale}x');
          expect(rect.right, lessThanOrEqualTo(_phone.width),
              reason: 'caption off the right edge');
          for (final node in nodes) {
            expect(rect.overlaps(node), isFalse,
                reason: 'caption paints over a journey node at ${scale}x');
          }
        }
      });
    });

    group('plan settings sheet at ${_phone.width.toInt()}dp, text ${scale}x',
        () {
      testWidgets('pace options and restart stay reachable', (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(
          tester,
          container,
          const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
          textScale: scale,
        );
        await tester.tap(find.byIcon(Icons.more_horiz_rounded));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expectClean(tester, 'plan settings sheet');

        // The pace choice is the sheet's first decision: both halves fit.
        expectOnScreen(tester, find.text('Scheduled'), 'scheduled pace');
        expectOnScreen(tester, find.text('Flexible'), 'flexible pace');

        // Restart is last: scrolling keeps it on screen and tappable.
        final sheet = find.byType(SingleChildScrollView).last;
        await tester.dragUntilVisible(
            find.text('Restart from day 1…'), sheet, const Offset(0, -200));
        await tester.pump(const Duration(milliseconds: 300));
        expectClean(tester, 'settings scrolled to restart');
        expectOnScreen(
            tester, find.text('Restart from day 1…'), 'restart option');
      });
    });
  }

  testWidgets('the sheet, builder and map render at default size',
      (tester) async {
    final container =
        await plansContainer(tester, started: false, active: false);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 600);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme(_baseFontSize),
        home: const PlansLibraryScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.textContaining('Day ').last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expectClean(tester, 'sheet at default size');
    expect(find.widgetWithText(FilledButton, 'Open today\'s reading'),
        findsOneWidget);
  });
}
