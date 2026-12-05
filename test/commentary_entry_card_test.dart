import 'package:flutter/material.dart';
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

  testWidgets('renders the word study instead of raw double hyphens',
      (tester) async {
    final tokens = AppTheme.lightTheme(16).extension<ReadingTokens>()!;
    await tester.pumpWidget(_app(CommentaryEntryCard(
      entry: _entry(),
      typography: const TypographyState(),
      tokens: tokens,
    )));

    expect(find.text('gave'), findsOneWidget);
    expect(find.text('tenth … of all'), findsOneWidget);
    expect(find.textContaining('GK'), findsOneWidget);
    expect(find.textContaining('--', findRichText: true), findsNothing);
  });
}
