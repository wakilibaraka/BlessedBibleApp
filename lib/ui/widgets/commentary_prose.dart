import 'package:flutter/material.dart';

import '../../data/localized_book_names.dart';
import '../../state/typography_provider.dart';
import '../../theme/design_tokens.dart';
import '../../l10n/l10n.dart';
import '../../utils/prose.dart';
import 'verse_link_text.dart';

/// The verse under discussion, as a pull-quote above the commentary.
///
/// [refined] is the editorial layout (accent rule, left-aligned quote);
/// otherwise the original centred card is rendered.
class CommentaryVerseCard extends StatefulWidget {
  final String reference;
  final String verseText;
  final VoidCallback? onTap;
  final bool refined;
  final Color ink;
  final Color accent;
  final Color surface;
  final Color border;
  final Color shadow;
  final TypographyState typography;

  const CommentaryVerseCard({
    super.key,
    required this.reference,
    required this.verseText,
    required this.ink,
    required this.accent,
    required this.surface,
    required this.border,
    required this.shadow,
    required this.typography,
    this.onTap,
    this.refined = true,
  });

  @override
  State<CommentaryVerseCard> createState() => _CommentaryVerseCardState();
}

class _CommentaryVerseCardState extends State<CommentaryVerseCard> {
  bool _expanded = false;

  /// Verses longer than this get a "show more" control; below it the clamp
  /// would never trigger and the extra row is just noise.
  bool get _clampable => normalizeProse(widget.verseText).length > 220;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = typographicProse(normalizeProse(widget.verseText));

    final cardStyle = theme.textTheme.titleMedium?.copyWith(
      height: 1.6,
      fontSize: widget.typography.fontSize * 1.02,
      fontFamily: widget.typography.fontFamily,
      fontStyle: widget.typography.fontStyle,
      fontWeight: FontWeight.w500,
      color: widget.ink,
    );

    final verse = VerseLinkText(
      text: text,
      parseMarkup: true,
      maxLines: _expanded ? null : (_clampable ? 7 : null),
      defaultStyle: cardStyle,
      referenceStyle: cardStyle?.copyWith(
        color: widget.accent,
        fontWeight: FontWeight.w600,
      ),
      numberStyle: cardStyle?.copyWith(
        color: widget.accent,
        fontWeight: FontWeight.w700,
        decoration: TextDecoration.underline,
        decorationColor: widget.accent.withValues(alpha: 0.7),
      ),
      underlineStyle: cardStyle?.copyWith(
        decoration: TextDecoration.underline,
        decorationColor: widget.accent.withValues(alpha: 0.7),
      ),
    );

    if (!widget.refined) {
      return GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          decoration: BoxDecoration(
            color: widget.surface,
            borderRadius: BorderRadius.circular(Radii.xxl),
            border: Border.all(color: widget.border),
            boxShadow: [
              BoxShadow(
                  color: widget.shadow,
                  blurRadius: 20,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '\u201c$text\u201d',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.42,
                  fontSize: widget.typography.fontSize * 1.05,
                  fontFamily: widget.typography.fontFamily,
                  fontStyle: widget.typography.fontStyle,
                  color: widget.ink,
                ),
              ),
              const SizedBox(height: 8),
              _OpenInContext(
                  accent: widget.accent,
                  onTap: widget.onTap,
                  alignStart: false),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: widget.surface,
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: widget.border),
        boxShadow: [
          BoxShadow(
            color: widget.shadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.xl),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 3, color: widget.accent.withValues(alpha: 0.7)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 10, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: Space.sm,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.format_quote_rounded,
                                  size: 15, color: widget.accent),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  context.referenceInLocale(widget.reference),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: widget.accent,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          _OpenInContext(
                              accent: widget.accent,
                              onTap: widget.onTap,
                              alignStart: true,
                              compact: true),
                        ],
                      ),
                      const SizedBox(height: 2),
                      verse,
                      if (_clampable && !_expanded)
                        TextButton(
                          onPressed: () => setState(() => _expanded = true),
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(kMinTouchTarget),
                            alignment: Alignment.centerLeft,
                            padding: EdgeInsets.zero,
                            foregroundColor: widget.accent,
                          ),
                          child: Text(
                            context.l10n.studyShowMore(1),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: widget.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card's single action: leave the sheet and open the passage in the
/// reader. Kept at a full touch target so it is not a small text hint.
class _OpenInContext extends StatelessWidget {
  final Color accent;
  final VoidCallback? onTap;
  final bool alignStart;
  final bool compact;

  const _OpenInContext({
    required this.accent,
    required this.onTap,
    required this.alignStart,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: kMinTouchTarget,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.sm),
        child: Padding(
          padding: compact
              ? const EdgeInsets.symmetric(horizontal: 4)
              : EdgeInsets.zero,
          child: Row(
            mainAxisSize: alignStart ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment:
                alignStart ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  context.l10n.studyTapToReadInContext,
                  maxLines: compact ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent.withValues(alpha: 0.85),
                    fontSize: compact ? TypeScale.micro : null,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward_rounded,
                  size: 13, color: accent.withValues(alpha: 0.85)),
            ],
          ),
        ),
      ),
    );
  }
}
