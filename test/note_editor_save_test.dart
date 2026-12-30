// The note editor's Save button stays disabled until both the title and the
// body have text, so a tap on an empty form cannot silently do nothing.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/ui/screens/notes_list_screen.dart';

void main() {
  testWidgets('Save note is disabled until title and body have text',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(PreferencesService(prefs)),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme(1.0),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: Builder(
              builder: (ctx) => TextButton(
                onPressed: () => showAddNoteSheet(ctx, ref, Theme.of(ctx)),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();

    FilledButton save() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    final fields = find.byType(TextField);

    expect(save().onPressed, isNull);

    await tester.enterText(fields.at(0), 'Title only');
    await tester.pump();
    expect(save().onPressed, isNull);

    await tester.enterText(fields.at(1), 'Body text');
    await tester.pump();
    expect(save().onPressed, isNotNull);

    await tester.enterText(fields.at(0), '   ');
    await tester.pump();
    expect(save().onPressed, isNull);
  });
}
