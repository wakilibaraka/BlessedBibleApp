// A running plan can be read straight from the Plans library: one tap on its
// row opens the day the plan would read, instead of the plan page first.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/state/reading_plan_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/plans_library_screen.dart';

void main() {
  testWidgets('an active plan can be read in one tap', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = PreferencesService(prefs)
      ..saveActivePlanIds(['mccheyne_1yr'])
      ..saveReadingPlanState('mccheyne_1yr', {
        'planId': 'mccheyne_1yr',
        'planStartedOn': DateTime.now().toIso8601String(),
        'paceMode': 'scheduled',
        // No reminder time: a state written by an older build still loads.
        'reminderEnabled': false,
      });
    final container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    // The schedule comes from a bundled asset parsed in an isolate, so the
    // provider is built under real async (the detail test's pattern).
    await tester.runAsync(() async {
      container.read(readingPlanProvider('mccheyne_1yr'));
      for (var i = 0; i < 100; i++) {
        if (!container.read(readingPlanProvider('mccheyne_1yr')).isLoading) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    final loaded = container.read(readingPlanProvider('mccheyne_1yr'));
    expect(loaded.error, isNull, reason: loaded.error ?? 'no error');
    expect(loaded.planData, isNotEmpty);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.lightTheme(1.0),
        home: const PlansLibraryScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));

    // One Read in the Today hero, one on the running plan's own row.
    expect(find.text('Read'), findsNWidgets(2));
  });
}
