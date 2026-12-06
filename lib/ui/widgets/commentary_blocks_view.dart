import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../state/typography_provider.dart';
import '../../theme/design_tokens.dart';
import '../../utils/commentary_blocks.dart';
import 'prose_text.dart';

/// The body of a commentary entry.
///
/// Print-era volumes carry their structure as `headword--explanation`
/// paragraphs. Those become a word-study panel with one headword per term
/// instead of a wall of prose; ordinary paragraphs keep their own flow.
class CommentaryBlocksView extends StatefulWidget {
  final String text;
  final TypographyState typography;
  final TextStyle? bodyStyle;
  final Color accent;
  final Color ink;
  final int definitionsBeforeMore;

  /// The passage this entry comments on, so book-less citations ("chapter 7",
  /// "verse 44") link to it instead of staying dead text.
  final String? scopeBook;
  final int? scopeChapter;

  const CommentaryBlocksView({
    super.key,
    required this.text,
    required this.typography,
    required this.accent,
    required this.ink,
    this.bodyStyle,
    this.definitionsBeforeMore = 5,
    this.scopeBook,
    this.scopeChapter,
  });

  @override
  State<CommentaryBlocksView> createState() => _CommentaryBlocksViewState();
}

class _CommentaryBlocksViewState extends State<CommentaryBlocksView> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final blocks = parseCommentaryBlocks(widget.text);
    final children = <Widget>[];
    var firstParagraph = true;
    var index = 0;

    while (index < blocks.length) {
      final block = blocks[index];
      if (block.kind == CommentaryBlockKind.definition) {
        final run = <CommentaryBlock>[];
        while (index < blocks.length &&
            blocks[index].kind == CommentaryBlockKind.definition) {
          run.add(blocks[index]);
          index++;
        }
        children.add(_WordStudy(
          definitions: run,
          typography: widget.typography,
          bodyStyle: widget.bodyStyle,
          accent: widget.accent,
          ink: widget.ink,
          scopeBook: widget.scopeBook,
          scopeChapter: widget.scopeChapter,
          showAll: _showAll || run.length <= widget.definitionsBeforeMore,
          onShowAll: () => setState(() => _showAll = true),
        ));
        continue;
      }

      if (block.kind == CommentaryBlockKind.heading) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: Space.lg, bottom: Space.sm),
          child: Text(
            block.text.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: widget.accent,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  fontSize: TypeScale.caption,
                ),
          ),
        ));
      } else {
        children.add(Padding(
          padding: EdgeInsets.only(top: firstParagraph ? 0 : Space.lg),
          child: ProseText(
            text: block.text,
            typography: widget.typography,
            accent: widget.accent,
            baseStyle: firstParagraph
                ? widget.bodyStyle?.copyWith(fontSize: _ledeSize)
                : widget.bodyStyle,
            paragraphGap: Space.md,
            scopeBook: widget.scopeBook,
            scopeChapter: widget.scopeChapter,
          ),
        ));
        firstParagraph = false;
      }
      index++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  double get _ledeSize =>
      (widget.bodyStyle?.fontSize ?? widget.typography.fontSize) + 0.5;
}

class _WordStudy extends StatelessWidget {
  final List<CommentaryBlock> definitions;
  final TypographyState typography;
  final TextStyle? bodyStyle;
  final Color accent;
  final Color ink;
  final bool showAll;
  final VoidCallback onShowAll;
  final String? scopeBook;
  final int? scopeChapter;

  const _WordStudy({
    required this.definitions,
    required this.typography,
    required this.bodyStyle,
    required this.accent,
    required this.ink,
    required this.showAll,
    required this.onShowAll,
    required this.scopeBook,
    required this.scopeChapter,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = showAll ? definitions : definitions.take(5).toList();
    final hidden = definitions.length - visible.length;
    final termStyle = theme.textTheme.bodyLarge?.copyWith(
      fontFamily: typography.fontFamily,
      fontSize: typography.fontSize,
      fontWeight: FontWeight.w700,
      height: 1.35,
      color: ink,
    );
    final glossStyle = (bodyStyle ??
            theme.textTheme.bodyLarge!.copyWith(fontSize: typography.fontSize))
        .copyWith(
      height: 1.55,
      fontWeight: FontWeight.normal,
      color: ink,
    );

    return Container(
      margin: const EdgeInsets.only(top: Space.xl),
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
          Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 13, color: accent),
              const SizedBox(width: 6),
              Text(
                context.l10n.studyWordStudy.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                  fontSize: TypeScale.micro,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.studyTermsCount(definitions.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: ink.withValues(alpha: 0.5),
                    fontSize: TypeScale.micro,
                  ),
                ),
              ),
            ],
          ),
          for (final definition in visible)
            Padding(
              padding: const EdgeInsets.only(top: Space.lg),
              child: _Definition(
                definition: definition,
                termStyle: termStyle,
                glossStyle: glossStyle,
                typography: typography,
                accent: accent,
                scopeBook: scopeBook,
                scopeChapter: scopeChapter,
              ),
            ),
          if (hidden > 0)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: TextButton(
                onPressed: onShowAll,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(kMinTouchTarget),
                  alignment: Alignment.centerLeft,
                  padding: EdgeInsets.zero,
                  foregroundColor: accent,
                ),
                child: Text(
                  context.l10n.studyShowMore(hidden),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Definition extends StatelessWidget {
  final CommentaryBlock definition;
  final TextStyle? termStyle;
  final TextStyle glossStyle;
  final TypographyState typography;
  final Color accent;
  final String? scopeBook;
  final int? scopeChapter;

  const _Definition({
    required this.definition,
    required this.termStyle,
    required this.glossStyle,
    required this.typography,
    required this.accent,
    required this.scopeBook,
    required this.scopeChapter,
  });

  @override
  Widget build(BuildContext context) {
    final language = definition.language;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 7,
          runSpacing: 2,
          children: [
            Text(definition.term ?? '', style: termStyle),
            if (language != null)
              _LanguageTag(language: language, accent: accent),
          ],
        ),
        const SizedBox(height: 3),
        ProseText(
          text: definition.text,
          typography: typography,
          accent: accent,
          baseStyle: glossStyle,
          paragraphGap: Space.md,
          scopeBook: scopeBook,
          scopeChapter: scopeChapter,
        ),
      ],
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
