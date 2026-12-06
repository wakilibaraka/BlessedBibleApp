import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../models/commentary_entry.dart';
import '../../models/study_content_category.dart';
import '../../state/typography_provider.dart';
import '../../theme/design_tokens.dart';
import '../../theme/reading_tokens.dart';
import 'commentary_blocks_view.dart';

/// One commentary entry: who wrote it, what it covers, and the study text.
///
/// The source title gets its own two-line block so a long volume name
/// ("Commentary Critical and Explanatory on the Whole Bible") is readable
/// instead of being clipped to "Comment…" beside the author and the actions.
class CommentaryEntryCard extends StatelessWidget {
  final CommentaryEntry entry;
  final TypographyState typography;
  final ReadingTokens tokens;
  final String? scopeLabel;
  final VoidCallback? onShare;

  /// Draw the surrounding card. Inline use (inside a section) leaves it off.
  final bool standalone;

  const CommentaryEntryCard({
    super.key,
    required this.entry,
    required this.typography,
    required this.tokens,
    this.scopeLabel,
    this.onShare,
    this.standalone = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDevotional = entry.category == StudyContentCategory.devotional;
    final source = entry.source.isNotEmpty
        ? entry.source
        : context.l10n.studyCommentaryEyebrow;
    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(
      fontSize: typography.fontSize,
      height: typography.lineHeight,
      fontFamily: typography.fontFamily,
      fontStyle: typography.fontStyle,
      color: tokens.readingInk,
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SourceMonogram(source: source, accent: tokens.readingAccent),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      height: 1.25,
                      color: tokens.readingAccent,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.author,
                    // A three-name credit line needs two lines on a narrow
                    // phone; clipping it to one would ellipsize the author.
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tokens.readingInkMuted,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
            if (scopeLabel != null) ...[
              const SizedBox(width: Space.sm),
              _ScopeTag(label: scopeLabel!, accent: tokens.readingAccent),
            ],
            if (onShare != null)
              IconButton(
                tooltip: context.l10n.commonShare,
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                constraints: const BoxConstraints(
                    minWidth: kMinTouchTarget, minHeight: kMinTouchTarget),
                icon: Icon(
                  Icons.ios_share_rounded,
                  color: tokens.readingAccent.withValues(alpha: 0.8),
                ),
                onPressed: onShare,
              ),
          ],
        ),
        if (isDevotional) ...[
          const SizedBox(height: Space.md),
          Row(
            children: [
              Icon(Icons.favorite_rounded,
                  size: 13, color: tokens.readingAccent),
              const SizedBox(width: 5),
              Text(
                context.l10n.studyCategoryDevotional.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: tokens.readingAccent,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  fontSize: TypeScale.micro,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: Space.lg),
        CommentaryBlocksView(
          text: entry.text,
          typography: typography,
          accent: tokens.readingAccent,
          ink: tokens.readingInk,
          bodyStyle: bodyStyle,
          scopeBook: entry.scope.book,
          scopeChapter: entry.scope.chapter,
        ),
      ],
    );

    // A wide window must not stretch the study into 120-character lines.
    final capped = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Layout.readingMaxWidth),
        child: content,
      ),
    );

    if (!standalone) return capped;

    return Container(
      margin: const EdgeInsets.only(bottom: Space.md),
      padding:
          const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.sm, Space.lg),
      decoration: BoxDecoration(
        color: isDevotional
            ? tokens.readingAccent.withValues(alpha: 0.05)
            : tokens.readingSurface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(
          color: isDevotional
              ? tokens.readingAccent.withValues(alpha: 0.22)
              : tokens.readingBorder.withValues(alpha: 0.6),
        ),
      ),
      child: capped,
    );
  }
}

class _SourceMonogram extends StatelessWidget {
  final String source;
  final Color accent;

  const _SourceMonogram({required this.source, required this.accent});

  @override
  Widget build(BuildContext context) {
    final initial =
        source.trim().isEmpty ? 'C' : source.trim()[0].toUpperCase();
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Text(
        initial,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
      ),
    );
  }
}

class _ScopeTag extends StatelessWidget {
  final String label;
  final Color accent;

  const _ScopeTag({required this.label, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              fontSize: TypeScale.micro,
            ),
      ),
    );
  }
}
