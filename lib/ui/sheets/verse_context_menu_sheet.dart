import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';
import '../../l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/textured_glass_container.dart';
import '../../state/notes_provider.dart';
import '../../state/user_data_provider.dart';
import '../screens/read_screen.dart' show VerseActionLogic;
import '../../state/bible_provider.dart';
import 'package:flutter/cupertino.dart';
import '../screens/commentary_hub_screen.dart';
import '../../state/commentary_provider.dart';
import '../widgets/cross_references_sheet.dart';
import '../widgets/study_tab_bar.dart';
import '../../services/audio_bible_service.dart';
import '../../state/audio_bible_provider.dart';

class VerseContextMenuSheet extends ConsumerStatefulWidget {
  final int verseNumber;
  final String bookName;
  final int chapterNum;
  final int bookNumber;
  final String? translationId;
  final VoidCallback onCustomSelection;

  const VerseContextMenuSheet({
    super.key,
    required this.verseNumber,
    required this.bookName,
    required this.chapterNum,
    required this.bookNumber,
    required this.onCustomSelection,
    this.translationId,
  });

  @override
  ConsumerState<VerseContextMenuSheet> createState() =>
      _VerseContextMenuSheetState();
}

class _VerseContextMenuSheetState extends ConsumerState<VerseContextMenuSheet> {
  bool _preventDrag = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) {
        setState(() => _preventDrag = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bookAbbrev = _getBookAbbrev(ref, widget.bookName);
    final verseKey =
        generateVerseKey(bookAbbrev, widget.chapterNum, widget.verseNumber);

    final hasNote =
        ref.watch(notesProvider).any((n) => n.reference == verseKey);

    final targetVerses = [widget.verseNumber];
    final hasCommentary = ref.watch(
        commentaryForChapterProvider((widget.bookName, widget.chapterNum)));

    return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: _preventDrag ? (_) {} : null,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: TexturedGlassContainer(
              borderRadius: BorderRadius.circular(Radii.xxl),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Listen from this verse: the narration opens here and the
                    // player sheet can be reopened from the mini player.
                    if (AudioBibleService.urlFor(
                                widget.bookName, widget.chapterNum) !=
                            null ||
                        hasCommentary)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            if (AudioBibleService.urlFor(
                                    widget.bookName, widget.chapterNum) !=
                                null)
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  ref
                                      .read(audioBibleProvider.notifier)
                                      .playFromVerse(
                                        widget.bookName,
                                        widget.chapterNum,
                                        widget.verseNumber,
                                      );
                                },
                                icon: const Icon(Icons.play_arrow_rounded,
                                    size: 18),
                                label: Text(context.l10n.audioPlayFromVerse),
                              ),
                            if (hasCommentary)
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  Navigator.of(context)
                                      .push(CupertinoPageRoute<void>(
                                    builder: (_) => CommentaryHubScreen(
                                      book: widget.bookName,
                                      chapter: widget.chapterNum,
                                      verse: widget.verseNumber,
                                      initialTab: StudySheetTab.wordStudy,
                                    ),
                                  ));
                                },
                                icon: const Icon(Icons.translate_rounded,
                                    size: 18),
                                label: Text(context.l10n.studyWordStudy),
                              ),
                          ],
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        if (hasCommentary)
                          Expanded(
                            child: _MenuButton(
                              icon: const Icon(Icons.comment_bank_outlined,
                                  size: 24),
                              label: context.l10n.readActionCommentary,
                              onTap: () {
                                Navigator.of(context).pop();
                                Navigator.of(context)
                                    .push(CupertinoPageRoute<void>(
                                  builder: (_) => CommentaryHubScreen(
                                    book: widget.bookName,
                                    chapter: widget.chapterNum,
                                    verse: widget.verseNumber,
                                  ),
                                ));
                              },
                            ),
                          ),
                        Expanded(
                          child: _MenuButton(
                            icon: Icon(Icons.edit_document, size: 24),
                            label: hasNote
                                ? context.l10n.readActionEditNote
                                : context.l10n.readActionNote,
                            color: hasNote ? Colors.blue.shade600 : null,
                            onTap: () {
                              Navigator.of(context).pop();
                              VerseActionLogic.handleNote(
                                context,
                                ref,
                                theme,
                                widget.bookName,
                                widget.chapterNum,
                                targetVerses,
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: _MenuButton(
                            icon: Icon(Icons.ios_share_rounded, size: 24),
                            label: context.l10n.commonShare,
                            onTap: () {
                              VerseActionLogic.handleShareOptions(
                                context,
                                ref,
                                widget.bookName,
                                widget.chapterNum,
                                targetVerses,
                                translationId: widget.translationId,
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: _MenuButton(
                            icon: const Icon(Icons.link_rounded, size: 24),
                            label: context.l10n.readActionRelated,
                            onTap: () {
                              Navigator.of(context).pop();
                              showCrossReferencesSheet(
                                context,
                                bookNumber: widget.bookNumber,
                                chapter: widget.chapterNum,
                                verse: widget.verseNumber,
                                bookName: widget.bookName,
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: _MenuButton(
                            icon: Icon(Icons.crop_free_rounded, size: 24),
                            label: context.l10n.readActionSelectText,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onCustomSelection();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
  }

  String _getBookAbbrev(WidgetRef ref, String fullBookName) {
    final bibleState = ref.read(bibleProvider);
    if (!bibleState.isLoading && bibleState.books.isNotEmpty) {
      for (final book in bibleState.books) {
        if (book.name == fullBookName) return book.abbreviation;
      }
    }
    // Fallback if not found
    return fullBookName.substring(0, 3).toUpperCase();
  }
}

class _MenuButton extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _MenuButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color != null
                    ? color!.withValues(alpha: 0.15)
                    : theme.colorScheme.onSurface.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: IconTheme(
                data: IconThemeData(
                  color: color ?? theme.colorScheme.onSurface,
                  size: 24,
                ),
                child: icon,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
