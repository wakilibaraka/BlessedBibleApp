import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../models/commentary_entry.dart';
import '../../state/bible_provider.dart';
import '../../state/translation_provider.dart';
import '../../state/typography_provider.dart';
import '../../state/word_study_provider.dart';
import '../../theme/design_tokens.dart';
import '../../theme/reading_tokens.dart';
import '../../utils/word_study.dart';
import '../screens/concordance_screen.dart';
import '../sheets/translation_picker_sheet.dart';
import 'prose_text.dart';
import 'strongs_entry_sheet.dart';

/// The Word Study tab body: terms from the verse's commentary entries, with
/// Strong's and concordance links.
class WordStudyView extends ConsumerWidget {
  final String book;
  final int chapter;
  final int? verse;
  final List<CommentaryEntry> entries;
  final ReadingTokens tokens;
  final TypographyState typography;

  const WordStudyView({
    super.key,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.entries,
    required this.tokens,
    required this.typography,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final accent = tokens.readingAccent;
    final ink = tokens.readingInk;
    final terms = wordStudyTermsFor(entries);

    if (terms.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(
            vertical: Space.xxxl, horizontal: Space.lg),
        decoration: BoxDecoration(
          color: tokens.readingSurface,
          borderRadius: BorderRadius.circular(Radii.xl),
          border: Border.all(color: tokens.readingBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.translate_rounded,
                size: 48, color: accent.withValues(alpha: 0.4)),
            const SizedBox(height: Space.lg),
            Text(
              l10n.studyNoWordStudyYet,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.readingInkMuted,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    final books = ref.watch(bibleProvider).books;
    int? bookNumber;
    final wanted = book.toLowerCase();
    for (var i = 0; i < books.length; i++) {
      final b = books[i];
      if (b.name.toLowerCase() == wanted ||
          b.abbreviation.toLowerCase() == wanted) {
        bookNumber = i + 1;
        break;
      }
    }
    final strongsWords = (verse != null && bookNumber != null)
        ? ref
                .watch(wordStudyStrongsProvider((
                  bookNumber: bookNumber,
                  chapter: chapter,
                  verse: verse!,
                )))
                .value ??
            const <String, List<String>>{}
        : const <String, List<String>>{};
    final translations = ref.watch(availableTranslationsProvider).value;
    final packMissing = verse != null &&
        bookNumber != null &&
        translations != null &&
        !translations.any((t) => t.translationId == 'kjv_strongs');

    final grouped = <String, List<WordStudyTerm>>{};
    for (final term in terms) {
      grouped
          .putIfAbsent(
              term.source.isEmpty ? l10n.studyCommentaryEyebrow : term.source,
              () => [])
          .add(term);
    }

    final termStyle = theme.textTheme.bodyLarge?.copyWith(
      fontFamily: typography.fontFamily,
      fontSize: typography.fontSize,
      fontWeight: FontWeight.w700,
      height: 1.35,
      color: ink,
    );
    final glossStyle = theme.textTheme.bodyLarge!.copyWith(
      fontFamily: typography.fontFamily,
      fontSize: typography.fontSize,
      height: 1.55,
      fontWeight: FontWeight.normal,
      color: ink,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: Space.lg, bottom: Space.xs),
            child: Text(
              group.key.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                fontSize: TypeScale.micro,
              ),
            ),
          ),
          for (final term in group.value)
            _TermCard(
              term: term,
              strongsIds: strongsIdsForTerm(term.term, strongsWords),
              book: book,
              chapter: chapter,
              typography: typography,
              termStyle: termStyle,
              glossStyle: glossStyle,
              accent: accent,
              ink: ink,
            ),
        ],
        if (packMissing)
          Padding(
            padding: const EdgeInsets.only(top: Space.xl),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.settingsStrongsPackRequired('7.7 MB'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.readingInkMuted,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useRootNavigator: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const TranslationPickerSheet(),
                    );
                  },
                  child: Text(l10n.settingsStrongsGetIt),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TermCard extends StatelessWidget {
  final WordStudyTerm term;
  final List<String> strongsIds;
  final String book;
  final int chapter;
  final TypographyState typography;
  final TextStyle? termStyle;
  final TextStyle glossStyle;
  final Color accent;
  final Color ink;

  const _TermCard({
    required this.term,
    required this.strongsIds,
    required this.book,
    required this.chapter,
    required this.typography,
    required this.termStyle,
    required this.glossStyle,
    required this.accent,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = term.language;
    return Container(
      margin: const EdgeInsets.only(top: Space.md),
      padding:
          const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: accent.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 7,
            runSpacing: 2,
            children: [
              Text(term.term, style: termStyle),
              if (language != null)
                _LanguageTag(language: language, accent: accent),
            ],
          ),
          const SizedBox(height: 3),
          ProseText(
            text: term.gloss,
            typography: typography,
            accent: accent,
            baseStyle: glossStyle,
            paragraphGap: Space.md,
            scopeBook: book,
            scopeChapter: chapter,
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final id in strongsIds)
                Tooltip(
                  message: l10n.studyStrongsChip(id),
                  child: ActionChip(
                    label: Text(id),
                    onPressed: () => showStrongsEntrySheet(context, id),
                  ),
                ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => ConcordanceScreen(initialWord: term.term),
                    ),
                  );
                },
                icon: const Icon(Icons.format_list_bulleted_rounded, size: 16),
                label: Text(l10n.studyConcordanceEyebrow),
                style: TextButton.styleFrom(
                  foregroundColor: accent,
                  minimumSize: const Size(0, kMinTouchTarget),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LanguageTag extends StatelessWidget {
  final String language;
  final Color accent;

  const _LanguageTag({required this.language, required this.accent});

  @override
  Widget build(BuildContext context) {
    final short = language.toLowerCase().startsWith('g')
        ? context.l10n.studyGreekLabel
        : context.l10n.studyHebrewLabel;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.xs),
      ),
      child: Text(
        short.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              fontSize: TypeScale.micro,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}
