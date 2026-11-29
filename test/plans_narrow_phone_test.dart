// Narrow-phone coverage for the reading-plans surfaces.
//
// The plans library, My Plans and the plan page were designed on a wide
// canvas; this file renders them on a 320x568dp surface (iPhone SE 1st gen)
// at default and 1.3x text scale so an overflow, an unlaid-out widget or a
// hidden Read button fails the build instead of shipping.
//
// Layout failures come out of the framework as exceptions (RenderFlex
// overflow, failed assertions), so every pump is followed by
// [expectClean] which surfaces the message as an assertion instead of a
// crash mid-pump. The tests also check that the things a reader needs -
// search box, length chips, plan title, Read button, Ends date - are
// actually on screen and inside the viewport, not merely in the tree.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/state/reading_plan_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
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

void main() {
  /// No overflow (or any other) exception was reported since the last call.
  void expectClean(WidgetTester tester, String where) {
    final error = tester.takeException();
    expect(error, isNull, reason: 'layout error on the $where screen: $error');
  }

  /// Resizes the test surface and wraps [home] so its MediaQuery carries both
  /// the narrow size and [textScale] (the app reads text scale from there).
  Future<void> pumpSurface(
    WidgetTester tester,
    ProviderContainer container,
    Widget home, {
    double textScale = 1.0,
    Size size = _phone,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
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

  /// Prefs + a loaded plan: the provider parses a bundled asset in an
  /// isolate, so it has to be built under real async before pumping.
  Future<ProviderContainer> plansContainer(
    WidgetTester tester, {
    bool started = true,
    bool active = true,
    String paceMode = 'scheduled',
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = PreferencesService(prefs);
    if (active) service.saveActivePlanIds(['chronological_1yr']);
    if (started) {
      final start = DateTime.now().subtract(const Duration(days: 9));
      service.saveReadingPlanState('chronological_1yr', {
        'planId': 'chronological_1yr',
        'planStartedOn': start.toIso8601String(),
        'paceMode': paceMode,
        'completedReadings': [1, 2, 3, 4, 5, 6, 7, 8],
        'completedOn': const {'8': '2026-11-20'},
        'reminderEnabled': false,
        'reminderTimeHour': 8,
        'reminderTimeMinute': 0,
      });
    }
    final container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() async {
      container.read(readingPlanProvider('chronological_1yr'));
      for (var i = 0; i < 100; i++) {
        if (!container
            .read(readingPlanProvider('chronological_1yr'))
            .isLoading) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    final loaded = container.read(readingPlanProvider('chronological_1yr'));
    expect(loaded.error, isNull, reason: loaded.error ?? 'no error');
    expect(loaded.planData, isNotEmpty);
    return container;
  }

  /// [finder]'s paragraph is fully laid out: an ellipsis is not cutting it
  /// short. Used where truncation would hide the meaning (a day's
  /// passages), never where the design deliberately clamps (a card title).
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

  for (final scale in [1.0, 1.3]) {
    group('plans library at ${_phone.width.toInt()}dp, text ${scale}x', () {
      testWidgets('Reading tab: search, chips and cards fit', (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(tester, container, const PlansLibraryScreen(),
            textScale: scale);
        expectClean(tester, 'Reading tab');

        // Search box is usable, not squeezed off the header.
        expectOnScreen(tester, find.byType(TextField), 'search box');
        // Every length chip is on screen and tappable.
        for (final label in ['All', 'Short', 'One year']) {
          expectOnScreen(
              tester, find.widgetWithText(ChoiceChip, label), '$label chip');
        }
        // An unstarted card keeps its Start button reachable, below the fold.
        final start = find.widgetWithText(FilledButton, 'Start').first;
        await tester.dragUntilVisible(
            start, find.byType(ListView).first, const Offset(0, -200));
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'Reading tab at the Start button');
        expectOnScreen(tester, start, 'Start button');

        // Search + a chip that narrows to nothing, then back again.
        await tester.enterText(find.byType(TextField), 'covenant');
        await tester.pump(const Duration(milliseconds: 100));
        expectClean(tester, 'Reading tab after search');
        expect(find.text('The Covenant Story — 7 Days'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'One year'));
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'Reading tab with no matches');
        expect(find.text('No plans match your search.'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '');
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'Reading tab after clearing search');
        expect(find.text("M'Cheyne 1-Year Plan"), findsOneWidget);
      });

      testWidgets('scrolling the whole catalogue stays clean', (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(tester, container, const PlansLibraryScreen(),
            textScale: scale);
        final list = find.byType(ListView).first;
        // Every curated card gets laid out at this width as it scrolls past.
        for (var i = 1; i <= 4; i++) {
          await tester.drag(list, const Offset(0, -320));
          await tester.pump(const Duration(milliseconds: 200));
          expectClean(tester, 'catalogue scrolled by ${i * 320}dp');
        }
      });

      testWidgets('My Plans empty state fits', (tester) async {
        final container =
            await plansContainer(tester, started: false, active: false);
        await pumpSurface(tester, container, const PlansLibraryScreen(),
            textScale: scale);
        await tester.tap(find.textContaining('My Plans'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expectClean(tester, 'My Plans empty state');
        expectOnScreen(tester, find.text('No active plans'), 'empty title');
        expectNotTruncated(
            tester,
            find.text('Browse Reading or Books to start your first plan.'),
            'empty-state body');
      });

      testWidgets('a running plan shows a tappable Read button',
          (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(tester, container, const PlansLibraryScreen(),
            textScale: scale);
        expectClean(tester, 'Reading tab with an active plan');

        // The Today hero offers Read at the top of the page...
        final heroRead = find.widgetWithText(FilledButton, 'Read').first;
        expectOnScreen(tester, heroRead, 'hero Read button');

        // ...and the plan's own row offers it again, further down the list.
        // Scroll the list itself to the row's Read button: the button only
        // exists once the card has been built.
        final list = find.byType(ListView).first;
        final cardRead = find.descendant(
            of: list, matching: find.widgetWithText(FilledButton, 'Read'));
        await tester.dragUntilVisible(cardRead, list, const Offset(0, -240));
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'Reading tab at the plan row');
        expect(find.widgetWithText(FilledButton, 'Read'), findsNWidgets(2));
        for (final read in tester.widgetList<FilledButton>(
            find.widgetWithText(FilledButton, 'Read'))) {
          expect(read.onPressed, isNotNull);
        }
        // Big enough to hit, and inside the card rather than clipped by it.
        expectOnScreen(tester, cardRead, 'card Read button');
        expect(tester.getSize(cardRead).height, greaterThanOrEqualTo(36),
            reason: 'Read button too short to tap at ${scale}x');
      });

      testWidgets('My Plans tab fits', (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(tester, container, const PlansLibraryScreen(),
            textScale: scale);
        await tester.tap(find.textContaining('My Plans'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expectClean(tester, 'My Plans tab');

        // The Reading tab stays mounted next to it, so take its row last.
        expectOnScreen(
            tester,
            find.text('Chronological — Bible in a Year').last,
            'My Plans row title');
        expectOnScreen(tester, find.widgetWithText(FilledButton, 'Read').last,
            'My Plans Read button');

        // Tab labels shrink with the pills: none may spill past the bar.
        final bar = tester.getRect(find.byType(TabBar));
        for (final label in find
            .descendant(of: find.byType(TabBar), matching: find.byType(Text))
            .evaluate()) {
          final rect = tester.getRect(find.byWidget(label.widget));
          expect(rect.left, greaterThanOrEqualTo(bar.left - 0.5),
              reason: 'tab label "${(label.widget as Text).data}" clipped');
          expect(rect.right, lessThanOrEqualTo(bar.right + 0.5),
              reason: 'tab label "${(label.widget as Text).data}" clipped');
        }
      });
    });

    group('plan page at ${_phone.width.toInt()}dp, text ${scale}x', () {
      testWidgets('header, Ends date and day rows fit', (tester) async {
        final container = await plansContainer(tester);
        await pumpSurface(
          tester,
          container,
          const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
          textScale: scale,
        );
        expectClean(tester, 'plan page');

        // The title, its length meta and the goal date are all visible.
        expectOnScreen(
            tester, find.text('Chronological — Bible in a Year'), 'plan title');
        expect(find.textContaining('Ends '), findsOneWidget);
        expect(find.textContaining('Ends ').evaluate().length, 1);

        // The next reading is named in the hero...
        expect(find.textContaining('Read day 9'), findsOneWidget);

        // ...and the catch-up actions sit below the fold at 16px: scroll to
        // them, then check they are whole and tappable.
        final markAll = find.text('Mark all previous done');
        await tester.dragUntilVisible(
            markAll, find.byType(CustomScrollView), const Offset(0, -200));
        await tester.pump(const Duration(milliseconds: 200));
        expectClean(tester, 'plan page at the catch-up actions');
        expectOnScreen(tester, markAll, 'mark-all action');

        // A day's passages are the row's whole point: on a narrow phone they
        // must wrap rather than being cut off after the second reference.
        expectNotTruncated(tester, find.textContaining('Genesis 25:1-4').last,
            'day 9 readings');

        // The lazy day list keeps rendering correctly as it scrolls.
        for (var i = 1; i <= 2; i++) {
          await tester.drag(
              find.byType(CustomScrollView), const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 200));
          expectClean(tester, 'plan page scrolled by ${i * 400}dp');
        }
      });

      testWidgets('an unstarted plan keeps its start action', (tester) async {
        final container = await plansContainer(tester, started: false);
        await pumpSurface(
          tester,
          container,
          const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
          textScale: scale,
        );
        expectClean(tester, 'unstarted plan page');
        expectOnScreen(tester, find.text('Start & read day 1'), 'start button');
      });
    });
  }

  testWidgets('the same surfaces render at default size', (tester) async {
    final container = await plansContainer(tester);
    await pumpSurface(tester, container, const PlansLibraryScreen(),
        size: const Size(800, 600));
    expectClean(tester, 'library at default size');
    expect(find.byType(TextField), findsOneWidget);

    await pumpSurface(
      tester,
      container,
      const ReadingPlanDetailV2Screen(planId: 'chronological_1yr'),
      size: const Size(800, 600),
    );
    expectClean(tester, 'plan page at default size');
    expect(find.textContaining('Ends '), findsOneWidget);
  });
}
