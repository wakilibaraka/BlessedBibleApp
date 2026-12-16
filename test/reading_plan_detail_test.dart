// Plan detail redesign: readings list replaces the calendar, catch-up
// offers mark-all-previous. Uses a real bundled asset (rootBundle works
// in tests) with mocked prefs; no notification channels touched.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/l10n/generated/app_localizations.dart';
import 'package:the_blessed_bible/models/reading_plan.dart';
import 'package:the_blessed_bible/state/reading_plan_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/journey_map_screen.dart';
import 'package:the_blessed_bible/ui/screens/reading_plan_detail_v2_screen.dart';

void main() {
  // Started 10 days ago, days 1..8 done -> behind by day 9.
  // NOTE: the provider is pre-loaded here (not after pumpWidget) because
  // rootBundle + compute need real async time, which only runAsync gives.
  Future<ProviderContainer> makeContainer(WidgetTester tester,
      {bool started = true,
      String paceMode = 'scheduled',
      Map<String, String> completedOn = const {}}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
    );
    final start = DateTime.now().subtract(const Duration(days: 9));
    if (started) {
      container.read(preferencesProvider).saveReadingPlanState(
        'chronological_1yr',
        {
          'planId': 'chronological_1yr',
          'planStartedOn': start.toIso8601String(),
          'paceMode': paceMode,
          'completedReadings': [1, 2, 3, 4, 5, 6, 7, 8],
          'completedOn': completedOn,
          'reminderEnabled': false,
          'reminderTimeHour': 8,
          'reminderTimeMinute': 0,
        },
      );
    }
    // Provider creation AND load must both happen under real async:
    // FakeAsync stalls rootBundle + compute futures created outside it.
    await tester.runAsync(() async {
      container.read(readingPlanProvider('chronological_1yr'));
      for (var i = 0; i < 100; i++) {
        final s = container.read(readingPlanProvider('chronological_1yr'));
        if (!s.isLoading) break;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    final loaded = container.read(readingPlanProvider('chronological_1yr'));
    expect(loaded.error, isNull);
    expect(loaded.isLoading, isFalse);
    expect(loaded.planData.length, 365);
    return container;
  }

  testWidgets('detail shows readings list and catch-up actions',
      (tester) async {
    final container = await makeContainer(tester);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    // List header, not a calendar grid.
    expect(find.textContaining('READINGS ·'), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    // Hero holds the oldest missed day with one Read button.
    expect(find.text('CATCH UP · DAY 9'), findsOneWidget);
    expect(find.text('Read day 9'), findsOneWidget);
    // Catch-up with the bulk action.
    expect(find.textContaining('Behind by'), findsOneWidget);
    expect(find.text('Mark all previous done'), findsOneWidget);
    // The list opens one day before the hero; earlier days fold away.
    expect(find.text('Show 7 earlier days'), findsOneWidget);
    expect(find.textContaining('Genesis 1:1'), findsNothing);
    await tester.tap(find.text('Show 7 earlier days'));
    await tester.pump();
    expect(find.textContaining('Genesis 1:1'), findsWidgets);
    // Pace no longer takes room on the page; it lives in the ⋯ sheet.
    expect(find.text('Flexible'), findsNothing);
  });

  testWidgets('mark all previous completes every earlier day', (tester) async {
    final container = await makeContainer(tester);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Mark all previous done'));
    await tester.pump(const Duration(milliseconds: 300));

    final state = container.read(readingPlanProvider('chronological_1yr'));
    final current = state.todayReadingDay ?? state.planData.length;
    for (var d = 1; d < current; d++) {
      expect(state.completedReadings.contains(d), isTrue,
          reason: 'day $d should be marked (current=$current)');
    }
    expect(find.textContaining('marked as read'), findsOneWidget);
  });

  testWidgets('a started plan says when it ends', (tester) async {
    final container = await makeContainer(tester);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    // 365 reading days from a start nine days ago; no rest days.
    final started = DateTime.now().subtract(const Duration(days: 9));
    final end = DateTime(started.year, started.month, started.day + 364);
    expect(
      find.textContaining('Ends ${DateFormat.MMMd('en_US').format(end)}'),
      findsOneWidget,
    );
  });

  testWidgets('a flexible plan shows no dates at all', (tester) async {
    final container = await makeContainer(tester, paceMode: 'flexible');
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    // No goal date, and no scheduled date under the unread days: a plan read
    // at your own pace is not tied to the calendar.
    expect(find.textContaining('Ends '), findsNothing);
    expect(find.textContaining('Day 9 ·'), findsNothing);
  });

  testWidgets('a completed day shows the day it was read', (tester) async {
    final container =
        await makeContainer(tester, completedOn: const {'8': '2026-11-20'});
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    // Day 8 was read on 20 Nov, not on its scheduled date.
    final readOn = DateFormat.MMMEd('en_US').format(DateTime(2026, 11, 20));
    expect(find.textContaining('Read $readOn'), findsOneWidget);
  });

  testWidgets('shift schedule to today clears missed days & keeps dates',
      (tester) async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yKey = ReadingPlanState.dateKey(yesterday);
    final container = await makeContainer(tester, completedOn: {'8': yKey});
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Shift schedule to today'), findsOneWidget);
    await tester.tap(find.text('Shift schedule to today'));
    await tester.pump(const Duration(milliseconds: 200));

    final updated = container.read(readingPlanProvider('chronological_1yr'));
    expect(updated.missedDays, isEmpty);
    expect(updated.completedOn[8], ReadingPlanState.dateOnly(yesterday));
    expect(updated.readingStreak, 1);
  });

  testWidgets(
      'custom plan settings shows Change plan length and preserves progress',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final prefsSvc = PreferencesService(prefs);
    final customPlan = ReadingPlan(
      id: 'custom_1',
      title: 'Genesis in 6 days',
      days: 6,
      cadence: 7,
      tracks: [
        [
          PlanRange(
            book: 'Genesis',
            startChapter: 1,
            startVerse: 1,
            endChapter: 6,
            endVerse: 22,
          ),
        ],
      ],
      schedule: [
        for (var d = 1; d <= 6; d++)
          PlanDay(
            dayNumber: d,
            totalWords: 600,
            estimatedMinutes: 4,
            estimatedTimeDisplay: '4 min',
            portions: [
              PlanPortion(
                book: 'Genesis',
                startChapter: d,
                startVerse: 1,
                endChapter: d,
                endVerse: d == 1 ? 31 : 20,
                wordCount: 600,
                pericopeTitles: const [],
              ),
            ],
          ),
      ],
    );
    prefsSvc.saveCustomPlan('custom_1', customPlan.toJson());
    prefsSvc.saveReadingPlanState('custom_1', {
      'planId': 'custom_1',
      'planStartedOn': DateTime.now().toIso8601String(),
      'paceMode': 'scheduled',
      'completedReadings': [1],
      'completedAtoms': ['Genesis|1|1|1|31'],
    });

    final container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(prefsSvc)],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() async {
      container.read(readingPlanProvider('custom_1'));
      for (var i = 0; i < 60; i++) {
        if (!container.read(readingPlanProvider('custom_1')).isLoading) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'custom_1'),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Change plan length…'), findsOneWidget);

    await tester.ensureVisible(find.text('Change plan length…'));
    await tester.pump();
    await tester.tap(find.text('Change plan length…'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Change plan length'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '3');
    await tester.pump();

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Change plan length'), findsNothing);
    expect(tester.takeException(), isNull);

    // Run the async asset+isolate remap under real async (FakeAsync stalls
    // rootBundle + compute futures).
    await tester.runAsync(() async {
      final err = await container
          .read(readingPlanProvider('custom_1').notifier)
          .adjustPace(3);
      expect(err, isNull);
      for (var i = 0; i < 80; i++) {
        final s = container.read(readingPlanProvider('custom_1'));
        if (!s.isLoading && s.planData.length == 3) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();

    final reloaded = container.read(readingPlanProvider('custom_1'));
    expect(reloaded.planData.length, 3);
    expect(reloaded.completedAtomIds, contains('Genesis|1|1|1|31'));
  });

  testWidgets('journey map renders localized title and week navigation',
      (tester) async {
    final container = await makeContainer(tester);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.lightTheme(1.0),
          home: const JourneyMapScreen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.textContaining('Genèse'), findsWidgets);

    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('not started: start & read adds the plan and starts day 1',
      (tester) async {
    final container = await makeContainer(tester, started: false);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
        ),
      ),
    );
    await tester.pump();

    // One screen: day 1, the start button, the date inline, the list.
    expect(find.text('Start & read day 1'), findsOneWidget);
    expect(find.text('Starts today'), findsOneWidget);
    expect(find.textContaining('READINGS ·'), findsOneWidget);
    expect(find.text('Begin plan'), findsNothing);

    await tester.tap(find.text('Start & read day 1'));
    await tester.pump();

    final state = container.read(readingPlanProvider('chronological_1yr'));
    expect(state.planStartedOn, isNotNull);
    expect(
        container.read(activePlanIdsProvider), contains('chronological_1yr'));
  });
}
