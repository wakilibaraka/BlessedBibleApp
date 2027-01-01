import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/l10n/generated/app_localizations.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/main_nav_screen.dart';

void main() {
  testWidgets('casting lots dialog shows themed die, spins, then closes', (
    tester,
  ) async {
    final theme = AppTheme.lightTheme(1.0);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const CastingLotsDialog(),
              ),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('go'));
    await tester.pump();
    expect(find.byType(CastingLotsDialog), findsOneWidget);
    expect(find.text('Casting lots...'), findsOneWidget);
    final icon = tester.widget<Icon>(find.byIcon(Icons.casino_rounded));
    expect(icon.color, theme.colorScheme.primary);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(CastingLotsDialog), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(CastingLotsDialog), findsNothing);
  });
}
