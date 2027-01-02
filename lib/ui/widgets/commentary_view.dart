import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/reading_tokens.dart';
import '../../state/commentary_provider.dart';
import '../../data/localized_book_names.dart';
import '../../state/bible_provider.dart';
import '../../state/typography_provider.dart';
import '../../state/user_data_provider.dart';
import '../../state/translation_provider.dart';
import '../../state/read_settings_provider.dart';
import '../../state/theme_provider.dart';
import '../../services/share_service.dart';
import '../screens/read_screen.dart' show VerseActionLogic;

import '../../models/commentary_entry.dart';
import '../../models/share_content.dart';
import '../../utils/word_study.dart';
import 'share_sheet.dart';
import 'passage_reader_link.dart';
import 'commentary_prose.dart';
import 'commentary_entry_card.dart';
import '../../l10n/l10n.dart';
import '../../theme/design_tokens.dart';
import 'state_views.dart';
import 'study_tab_bar.dart';
import 'word_study_view.dart';

export 'study_tab_bar.dart' show StudySheetTab;

class CommentaryView extends ConsumerStatefulWidget {
  final String book;
  final int chapter;
  final int? verse;
  final String? verseText;
  final bool isCompact;
  final ScrollController? scrollController;
  final StudySheetTab initialTab;
  final bool chapterOnly;

  const CommentaryView({
    super.key,
    required this.book,
    required this.chapter,
    this.verse,
    this.verseText,
    this.isCompact = false,
    this.scrollController,
    this.initialTab = StudySheetTab.commentary,
    this.chapterOnly = false,
  });

  @override
  ConsumerState<CommentaryView> createState() => _CommentaryViewState();
}

class _CommentaryViewState extends ConsumerState<CommentaryView> {
  bool _showChapter = false;
  bool _userToggledChapter = false;
  bool _showBook = false;
  bool _userToggledBook = false;
  int? _chapterVerseFilter;
  int? _currentVerseNum;
  bool _copied = false;
  Timer? _copiedTimer;
  final Map<int, GlobalKey> _entryKeys = {};
  late StudySheetTab _tab = widget.initialTab;

  @override
  void initState() {
    super.initState();
    _currentVerseNum = widget.verse;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(loadJfbProvider.notifier).open();
    });
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  String? _lookupVerseText(WidgetRef ref, int? verseNum) {
    if (verseNum == null) return null;
    // A caller-supplied text belongs to the verse the view was opened with.
    // Other verses (chapter scrolling, a deep dive without a verse) have to be
    // read from the Bible, or the card quotes one verse under another's
    // reference.
    if (verseNum == widget.verse &&
        widget.verseText != null &&
        widget.verseText!.isNotEmpty) {
      return widget.verseText;
    }

    final bibleState = ref.watch(bibleProvider);
    if (bibleState.books.isEmpty) return null;

    try {
      final book = bibleState.books.firstWhere(
        (b) =>
            b.name.toLowerCase() == widget.book.toLowerCase() ||
            b.abbreviation.toLowerCase() == widget.book.toLowerCase(),
      );
      for (final chapter in book.chapters) {
        if (chapter.number != widget.chapter) continue;
        for (final verse in chapter.verses) {
          if (verse.number == verseNum) return verse.text;
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<ReadingTokens>()!;
    final commentaryAsync = ref.watch(commentaryProvider);
    ref.watch(commentaryBookmarksProvider);
    final commentaryNotifier = ref.read(commentaryProvider.notifier);
    final typography = ref.watch(typographyProvider);

    final bookName = widget.book;
    final appThemeMode = ref.watch(resolvedThemeProvider);
    final is3DTheme = appThemeMode == AppThemeMode.dawn ||
        appThemeMode == AppThemeMode.lilies ||
        appThemeMode == AppThemeMode.roses ||
        appThemeMode == AppThemeMode.olives ||
        appThemeMode == AppThemeMode.dusk ||
        appThemeMode == AppThemeMode.fresh;

    final chapterNum = widget.chapter;

    List<CommentaryEntry> verseEntries = [];
    List<CommentaryEntry> chapterEntries = [];
    List<CommentaryEntry> bookEntries = [];

    if (widget.chapterOnly) {
      chapterEntries =
          commentaryNotifier.commentaryForChapter(bookName, chapterNum);
    } else {
      if (widget.verse != null) {
        verseEntries = commentaryNotifier.commentaryForVerse(
            bookName, chapterNum, widget.verse!);
      } else {
        verseEntries =
            commentaryNotifier.commentaryForChapterVerses(bookName, chapterNum);
      }
      chapterEntries =
          commentaryNotifier.commentaryForChapter(bookName, chapterNum);
      bookEntries = commentaryNotifier.commentaryForBook(bookName);
    }

    // Eagerly resolve the initial verse if missing, without mutating state during build
    final displayVerse = widget.verse ??
        _currentVerseNum ??
        (verseEntries.isNotEmpty ? verseEntries.first.scope.verse : null);

    if (_currentVerseNum == null && displayVerse != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentVerseNum == null) {
          setState(() {
            _currentVerseNum = displayVerse;
          });
        }
      });
    }

    final panelBackgroundColor = widget.isCompact
        ? (theme.bottomSheetTheme.backgroundColor ??
            (is3DTheme ? theme.colorScheme.surface : tokens.readingSurface))
        : theme.scaffoldBackgroundColor;

    final referenceString = localizedReference(
        displayVerse != null
            ? '$bookName $chapterNum:$displayVerse'
            : '$bookName $chapterNum',
        Localizations.localeOf(context).languageCode);
    // The compact sheet shows the chapter in its header; the verse reference
    // lives on the pull-quote card right below it, so the two do not repeat.
    final chapterReferenceString = localizedReference(
        '$bookName $chapterNum', Localizations.localeOf(context).languageCode);

    final isBookmarked = displayVerse != null
        ? ref
            .watch(bookmarksProvider)
            .any((b) => b.endsWith('_$chapterNum:$displayVerse'))
        : ref.watch(bookmarksProvider).any((b) => b.endsWith('_$chapterNum:1'));
    final fallbackVerseText = _lookupVerseText(ref, displayVerse);
    String? finalVerseText = fallbackVerseText;

    final settings = ref.watch(readSettingsProvider);
    ref.watch(readSettingsProvider.select((s) => s.commentaryStyle));
    final activeTransId = ref.watch(activeTranslationProvider);

    if (settings.syncSavedItemsLanguage &&
        activeTransId != 'kjv' &&
        displayVerse != null) {
      final bibleState = ref.watch(bibleProvider);
      int? bookNum;
      try {
        final b = bibleState.books.firstWhere(
          (b) =>
              b.name.toLowerCase() == widget.book.toLowerCase() ||
              b.abbreviation.toLowerCase() == widget.book.toLowerCase(),
        );
        bookNum = bibleState.books.indexOf(b) + 1;
      } catch (_) {}

      if (bookNum != null) {
        final request = (
          translationId: activeTransId,
          bookNumber: bookNum,
          chapter: chapterNum,
          verse: displayVerse
        );
        final verseAsync = ref.watch(verseTranslationProvider(request));
        finalVerseText = verseAsync.value?.text ?? fallbackVerseText;
      }
    }

    final isWordStudy = _tab == StudySheetTab.wordStudy;
    // Parsing every entry is only needed for the tab that shows it; doing it
    // for both tabs made large chapters stall the main thread.
    // A verse sheet stays lean: chapter and book studies are opened from the
    // chapter title, not appended under every verse.
    final hideChapterBook = widget.verse != null;
    final commentaryVerseEntries = isWordStudy
        ? const <CommentaryEntry>[]
        : verseEntries.where((e) => hasCommentaryProse(e.text)).toList();
    final commentaryChapterEntries = (isWordStudy || hideChapterBook)
        ? const <CommentaryEntry>[]
        : chapterEntries.where((e) => hasCommentaryProse(e.text)).toList();
    final commentaryBookEntries =
        (isWordStudy || hideChapterBook || widget.chapterOnly)
            ? const <CommentaryEntry>[]
            : bookEntries.where((e) => hasCommentaryProse(e.text)).toList();
    final hasContent = commentaryVerseEntries.isNotEmpty ||
        commentaryChapterEntries.isNotEmpty ||
        commentaryBookEntries.isNotEmpty;
    final primaryEntry = commentaryVerseEntries.isNotEmpty
        ? commentaryVerseEntries.first
        : commentaryChapterEntries.isNotEmpty
            ? commentaryChapterEntries.first
            : commentaryBookEntries.isNotEmpty
                ? commentaryBookEntries.first
                : null;
    final headerCount = isWordStudy
        ? context.l10n.studyTermsCount(wordStudyTermsFor(
            [...verseEntries, ...chapterEntries, ...bookEntries]).length)
        : context.l10n.studyCommentaryEntries(commentaryVerseEntries.isNotEmpty
            ? commentaryVerseEntries.length
            : commentaryChapterEntries.length);

    return Column(
      children: [
        // 1. OPAQUE HEADER ZONE
        Container(
          color: panelBackgroundColor,
          padding: EdgeInsets.only(
            top: widget.isCompact ? 16 : MediaQuery.paddingOf(context).top + 16,
            left: 16,
            right: 16,
            bottom: 12,
          ),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: Icon(
                          widget.isCompact
                              ? Icons.close_rounded
                              : Icons.arrow_back_ios_new_rounded,
                          color: theme.primaryColor),
                      onPressed: () => Navigator.pop(context),
                      tooltip: widget.isCompact
                          ? context.l10n.commonClose
                          : context.l10n.commonBack,
                    ),
                  ),
                  if (widget.isCompact)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          chapterReferenceString,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: tokens.readingInk,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          headerCount,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tokens.readingInkMuted,
                            fontSize: TypeScale.micro,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(Radii.xxxl),
                        border: Border.all(
                            color: tokens.readingAccent.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        referenceString,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.readingAccent,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            _copied ? Icons.check_rounded : Icons.copy_rounded,
                            size: 20,
                            color: primaryEntry == null
                                ? tokens.readingInkMuted.withValues(alpha: 0.4)
                                : _copied
                                    ? tokens.readingAccent
                                    : tokens.readingInkMuted,
                          ),
                          tooltip: context.l10n.commonCopy,
                          onPressed: primaryEntry == null
                              ? null
                              : () => _copyEntry(primaryEntry),
                        ),
                        IconButton(
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_outline_rounded,
                            size: 20,
                            color: isBookmarked
                                ? tokens.readingAccent
                                : tokens.readingInkMuted,
                          ),
                          tooltip: isBookmarked
                              ? context.l10n.studyRemoveBookmark
                              : context.l10n.studyBookmarkCommentary,
                          onPressed: () {
                            VerseActionLogic.handleBookmark(context, theme, ref,
                                bookName, chapterNum, [displayVerse ?? 1]);
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.ios_share_rounded,
                            size: 20,
                            color: primaryEntry == null
                                ? tokens.readingInkMuted.withValues(alpha: 0.4)
                                : tokens.readingAccent,
                          ),
                          tooltip: context.l10n.commonShare,
                          onPressed: primaryEntry == null
                              ? null
                              : () => _shareEntry(primaryEntry),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.sm),
              StudyTabBar(
                selected: _tab,
                onChanged: (tab) => setState(() => _tab = tab),
              ),
            ],
          ),
        ),

        // Base: Scrollable Content
        Expanded(
          child: _tab == StudySheetTab.wordStudy
              ? SingleChildScrollView(
                  controller: widget.scrollController,
                  padding: const EdgeInsets.fromLTRB(
                      Space.lg, Space.sm, Space.lg, Space.xl),
                  child: WordStudyView(
                    book: bookName,
                    chapter: chapterNum,
                    verse: displayVerse,
                    entries: [
                      ...verseEntries,
                      ...chapterEntries,
                      ...bookEntries,
                    ],
                    tokens: tokens,
                    typography: typography,
                  ),
                )
              : _buildScrollableContent(
                  commentaryVerseEntries,
                  commentaryChapterEntries,
                  commentaryBookEntries,
                  commentaryAsync,
                  hasContent,
                  theme,
                  tokens,
                  is3DTheme,
                  typography,
                  finalVerseText,
                  bookName,
                  chapterNum,
                  displayVerse,
                  referenceString,
                ),
        ),
      ],
    );
  }

  Widget _buildScrollableContent(
    List<CommentaryEntry> verseEntries,
    List<CommentaryEntry> chapterEntries,
    List<CommentaryEntry> bookEntries,
    AsyncValue<void> commentaryAsync,
    bool hasContent,
    ThemeData theme,
    ReadingTokens tokens,
    bool is3DTheme,
    TypographyState typography,
    String? finalVerseText,
    String bookName,
    int chapterNum,
    int? displayVerse,
    String referenceString,
  ) {
    final refined = ref.read(readSettingsProvider).commentaryStyle ==
        CommentaryStyle.refined;
    return NotificationListener<ScrollNotification>(
      onNotification: (scrollNotification) {
        if (widget.verse == null && verseEntries.isNotEmpty) {
          int? topVerse;
          double minDy = double.infinity;

          for (final entry in _entryKeys.entries) {
            final context = entry.value.currentContext;
            if (context != null) {
              final box = context.findRenderObject() as RenderBox?;
              if (box != null) {
                final position = box.localToGlobal(Offset.zero).dy;
                if (position > 0 && position < minDy) {
                  minDy = position;
                  topVerse = verseEntries[entry.key].scope.verse;
                } else if (position <= 0 && position > -box.size.height) {
                  topVerse = verseEntries[entry.key].scope.verse;
                  break;
                }
              }
            }
          }

          if (topVerse != null && topVerse != _currentVerseNum) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _currentVerseNum != topVerse) {
                setState(() {
                  _currentVerseNum = topVerse;
                });
              }
            });
          }
        }
        return false;
      },
      child: CustomScrollView(
        controller: widget.scrollController,
        slivers: [
          // Verse Card (Scrolls with content)
          if (finalVerseText != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: CommentaryVerseCard(
                  reference: referenceString,
                  verseText: finalVerseText,
                  refined: refined,
                  ink: tokens.readingInk,
                  accent: tokens.readingAccent,
                  surface: tokens.readingSurface,
                  border: tokens.readingInkMuted.withValues(alpha: 0.15),
                  shadow: context.palette.shadow,
                  typography: typography,
                  onTap: () {
                    // Leave the commentary hub first, then open the chapter in
                    // the reading UI with this verse emphasised. The navigator
                    // is captured before popping: this widget's context is
                    // gone once the routes above it are dismissed.
                    final navigator = Navigator.of(context);
                    navigator.popUntil((route) => route.isFirst);
                    pushPassageInChapterReader(
                      navigator,
                      bookName: bookName,
                      chapter: chapterNum,
                      verse: displayVerse,
                    );
                  },
                ),
              ),
            ),
          if (commentaryAsync.isLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: LoadingView(),
              ),
            )
          else if (commentaryAsync.hasError)
            SliverToBoxAdapter(
                child: ErrorState(
              error: commentaryAsync.error,
              onRetry: () {
                ref.invalidate(bundledCommentaryProvider);
                ref.invalidate(jfbCommentaryProvider);
                ref.invalidate(commentaryProvider);
              },
            ))
          else if (!hasContent)
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: _buildEmptyState(theme, tokens, is3DTheme),
              ),
            )
          else ...[
            if (verseEntries.isNotEmpty)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final key = _entryKeys.putIfAbsent(index, GlobalKey.new);
                    return KeyedSubtree(
                      key: key,
                      child: _buildEntryCard(
                          theme, tokens, verseEntries[index], typography),
                    );
                  },
                  childCount: verseEntries.length,
                ),
              ),
            if (chapterEntries.isNotEmpty)
              SliverToBoxAdapter(
                child: _buildCollapsibleSection(
                  theme: theme,
                  tokens: tokens,
                  title: context.l10n.studyOnThisChapter,
                  isExpanded: _userToggledChapter
                      ? _showChapter
                      : (verseEntries.isEmpty || _showChapter),
                  entries: chapterEntries,
                  typography: typography,
                  showVerseIndex: true,
                  selectedVerse: _chapterVerseFilter,
                  onSelectVerse: (verse) =>
                      setState(() => _chapterVerseFilter = verse),
                  onToggle: () => setState(() {
                    final currentlyExpanded = _userToggledChapter
                        ? _showChapter
                        : (verseEntries.isEmpty || _showChapter);
                    _userToggledChapter = true;
                    _showChapter = !currentlyExpanded;
                  }),
                ),
              ),
            if (bookEntries.isNotEmpty)
              SliverToBoxAdapter(
                child: _buildCollapsibleSection(
                  theme: theme,
                  tokens: tokens,
                  title: context.l10n.studyOnThisBook,
                  isExpanded: _userToggledBook
                      ? _showBook
                      : (verseEntries.isEmpty && chapterEntries.isEmpty ||
                          _showBook),
                  entries: bookEntries,
                  typography: typography,
                  onToggle: () => setState(() {
                    final currentlyExpanded = _userToggledBook
                        ? _showBook
                        : (verseEntries.isEmpty && chapterEntries.isEmpty ||
                            _showBook);
                    _userToggledBook = true;
                    _showBook = !currentlyExpanded;
                  }),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(
      ThemeData theme, ReadingTokens tokens, bool is3DTheme) {
    return Container(
      decoration: BoxDecoration(
        color: is3DTheme ? theme.colorScheme.surface : tokens.readingSurface,
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(
            color: is3DTheme
                ? theme.colorScheme.onSurface.withValues(alpha: 0.15)
                : tokens.readingBorder),
      ),
      padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.menu_book_rounded,
              size: 56, color: tokens.readingAccent.withValues(alpha: 0.4)),
          const SizedBox(height: 20),
          Text(
            context.l10n.studyNoCommentaryTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: tokens.readingInk,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.l10n.studyNoCommentaryBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.readingInkMuted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsibleSection({
    required ThemeData theme,
    required ReadingTokens tokens,
    required String title,
    required bool isExpanded,
    required List<CommentaryEntry> entries,
    required TypographyState typography,
    required VoidCallback onToggle,
    bool showVerseIndex = false,
    int? selectedVerse,
    ValueChanged<int?>? onSelectVerse,
  }) {
    final verseNumbers = <int>{
      for (final entry in entries)
        if (entry.scope.verse != null) entry.scope.verse!,
    }.toList()
      ..sort();
    final visible = selectedVerse == null
        ? entries
        : entries.where((e) => e.scope.verse == selectedVerse).toList();

    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: isExpanded,
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(Radii.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: kMinTouchTarget),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: tokens.readingInk,
                        ),
                      ),
                    ),
                    Text(
                      context.l10n.studyCommentaryEntries(entries.length),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.readingInkMuted,
                        fontSize: TypeScale.micro,
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        color: tokens.readingAccent),
                  ],
                ),
              ),
            ),
          ),
          if (isExpanded) ...[
            if (showVerseIndex && verseNumbers.length > 1)
              _VerseIndex(
                verses: verseNumbers,
                selected: selectedVerse,
                accent: tokens.readingAccent,
                onSelect: onSelectVerse,
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xl),
              child: Column(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (showVerseIndex &&
                        visible[i].scope.verse != null &&
                        (i == 0 ||
                            visible[i - 1].scope.verse !=
                                visible[i].scope.verse))
                      Padding(
                        padding: const EdgeInsets.only(top: Space.lg),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.l10n
                                .studyVerseLabel('${visible[i].scope.verse}'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: tokens.readingAccent,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              fontSize: TypeScale.caption,
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: Space.md),
                      child: _buildEntryContent(
                          theme, tokens, visible[i], typography),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEntryCard(ThemeData theme, ReadingTokens tokens,
      CommentaryEntry entry, TypographyState typography) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
      child: CommentaryEntryCard(
        entry: entry,
        typography: typography,
        tokens: tokens,
        scopeLabel: _scopeLabel(entry),
      ),
    );
  }

  /// The verse a study covers, so consecutive entries in chapter mode are
  /// distinguishable instead of looking like repeated text.
  String? _scopeLabel(CommentaryEntry entry) {
    final verse = entry.scope.verse;
    if (entry.scope.type != 'verse' || verse == null) {
      return context.referenceInLocale(commentaryEntryReference(entry,
          book: widget.book, chapter: widget.chapter));
    }
    return context.l10n.studyVerseLabel('$verse');
  }

  void _shareEntry(CommentaryEntry entry) => shareCommentaryEntry(
        context,
        entry,
        book: widget.book,
        chapter: widget.chapter,
      );

  Future<void> _copyEntry(CommentaryEntry entry) async {
    final content = ShareContent.commentary(
      text: entry.text,
      reference: commentaryEntryReference(entry,
          book: widget.book, chapter: widget.chapter),
      source: entry.source,
      author: entry.author,
      eyebrow: context.l10n.studyCommentaryEyebrow.toUpperCase(),
    );
    await ShareService.copyText(context, content.plain);
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Widget _buildEntryContent(ThemeData theme, ReadingTokens tokens,
      CommentaryEntry entry, TypographyState typography) {
    return SelectionArea(
      child: CommentaryEntryCard(
        entry: entry,
        typography: typography,
        tokens: tokens,
        scopeLabel: _scopeLabel(entry),
        standalone: false,
      ),
    );
  }
}

/// Verse chips for a chapter's commentary, so a long chapter can be read one
/// verse at a time instead of scrolled as an undifferentiated column.
class _VerseIndex extends StatelessWidget {
  final List<int> verses;
  final int? selected;
  final Color accent;
  final ValueChanged<int?>? onSelect;

  const _VerseIndex({
    required this.verses,
    required this.selected,
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm, bottom: Space.xs),
      child: Wrap(
        spacing: Space.sm,
        runSpacing: Space.sm,
        children: [
          _chip(context, context.l10n.studyAllVerses, selected == null,
              () => onSelect?.call(null)),
          for (final verse in verses)
            _chip(context, '$verse', selected == verse,
                () => onSelect?.call(selected == verse ? null : verse)),
        ],
      ),
    );
  }

  Widget _chip(
      BuildContext context, String label, bool isSelected, VoidCallback onTap) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? accent : accent.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: isSelected ? accent : accent.withValues(alpha: 0.18),
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: isSelected ? AppPalette.onColor(accent) : accent,
            ),
          ),
        ),
      ),
    );
  }
}

/// Reference shown on the share sheet for an entry's scope: verse, chapter,
/// whole book or a free-standing study note.
String commentaryEntryReference(CommentaryEntry entry,
    {required String book, required int chapter}) {
  final scope = entry.scope;
  final verse = scope.verse;
  if (scope.type == 'verse' && verse != null) return '$book $chapter:$verse';
  if (scope.type == 'chapter') return '$book $chapter';
  if (scope.type == 'book') return book;
  return entry.source.isNotEmpty ? entry.source : book;
}

/// Opens the share sheet (text, image card or PDF) for one commentary entry.
void shareCommentaryEntry(
  BuildContext context,
  CommentaryEntry entry, {
  required String book,
  required int chapter,
}) {
  showShareSheet(
    context: context,
    content: ShareContent.commentary(
      text: entry.text,
      reference: commentaryEntryReference(entry, book: book, chapter: chapter),
      source: entry.source,
      author: entry.author,
      eyebrow: context.l10n.studyCommentaryEyebrow.toUpperCase(),
    ),
  );
}

/// Utility function to display the commentary in a compact, draggable modal bottom sheet.
void showCommentaryBottomSheet(
  BuildContext context, {
  required String book,
  required int chapter,
  int? verse,
  String? verseText,
  StudySheetTab initialTab = StudySheetTab.commentary,
  bool chapterOnly = false,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.palette.scrim,
    builder: (context) {
      return Consumer(
        builder: (context, ref, _) {
          final tokens = Theme.of(context).extension<ReadingTokens>()!;
          final theme = Theme.of(context);
          final appThemeMode = ref.watch(resolvedThemeProvider);
          final is3DTheme = appThemeMode == AppThemeMode.dawn ||
              appThemeMode == AppThemeMode.lilies ||
              appThemeMode == AppThemeMode.roses ||
              appThemeMode == AppThemeMode.olives ||
              appThemeMode == AppThemeMode.dusk ||
              appThemeMode == AppThemeMode.fresh;

          return DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.35,
            maxChildSize: 0.92,
            expand: false,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: theme.bottomSheetTheme.backgroundColor ??
                      (is3DTheme
                          ? theme.colorScheme.surface
                          : tokens.readingSurface),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(Radii.xxxl)),
                ),
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: Column(
                    children: [
                      // Drag handle bar
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 12, bottom: 4),
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: tokens.readingBorder,
                            borderRadius: BorderRadius.circular(Radii.xs),
                          ),
                        ),
                      ),
                      Expanded(
                        child: CommentaryView(
                          book: book,
                          chapter: chapter,
                          verse: verse,
                          verseText: verseText,
                          isCompact: true,
                          scrollController: scrollController,
                          initialTab: initialTab,
                          chapterOnly: chapterOnly,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    },
  );
}
