import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/ui/screens/present_screen.dart';

/// The projector view: what a remote's arrow keys and the two toggle keys do.
void main() {
  final verses = [
    BibleVerse(
        number: 1, text: 'In the beginning God created the heaven and earth.'),
    BibleVerse(number: 2, text: 'And the earth was without form, and void.'),
  ];

  Future<void> pump(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesProvider.overrideWithValue(PreferencesService(prefs)),
          translationChapterProvider.overrideWith((ref, key) async => verses),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PresentScreen(
            bookNumber: 1,
            bookName: 'Genesis',
            chapterNumber: 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens on verse 1 and advances with the arrow keys',
      (tester) async {
    await pump(tester);
    expect(find.textContaining('In the beginning'), findsOneWidget);
    expect(find.text('Genesis 1:1'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();

    expect(find.textContaining('without form'), findsOneWidget);
    expect(find.text('Genesis 1:2'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.textContaining('In the beginning'), findsOneWidget);

    // Let the hint timer finish so no timer outlives the test.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('B blacks the screen out twice and R hides the reference',
      (tester) async {
    await pump(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.textContaining('In the beginning'), findsNothing);
    expect(find.text('Genesis 1:1'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.textContaining('In the beginning'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(find.text('Genesis 1:1'), findsNothing);
    expect(find.textContaining('In the beginning'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });
}
