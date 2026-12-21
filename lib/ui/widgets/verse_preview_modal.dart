import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';
import '../../l10n/l10n.dart';
import '../../data/localized_book_names.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/bible_provider.dart';
import '../../state/typography_provider.dart';
import 'passage_reader_link.dart';
import '../../utils/passage.dart';
import 'textured_glass_container.dart';

class VersePreviewModal extends ConsumerWidget {
  final String reference;
  final String bookName;
  final int chapter;
  final int startVerse;
  final int? endVerse;

  /// Last chapter for cross-chapter ranges (Genesis 1:1-3:24).
  /// Defaults to [chapter] (single-chapter range or single verse).
  final int? endChapter;

  /// Whole-chapter reference ("Genesis 1"): shows every verse.
  final bool wholeChapter;

  /// Further verses named after a comma ("Joh 1:3, 10").
  final List<int> moreVerses;

  final VoidCallback? onClose;

  const VersePreviewModal({
    super.key,
    required this.reference,
    required this.bookName,
    required this.chapter,
    required this.startVerse,
    this.endVerse,
    this.endChapter,
    this.wholeChapter = false,
    this.moreVerses = const [],
    this.onClose,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final typography = ref.watch(typographyProvider);
    final bibleState = ref.watch(bibleProvider);

    String verseText = context.l10n.readLoading;

    if (!bibleState.isLoading) {
      final verses = resolvePassage(
        bibleState.books,
        PassageRef(
          bookName: bookName,
          chapter: chapter,
          startVerse: startVerse,
          endVerse: endVerse,
          endChapter: endChapter,
          wholeChapter: wholeChapter,
          moreVerses: moreVerses,
        ),
      );
      if (verses == null) {
        verseText = context.l10n.readBookOrChapterNotFound;
      } else if (verses.isEmpty) {
        verseText = context.l10n.readVerseNotFound;
      } else {
        verseText = verses.map((v) => '${v.label} ${v.text}').join('\n\n');
      }
    }

    return TexturedGlassContainer(
      borderRadius:
          const BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
      padding: EdgeInsets.zero,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header with title and close button
            Padding(
              padding: const EdgeInsets.only(
                  left: 24.0, right: 12.0, top: 12.0, bottom: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      context.referenceInLocale(reference),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.primaryColor,
                        fontWeight: FontWeight.bold,
                        fontFamily: typography.fontFamily,
                        fontStyle: typography.fontStyle,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.commonClose,
                    icon: Icon(Icons.close_rounded,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                    onPressed: onClose ?? () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Divider
            Divider(
                height: 1,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1)),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  verseText,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontFamily: typography.fontFamily,
                    fontStyle: typography.fontStyle,
                    fontSize: typography.fontSize,
                    height: 1.6,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
              ),
            ),

            // Open in Read: dismiss the sheet, then jump the reader to
            // the verse (dismissing first keeps the user in context).
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    // Dismiss the sheet first, then open the chapter in the
                    // reading UI at this verse — not the main Read tab.
                    final navigator = Navigator.of(context);
                    if (onClose case final close?) {
                      close();
                    } else {
                      navigator.pop();
                    }
                    pushPassageInChapterReader(
                      navigator,
                      bookName: bookName,
                      chapter: chapter,
                      verse: startVerse,
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded),
                  label: Text(context.l10n.readOpenInRead),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
