// Plans Library redesign: pure-logic unit tests + widget smoke test.
// Mirrors the harness in widget_test.dart (mocked prefs, AppTheme).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/l10n/generated/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/bible_books.dart';
import 'package:the_blessed_bible/data/curated_plans.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/state/reading_plan_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/plans_library_screen.dart';
import 'package:the_blessed_bible/ui/widgets/plans_library_widgets.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en', null);
  });

  group('plans library helpers', () {
    test('hero date is month and day, weekday is upper-cased', () {
      final day = DateTime(2026, 10, 22);
      expect(libraryMonthDay(day), 'October 22');
      expect(libraryWeekday(day), 'THURSDAY');
    });

    test('plan initials are stable and sensible', () {
      expect(planInitials("M'Cheyne 1-Year Plan"), 'M1');
      expect(planInitials('Psalms'), 'PS');
      expect(planInitials('  '), 'BB');
    });

    test('book presets reference real books with sane durations', () {
      expect(bookPlanPresets.length, greaterThanOrEqualTo(8));
      for (final p in bookPlanPresets) {
        expect(p.title.isNotEmpty, isTrue);
        expect(p.days, greaterThan(0));
        expect(
          kBibleBookNames
              .any((b) => b.toLowerCase() == p.startBook.toLowerCase()),
          isTrue,
          reason: 'unknown start book ${p.startBook}',
        );
        expect(
          kBibleBookNames
              .any((b) => b.toLowerCase() == p.endBook.toLowerCase()),
          isTrue,
          reason: 'unknown end book ${p.endBook}',
        );
        final startIdx = kBibleBookNames
            .indexWhere((b) => b.toLowerCase() == p.startBook.toLowerCase());
        final endIdx = kBibleBookNames
            .indexWhere((b) => b.toLowerCase() == p.endBook.toLowerCase());
        expect(endIdx, greaterThanOrEqualTo(startIdx));
      }
    });
  });

  group('plan catalogue filter', () {
    List<String> ids(String query,
            {PlanLengthFilter length = PlanLengthFilter.all}) =>
        [
          for (final plan in filterPlanCatalog(availablePlans,
              query: query, length: length))
            plan.id
        ];

    test('finds plans by title, theme and daily commitment', () {
      expect(ids('psalms & wisdom'), contains('esv_psalms_and_wisdom'));
      // Body copy is searchable too: M'Cheyne's description mentions Psalms.
      expect(
          ids('psalm'), containsAll(['esv_psalms_and_wisdom', 'mccheyne_1yr']));
      expect(ids('topical').length, 4, reason: 'the four topical plans');
      expect(ids('10 chapters'), contains('horner_10_chapters'));
      expect(ids('   ').length, availablePlans.length,
          reason: 'an empty query keeps the whole catalogue');
      expect(ids('no such plan'), isEmpty);
    });

    test('length buckets split a month from a year', () {
      final short = ids('', length: PlanLengthFilter.short);
      final year = ids('', length: PlanLengthFilter.yearLong);
      expect(short.toSet().intersection(year.toSet()), isEmpty);
      expect(short.length + year.length, availablePlans.length,
          reason: 'every curated plan lands in one bucket');
      expect(
          filterPlanCatalog(availablePlans, length: PlanLengthFilter.short)
              .every((p) => p.durationDays <= 31),
          isTrue);
      expect(
          filterPlanCatalog(availablePlans, length: PlanLengthFilter.yearLong)
              .every((p) => p.durationDays >= 300),
          isTrue);
      // Search and length combine: the covenant plan is a week long.
      expect(ids('covenant', length: PlanLengthFilter.short),
          ['topical_covenant_7']);
      expect(ids('covenant', length: PlanLengthFilter.yearLong), isEmpty);
    });

    test('focus filters combine cleanly with search and length', () {
      final topical =
          filterPlanCatalog(availablePlans, focus: PlanFocusFilter.topical);
      expect(topical.length, 4);
      expect(
          filterPlanCatalog(availablePlans,
                  focus: PlanFocusFilter.topical,
                  length: PlanLengthFilter.short)
              .length,
          4);
      expect(
          filterPlanCatalog(availablePlans,
                  focus: PlanFocusFilter.topical,
                  length: PlanLengthFilter.yearLong)
              .isEmpty,
          isTrue);
      expect(
          filterPlanCatalog(availablePlans, focus: PlanFocusFilter.wisdom)
              .map((p) => p.id),
          ['esv_psalms_and_wisdom']);
      expect(
          filterPlanCatalog(availablePlans, focus: PlanFocusFilter.gospelsNt)
              .map((p) => p.id),
          ['esv_gospels_and_epistles']);
      expect(
          filterPlanCatalog(availablePlans, focus: PlanFocusFilter.wholeBible)
              .length,
          greaterThanOrEqualTo(5));
    });
  });

  group('plans library screen', () {
    Future<void> pumpLibrary(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          preferencesProvider.overrideWithValue(PreferencesService(prefs)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          home: const PlansLibraryScreen(),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('search and length chips narrow the catalogue', (tester) async {
      await pumpLibrary(tester);
      expect(find.text("M'Cheyne 1-Year Plan"), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'covenant');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('The Covenant Story — 7 Days'), findsOneWidget);
      expect(find.text("M'Cheyne 1-Year Plan"), findsNothing);

      // Nothing that matches "covenant" runs for a year.
      await tester.tap(find.text('One year'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('No plans match your search.'), findsOneWidget);

      // Clearing the search brings the year-long plans back.
      await tester.enterText(find.byType(TextField), '');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text("M'Cheyne 1-Year Plan"), findsOneWidget);
      expect(find.text('The Covenant Story — 7 Days'), findsNothing);
    });

    testWidgets('renders header, tabs and curated plans', (tester) async {
      await pumpLibrary(tester);

      // The greeting and the calendar strip are gone; the hero shows the
      // date and the year-progress line instead.
      expect(find.text('Hello,'), findsNothing);
      expect(find.text('Reading'), findsOneWidget);
      expect(find.text('Books'), findsOneWidget);
      expect(find.textContaining('My Plans'), findsOneWidget);
      // Curated plan cards on the Reading tab.
      expect(find.text("M'Cheyne 1-Year Plan"), findsOneWidget);
      // Unstarted plans show their length and a Start button instead of
      // an empty bar labelled "Not started" twice.
      expect(find.text('365 days'), findsWidgets);
      expect(find.text('Start'), findsWidgets);
      expect(find.text('Not started'), findsNothing);
      expect(find.text('New readings'), findsNothing);
      // The Bible-story band is gone; no active plan means no hero.
      expect(find.text('Bible story'), findsNothing);
      expect(find.text('My Plans'), findsOneWidget);
      // Year progress link is in the hero; no streak chip at 0.
      expect(find.textContaining('Day '), findsWidgets);
      expect(find.byIcon(Icons.local_fire_department_rounded), findsNothing);
    });

    testWidgets('Books tab shows presets, My Plans shows empty state',
        (tester) async {
      await pumpLibrary(tester);

      // Note: pump(), not pumpAndSettle() — the themed background
      // animates continuously, so the framework never fully settles.
      await tester.tap(find.text('Books'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Genesis in 30 days'), findsOneWidget);
      // Last preset starts below the fold — scroll it into view.
      await tester.dragUntilVisible(
        find.text('Gospels in 90 days'),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Gospels in 90 days'), findsOneWidget);

      await tester.tap(find.textContaining('My Plans'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('No active plans'), findsOneWidget);
      expect(find.text('Create custom plan'), findsOneWidget);
    });

    testWidgets(
        'lazy fresh cards show dailyCommitment and update reactively on start',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          preferencesProvider.overrideWithValue(PreferencesService(prefs)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme(1.0),
            home: const PlansLibraryScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Fresh card displays dailyCommitment from PlanMetadata without loading JSON.
      expect(find.text('~15-20 min/day'), findsOneWidget);
      expect(container.exists(readingPlanProvider('mccheyne_1yr')), isFalse);

      // Starting the plan via providers updates the Library card reactively.
      container.read(activePlanIdsProvider.notifier).addPlan('mccheyne_1yr');
      container.read(readingPlanProvider('mccheyne_1yr').notifier).startPlan(
            planId: 'mccheyne_1yr',
            paceMode: 'scheduled',
            startDate: DateTime.now(),
          );
      await tester.pump(const Duration(milliseconds: 200));
      expect(container.exists(readingPlanProvider('mccheyne_1yr')), isTrue);
      expect(find.textContaining('My Plans (1)'), findsOneWidget);
    });

    testWidgets('renders cleanly on narrow (360x800) and desktop (1280x800)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final prefsSvc = PreferencesService(prefs);
      prefsSvc.saveActivePlanIds(['mccheyne_1yr', 'chronological_1yr']);
      final container = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(prefsSvc)],
      );
      addTearDown(container.dispose);

      for (final size in const [Size(360, 800), Size(1280, 800)]) {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme(1.0),
              home: const PlansLibraryScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: 'no overflow at $size');
      }

      // On My Plans with 2 active plans, Make primary is offered for secondary.
      await tester.tap(find.textContaining('My Plans'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.more_vert_rounded).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Make primary'), findsOneWidget);
      await tester.tap(find.text('Make primary'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(activePlanIdsProvider).first, 'chronological_1yr');
    });
  });

  group('plans header', () {
    Widget host(Widget child) => MaterialApp(
          theme: AppTheme.lightTheme(1.0),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        );

    testWidgets('streak chip shows the count, and nothing at 0',
        (tester) async {
      await tester.pumpWidget(host(const StreakChip(count: 3)));
      expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.pumpWidget(host(const StreakChip(count: 0)));
      expect(find.byIcon(Icons.local_fire_department_rounded), findsNothing);
    });

    testWidgets('year progress sits on the date row, to its right',
        (tester) async {
      await tester.pumpWidget(host(LibraryHeroHeader(
        weekday: 'THURSDAY',
        date: 'October 22',
        progressLabel: 'Day 295 of 365',
        onProgressPressed: () {},
      )));
      final date = tester.getRect(find.text('October 22'));
      final progress = tester.getRect(find.text('Day 295 of 365'));
      expect(progress.left, greaterThan(date.right));
      // Shares the date's line rather than sitting below it.
      expect(progress.top, lessThan(date.bottom));
    });
  });
}
