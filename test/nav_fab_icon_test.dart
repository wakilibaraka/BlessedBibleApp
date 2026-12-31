// FAB icon per tab: Home keeps the settings gear, Settings shows the
// morphing back icon, and the other tabs keep their existing icons.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/state/nav_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/main_nav_screen.dart';
import 'package:the_blessed_bible/ui/screens/read_screen.dart';
import 'package:the_blessed_bible/ui/screens/settings_screen.dart';
import 'package:the_blessed_bible/ui/widgets/animated_background.dart';
import 'package:the_blessed_bible/ui/widgets/settings_back_icon.dart';

void main() {
  Future<void> pumpAtTab(WidgetTester tester, int index) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesProvider.overrideWithValue(PreferencesService(prefs)),
        ],
        child: MaterialApp(
          // The bottom dock's TexturedGlassContainer requires the app's
          // ReadingTokens extension, so use the real theme.
          theme: AppTheme.lightTheme(1.0),
          home: const MainNavScreen(),
        ),
      ),
    );
    // Let the async settings load settle, then switch tabs.
    await tester.pump(const Duration(milliseconds: 400));
    final container =
        ProviderScope.containerOf(tester.element(find.byType(MainNavScreen)));
    container.read(navProvider.notifier).setIndex(index);
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Home FAB keeps the settings gear', (tester) async {
    await pumpAtTab(tester, 0);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(find.byType(SettingsBackIcon), findsNothing);
  });

  testWidgets('Reader supplies its own background', (tester) async {
    await pumpAtTab(tester, 1);
    expect(find.byType(ReadScreen), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AnimatedBackground && widget.tabIndex == 1,
        skipOffstage: false,
      ),
      findsNothing,
    );
  });

  testWidgets('Warm hidden tabs cannot tick while reading', (tester) async {
    await pumpAtTab(tester, 1);
    final settings = find.byType(SettingsScreen, skipOffstage: false);
    await tester.pump(const Duration(seconds: 2));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(TickerMode.valuesOf(tester.element(settings)).enabled, isFalse);
    expect(TickerMode.valuesOf(tester.element(find.byType(ReadScreen))).enabled,
        isTrue);
  });

  testWidgets('Settings FAB shows the morphing back icon', (tester) async {
    await pumpAtTab(tester, 4);
    expect(find.byType(SettingsBackIcon), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_close')), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);
  });
}
