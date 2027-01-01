import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_blessed_bible/l10n/l10n.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/models/study_content_category.dart';
import 'package:the_blessed_bible/state/typography_provider.dart';
import 'package:the_blessed_bible/theme/app_theme.dart';
import 'package:the_blessed_bible/theme/reading_tokens.dart';
import 'package:the_blessed_bible/ui/widgets/commentary_entry_card.dart';

const _source = 'Commentary Critical and Explanatory on the Whole Bible (1871)';
const _author = 'Robert Jamieson, A. R. Fausset and David Brown';

CommentaryEntry _entry() => CommentaryEntry(
      id: 'heb-7-2',
      author: _author,
      source: _source,
      scope:
          CommentaryScope(type: 'verse', book: 'Hebrews', chapter: 7, verse: 2),
      text: 'gave--Greek, "apportioned"; assigned as his portion.\n\n'
          'tenth ... of all--namely, the booty taken.',
      category: StudyContentCategory.commentary,
    );

Widget _app(Widget child) => MaterialApp(
      theme: AppTheme.lightTheme(16),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('large text wraps the source and report includes id and scope',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 650);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    String? report;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<Object?, Object?>;
        report = args['text'] as String?;
      }
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(_app(Builder(
        builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: CommentaryEntryCard(
                entry: _entry(),
                typography: const TypographyState(),
                tokens: AppTheme.lightTheme(16).extension<ReadingTokens>()!,
              ),
            ))));
    final title = tester.renderObject<RenderParagraph>(find.text(_source));
    expect(title.didExceedMaxLines, isFalse);
    final button = find.byTooltip('Report this text');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(report, contains('heb-7-2'));
    expect(report, contains('"verse":2'));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'listen shows a message instead of crashing without a voice engine',
      (tester) async {
    const speech = MethodChannel('blessed/commentary_speech');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        speech, (call) async => throw PlatformException(code: 'failed'));
    addTearDown(() => messenger.setMockMethodCallHandler(speech, null));
    final tokens = AppTheme.lightTheme(16).extension<ReadingTokens>()!;
    await tester.pumpWidget(ProviderScope(
      child: _app(CommentaryEntryCard(
        entry: _entry(),
        typography: const TypographyState(),
        tokens: tokens,
      )),
    ));
    final button = find.byTooltip('Listen to this commentary');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.text('Could not read aloud. Check your device’s speech settings.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the whole source title, not "Comment…"', (tester) async {
    final tokens = AppTheme.lightTheme(16).extension<ReadingTokens>()!;
    await tester.pumpWidget(_app(CommentaryEntryCard(
      entry: _entry(),
      typography: const TypographyState(),
      tokens: tokens,
      scopeLabel: 'Verse 2',
    )));

    expect(find.text(_source), findsOneWidget);
    expect(find.text(_author), findsOneWidget);
    expect(find.text('Verse 2'), findsOneWidget);
  });

  testWidgets('keeps word study blocks out of the commentary card',
      (tester) async {
    final tokens = AppTheme.lightTheme(16).extension<ReadingTokens>()!;
    final entry = CommentaryEntry(
      id: 'heb-7-2',
      author: _author,
      source: _source,
      scope:
          CommentaryScope(type: 'verse', book: 'Hebrews', chapter: 7, verse: 2),
      text: 'gave--Greek, "apportioned"; assigned as his portion.\n\n'
          'The law was weak through the flesh -- not through any fault.',
      category: StudyContentCategory.commentary,
    );
    await tester.pumpWidget(_app(CommentaryEntryCard(
      entry: entry,
      typography: const TypographyState(),
      tokens: tokens,
    )));

    expect(find.text('gave'), findsNothing);
    expect(find.textContaining('apportioned'), findsNothing);
    expect(find.textContaining('weak through the flesh —', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('--', findRichText: true), findsNothing);
  });
}
