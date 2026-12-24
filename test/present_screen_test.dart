import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/data/models/bible_model.dart';
import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/services/window_mode.dart';
import 'package:the_blessed_bible/state/bible_provider.dart';
import 'package:the_blessed_bible/ui/screens/present_screen.dart';

/// The projector view: which verse it opens on, what a remote's arrow keys do,
/// and the macOS and Windows fullscreen transitions.
void main() {
  final verses = [
    BibleVerse(
        number: 1, text: 'In the beginning God created the heaven and earth.'),
    BibleVerse(number: 2, text: 'And the earth was without form, and void.'),
    BibleVerse(number: 3, text: 'And God said, Let there be light.'),
  ];

  Future<void> pump(WidgetTester tester, {int startVerse = 1}) async {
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
          home: PresentScreen(
            bookNumber: 1,
            bookName: 'Genesis',
            chapterNumber: 1,
            startVerse: startVerse,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Runs [body] as if it were on [platform], with the window channel mocked.
  Future<void> asPlatform(WidgetTester tester, TargetPlatform platform,
      Future<void> Function(List<bool> calls) body) async {
    debugDefaultTargetPlatformOverride = platform;
    final calls = <bool>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(WindowMode.channel, (call) async {
      if (call.method == 'setFullScreen') {
        calls.add((call.arguments as Map)['value'] as bool);
      }
      return null;
    });
    try {
      await body(calls);
    } finally {
      messenger.setMockMethodCallHandler(WindowMode.channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
  }

  testWidgets('opens on verse 1 by default', (tester) async {
    await pump(tester);
    expect(find.textContaining('In the beginning'), findsOneWidget);
    expect(find.text('Genesis 1:1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('opens on the verse the reader was showing', (tester) async {
    // The reader passes the verse number at the top of its viewport.
    await pump(tester, startVerse: 2);
    expect(find.textContaining('without form'), findsOneWidget);
    expect(find.text('Genesis 1:2'), findsOneWidget);
    expect(find.textContaining('In the beginning'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a verse number past the end lands on the last verse',
      (tester) async {
    await pump(tester, startVerse: 99);
    expect(find.textContaining('Let there be light'), findsOneWidget);
    expect(find.text('Genesis 1:3'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('arrow keys, blackout and reference toggles', (tester) async {
    await pump(tester, startVerse: 2);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.textContaining('Let there be light'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.textContaining('without form'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.textContaining('without form'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.textContaining('without form'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(find.text('Genesis 1:2'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the size keys resize the verse, including the plus key',
      (tester) async {
    await pump(tester);
    double size() => tester
        .widget<Text>(find.textContaining('In the beginning'))
        .style!
        .fontSize!;
    final base = size();

    // "+" is shift and equals on a Mac keyboard, so the size key arrives
    // with a modifier held. The simulator cannot synthesise the `add` key
    // itself, so this drives the physical equals key with shift down.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    final bigger = size();
    expect(bigger, greaterThan(base));

    await tester.sendKeyEvent(LogicalKeyboardKey.minus);
    await tester.pump();
    expect(size(), lessThan(bigger));

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'on a Mac the presenter goes fullscreen, F toggles it, leaving '
      'restores the window', (tester) async {
    await asPlatform(tester, TargetPlatform.macOS, (calls) async {
      await pump(tester, startVerse: 2);
      // Opening the projector is the one action that fills the screen.
      expect(calls, [true]);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(calls, [true, false]);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(calls, [true, false, true]);

      // Leaving the projector hands the window back.
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(calls.last, false);
    });
  });

  testWidgets('on Windows F toggles fullscreen and leaving restores the window',
      (tester) async {
    await asPlatform(tester, TargetPlatform.windows, (calls) async {
      await pump(tester, startVerse: 2);
      expect(calls, [true]);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(calls, [true, false]);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pump();
      expect(calls, [true, false, true]);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(calls.last, false);
    });
  });

  testWidgets('a phone never asks the window channel for fullscreen',
      (tester) async {
    await asPlatform(tester, TargetPlatform.android, (calls) async {
      await pump(tester);
      expect(calls, isEmpty);
    });
  });

  testWidgets('half taps step a verse when the screen is not blacked out',
      (tester) async {
    await pump(tester, startVerse: 2);

    await tester.tapAt(const Offset(700, 300));
    await tester.pump();
    expect(find.text('Genesis 1:3'), findsOneWidget);

    await tester.tapAt(const Offset(100, 300));
    await tester.pump();
    expect(find.text('Genesis 1:2'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a tap while blacked out brings the verse back, not the next one',
      (tester) async {
    await pump(tester, startVerse: 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(find.textContaining('without form'), findsNothing);

    // Either half only clears the blackout: the operator keeps their place.
    await tester.tapAt(const Offset(100, 300));
    await tester.pump();
    expect(find.text('Genesis 1:2'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    await tester.tapAt(const Offset(700, 300));
    await tester.pump();
    expect(find.text('Genesis 1:2'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });

  /// Opens the projector over an app screen, the way the reader and a launch
  /// straight into a verse both do.
  Future<void> pumpPushed(
    WidgetTester tester, {
    int chapterNumber = 1,
    List<BibleVerse>? chapter,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesProvider.overrideWithValue(PreferencesService(prefs)),
          translationChapterProvider
              .overrideWith((ref, key) async => chapter ?? verses),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PresentScreen(
                        bookNumber: 1,
                        bookName: 'Genesis',
                        chapterNumber: chapterNumber,
                      ),
                    ),
                  ),
                  child: const Text('reader'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('reader'));
    await tester.pumpAndSettle();
  }

  testWidgets('escape leaves the projector back to the screen behind it',
      (tester) async {
    await pumpPushed(tester);
    expect(find.text('Genesis 1:1'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('reader'), findsOneWidget);
    expect(find.text('Genesis 1:1'), findsNothing);
  });

  testWidgets('escape still works when the chapter has nothing to show',
      (tester) async {
    await pumpPushed(tester, chapterNumber: 99, chapter: const []);
    expect(find.text('Genesis 1:1'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('reader'), findsOneWidget);
  });
}
