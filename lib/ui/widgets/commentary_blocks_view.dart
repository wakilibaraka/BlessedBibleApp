import 'package:flutter/material.dart';

import '../../state/typography_provider.dart';
import '../../theme/design_tokens.dart';
import '../../utils/commentary_blocks.dart';
import 'prose_text.dart';

/// The body of a commentary entry.
///
/// Word-study `headword--explanation` blocks live in the Word Study tab, so
/// this view renders only headings and prose.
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
  @override
  Widget build(BuildContext context) {
    final blocks = parseCommentaryBlocks(widget.text);
    final children = <Widget>[];
    var firstParagraph = true;

    for (final block in blocks) {
      if (block.kind == CommentaryBlockKind.definition) continue;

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
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  double get _ledeSize =>
      (widget.bodyStyle?.fontSize ?? widget.typography.fontSize) + 0.5;
}
