import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/state/theme_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/sheets/theme_picker_sheet.dart';

Future<SharedPreferences> _pump(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      preferencesProvider.overrideWithValue(PreferencesService(prefs)),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme(16),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const Scaffold(
        body: SingleChildScrollView(child: ThemePickerBody()),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets('Extras holds the rotation switch and Shuffle, rotation off',
      (tester) async {
    final prefs = await _pump(tester);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(ThemePickerBody)));

    expect(container.read(themeProvider), AppThemeMode.light);
    final rotation = find.byKey(const ValueKey('daily_rotation_switch'));
    await tester.ensureVisible(rotation);
    expect(tester.widget<SwitchListTile>(rotation).value, isFalse);
    expect(find.byKey(const ValueKey('theme_shuffle_button')), findsOneWidget);

    await tester.tap(rotation);
    await tester.pumpAndSettle();
    expect(container.read(themeProvider), AppThemeMode.automatic);
    expect(prefs.getInt('app_theme_mode'), AppThemeMode.automatic.index);

    await tester.tap(rotation);
    await tester.pumpAndSettle();
    expect(container.read(themeProvider), AppThemeMode.light);
    expect(prefs.getInt('app_theme_mode'), AppThemeMode.light.index);
  });
}
