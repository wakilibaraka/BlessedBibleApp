// ─────────────────────────────────────────────────────────────────────────────
// PlanReaderScreen — in-plan passage reader
//
// Architecture (anti-crash):
//   • ConsumerStatefulWidget pushed as its own route — NO ReadScreen reuse.
//   • Passage flow: setState(_passageIndex) over List<_PassageData> in memory.
//     NO PageView, NO PageController, NO route-push per passage.
//   • Verse list: plain ListView.builder — NO ScrollablePositionedList.
//   • NO synchronous scrollTo during layout. ListView.builder with ValueKey
//     resets scroll naturally on passage change — no controller needed.
//   • highlights/bookmarks resolved before the itemBuilder lambda; they are
//     not watched inside the builder (no Consumer inside list builder).
//   • Verse keys: generateVerseKey(book.abbreviation, chapterNum, verseNum)
//     — identical to main reader → highlights/bookmarks are shared.
//   • VerseActionLogic static methods reused directly.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/bible_model.dart';
import '../../data/localized_book_names.dart';
import '../../services/audio_bible_service.dart';
import '../../state/audio_bible_provider.dart';
import '../../state/bible_provider.dart';
import '../../state/commentary_provider.dart';
import '../../state/reading_plan_provider.dart';
import '../../state/translation_provider.dart';
import '../widgets/audio_bible_sheet.dart';
import '../widgets/audio_listen_icon.dart';
import '../widgets/textured_glass_container.dart';
import '../../state/typography_provider.dart';
import '../../state/user_data_provider.dart';
import '../../state/theme_provider.dart';
import '../../state/surface_style_provider.dart';
import '../widgets/commentary_view.dart';
import '../widgets/plan_flow.dart'
    show planDayLabel, planFilledStyle, planTitleFor, planTonalStyle;
import '../widgets/state_views.dart';
import '../../theme/app_colors.dart';
import 'read_screen.dart' show VerseActionLogic;
import '../sheets/verse_context_menu_sheet.dart';
import '../../state/pericopes_provider.dart';

import '../../models/pericope_entry.dart';
import '../../l10n/l10n.dart';
import '../../theme/design_tokens.dart';

enum StudyMode { plan, deepDive, passage }

class StudySessionPayload {
  final StudyMode mode;
  // Plan fields
  final String? planId;
  final int? dayNum;
  final int? initialPassageIndex;

  // Deep dive fields
  final String? deepDiveBook;
  final int? deepDiveChapter;
  final int? deepDiveVerse;
  final String? deepDiveVerseText;

  /// Verse to emphasise and scroll to on open (deep links from the commentary
  /// card and the Verse of the Day). Null opens the chapter at its top.
  final int? initialVerse;

  const StudySessionPayload.plan({
    required this.planId,
    required this.dayNum,
    this.initialPassageIndex = 0,
  })  : mode = StudyMode.plan,
        deepDiveBook = null,
        deepDiveChapter = null,
        deepDiveVerse = null,
        deepDiveVerseText = null,
        initialVerse = null;

  const StudySessionPayload.deepDive({
    required this.deepDiveBook,
    required this.deepDiveChapter,
    required this.deepDiveVerse,
    required this.deepDiveVerseText,
  })  : mode = StudyMode.deepDive,
        planId = null,
        dayNum = null,
        initialPassageIndex = null,
        initialVerse = null;

  /// A single chapter opened from elsewhere ("read in context"): the same
  /// reading UI a plan day uses, with [verse] emphasised and scrolled to.
  const StudySessionPayload.passage({
    required String bookName,
    required int chapter,
    int? verse,
  })  : mode = StudyMode.passage,
        planId = null,
        dayNum = null,
        initialPassageIndex = null,
        deepDiveBook = bookName,
        deepDiveChapter = chapter,
        deepDiveVerse = verse,
        deepDiveVerseText = null,
        initialVerse = verse;
}

// ─────────────────────────────────────────────────────────────────────────────
// Data model for one resolved passage
// ─────────────────────────────────────────────────────────────────────────────

class _PassageData {
  final String label;
  final BibleBook book;
  final BibleChapter chapter;
  final int chapterNum;
  final int? startVerse;
  final int? endVerse;

  const _PassageData({
    required this.label,
    required this.book,
    required this.chapter,
    required this.chapterNum,
    this.startVerse,
    this.endVerse,
  });

  List<BibleVerse> get assignedVerses {
    if (startVerse == null) return chapter.verses;
    final s = (startVerse! - 1).clamp(0, chapter.verses.length - 1);
    final e =
        (endVerse ?? chapter.verses.length).clamp(s, chapter.verses.length);
    return chapter.verses.sublist(s, e);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Ref-string parsing
// ─────────────────────────────────────────────────────────────────────────────

class _ParsedRef {
  final String bookName;
  final int chapter;
  final int? startVerse;
  final int? endVerse;
  const _ParsedRef(
      {required this.bookName,
      required this.chapter,
      this.startVerse,
      this.endVerse});
}

const Map<String, String> _readerBookAliases = {
  'jud': 'Jude',
  'joh': 'John',
  '2 joh': '2 John',
  '3 joh': '3 John',
  'psalm': 'Psalms',
  '1 thes': '1 Thessalonians',
  '2 thes': '2 Thessalonians',
  'song of songs': 'Song of Solomon',
};

List<_ParsedRef> _parseRef(String ref) {
  // Matches: Book C, Book C:V, Book C:V-V, Book C:V-C:V, Book C-C (with -, –, —)
  final re = RegExp(
      r'^([\d\sA-Za-z]+)\s+(\d+)(?::(\d+))?(?:\s*[-–—]\s*(\d+)?(?::(\d+))?)?$');
  final m = re.firstMatch(ref.trim());
  if (m == null) return [];

  final rawBook = m.group(1)!.trim();
  final bookName = _readerBookAliases[rawBook.toLowerCase()] ?? rawBook;
  final startC = int.parse(m.group(2)!);
  final startV = m.group(3) != null ? int.parse(m.group(3)!) : null;
  final endC1 = m.group(4) != null ? int.parse(m.group(4)!) : null;
  final endC2 = m.group(5) != null ? int.parse(m.group(5)!) : null;

  int endC = startC;
  int? endV;

  if (endC1 != null && endC2 != null) {
    endC = endC1;
    endV = endC2;
  } else if (endC1 != null &&
      endC2 == null &&
      startV != null &&
      ref.contains(':')) {
    endC = startC;
    endV = endC1;
  } else if (endC1 != null && endC2 == null) {
    endC = endC1;
    endV = null;
  } else {
    endC = startC;
    endV = startV;
    if (!ref.contains(':') && endC1 == null) {
      endV = null;
    }
  }

  final results = <_ParsedRef>[];
  for (int c = startC; c <= endC; c++) {
    final int? sV = (c == startC) ? startV : null;
    final int? eV = (c == endC) ? endV : null;
    results.add(_ParsedRef(
      bookName: bookName,
      chapter: c,
      startVerse: sV,
      endVerse: eV,
    ));
  }
  return results;
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Screen Widget
// ─────────────────────────────────────────────────────────────────────────────

class StudyReaderScreen extends ConsumerStatefulWidget {
  final StudySessionPayload payload;

  const StudyReaderScreen({
    super.key,
    required this.payload,
  });

  @override
  ConsumerState<StudyReaderScreen> createState() => _StudyReaderScreenState();
}

class _StudyReaderScreenState extends ConsumerState<StudyReaderScreen> {
  late int _passageIndex;
  bool _showFullChapter = false;
  final Set<int> _selectedVerses = {};
  List<_PassageData> _passages = [];
  bool _loaded = false;

  /// The verse a deep link asked for. Emphasised until the reader interacts.
  int? _focusVerse;
  final Map<int, GlobalKey> _verseKeys = {};
  final FocusNode _readerFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _passageIndex = widget.payload.initialPassageIndex ?? 0;
    _focusVerse = widget.payload.initialVerse;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolvePassages();
    });
  }

  @override
  void dispose() {
    _readerFocusNode.dispose();
    super.dispose();
  }

  BibleBook? _findBook(List<FlatChapter> flatChapters, String name) {
    final target = name.toLowerCase();
    for (final fc in flatChapters) {
      if (fc.book.name.toLowerCase() == target) return fc.book;
    }
    for (final fc in flatChapters) {
      if (fc.book.name.toLowerCase().startsWith(target)) return fc.book;
    }
    return null;
  }

  String _formatPassageLabel(
      String bookName, int chapter, int? startVerse, int? endVerse) {
    if (startVerse != null && endVerse != null) {
      return '$bookName $chapter:$startVerse–$endVerse';
    }
    if (startVerse != null) {
      return '$bookName $chapter:$startVerse';
    }
    return '$bookName $chapter';
  }

  void _resolvePassages() {
    final flatChapters = ref.read(flatChaptersProvider);
    if (flatChapters.isEmpty) return;

    final resolved = <_PassageData>[];

    // Deep dives and "read in context" links both name a book and chapter;
    // only plan days resolve their passages from a reading plan.
    if (widget.payload.mode != StudyMode.plan) {
      final bName = widget.payload.deepDiveBook!;
      final cNum = widget.payload.deepDiveChapter!;
      final book = _findBook(flatChapters, bName);
      if (book == null) return;

      final chapIdx = cNum - 1;
      if (chapIdx < 0 || chapIdx >= book.chapters.length) return;
      final chapter = book.chapters[chapIdx];

      resolved.add(_PassageData(
        label: '$bName $cNum',
        book: book,
        chapter: chapter,
        chapterNum: cNum,
      ));
    } else {
      final planState = ref.read(readingPlanProvider(widget.payload.planId!));
      if (planState.planData.isEmpty ||
          widget.payload.dayNum! > planState.planData.length) {
        return;
      }
      final dayData = planState.planData[widget.payload.dayNum! - 1];

      for (final passage in dayData.passages) {
        if (passage.parsedRefs.isNotEmpty) {
          for (final r in passage.parsedRefs) {
            final book = _findBook(flatChapters, r.book);
            if (book == null) continue;
            for (var ch = r.startChapter; ch <= r.endChapter; ch++) {
              final chapIdx = ch - 1;
              if (chapIdx < 0 || chapIdx >= book.chapters.length) continue;
              final chapter = book.chapters[chapIdx];
              final sV = ch == r.startChapter ? r.startVerse : null;
              final eV = ch == r.endChapter ? r.endVerse : null;
              final isWholeChapter = (sV == null || sV <= 1) &&
                  (eV == null || eV >= chapter.verses.length);
              final startVerse = isWholeChapter ? null : (sV ?? 1);
              final endVerse =
                  isWholeChapter ? null : (eV ?? chapter.verses.length);
              resolved.add(_PassageData(
                label: _formatPassageLabel(book.name, ch, startVerse, endVerse),
                book: book,
                chapter: chapter,
                chapterNum: ch,
                startVerse: startVerse,
                endVerse: endVerse,
              ));
            }
          }
          continue;
        }
        for (final refStr in passage.refs) {
          final parsedList = _parseRef(refStr);
          for (final parsed in parsedList) {
            final book = _findBook(flatChapters, parsed.bookName);
            if (book == null) continue;

            final chapIdx = parsed.chapter - 1;
            if (chapIdx < 0 || chapIdx >= book.chapters.length) continue;
            final chapter = book.chapters[chapIdx];

            resolved.add(_PassageData(
              label: _formatPassageLabel(
                book.name,
                parsed.chapter,
                parsed.startVerse,
                parsed.endVerse,
              ),
              book: book,
              chapter: chapter,
              chapterNum: parsed.chapter,
              startVerse: parsed.startVerse,
              endVerse: parsed.endVerse,
            ));
          }
        }
      }
    } // End of else block for Plan mode

    if (mounted) {
      setState(() {
        _passages = resolved;
        _passageIndex = (widget.payload.initialPassageIndex ?? 0)
            .clamp(0, (resolved.length - 1).clamp(0, resolved.length));
        _loaded = true;
      });
      if (_focusVerse != null) _scrollToFocusVerse();
    }
  }

  _PassageData? get _current =>
      (_loaded && _passages.isNotEmpty && _passageIndex < _passages.length)
          ? _passages[_passageIndex]
          : null;

  bool get _isLastPassage => _passageIndex >= _passages.length - 1;

  void _goToPassage(int idx) {
    if (idx < 0 || idx >= _passages.length) return;
    HapticFeedback.lightImpact();
    setState(() {
      _passageIndex = idx;
      _selectedVerses.clear();
      _focusVerse = null;
    });
  }

  /// Scrolls the deep-linked verse into view once its row exists. The list is
  /// a plain ListView (see the notes at the top of this file), so this uses the
  /// row's own context rather than an item-scroll controller — no retrying
  /// against a controller that may not be attached.
  void _scrollToFocusVerse([int attempt = 0]) {
    final verse = _focusVerse;
    if (verse == null || !mounted) return;
    final rowContext = _verseKeys[verse]?.currentContext;
    if (rowContext != null) {
      Scrollable.ensureVisible(
        rowContext,
        alignment: 0.12,
        duration: Motion.of(context, const Duration(milliseconds: 400)),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    if (attempt >= 12) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollToFocusVerse(attempt + 1);
    });
  }

  /// Plan mode: records the day here (callers no longer have to), with
  /// the 30-day milestone toast, then returns to the plan.
  void _markReadAndPop() {
    HapticFeedback.mediumImpact();
    if (widget.payload.mode == StudyMode.plan) {
      final id = widget.payload.planId!;
      final day = widget.payload.dayNum!;
      final before = ref.read(readingPlanProvider(id));
      if (!before.isDayComplete(day)) {
        ref.read(readingPlanProvider(id).notifier).markReadingComplete(day);
        final completed =
            ref.read(readingPlanProvider(id)).completedReadings.length;
        if (completed % 30 == 0) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text('🎉 ${context.l10n.plansMilestone(completed)}'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
    Navigator.of(context).pop(true);
  }

  void _unmarkRead() {
    if (widget.payload.mode != StudyMode.plan) return;
    HapticFeedback.lightImpact();
    ref
        .read(readingPlanProvider(widget.payload.planId!).notifier)
        .markReadingIncomplete(widget.payload.dayNum!);
  }

  void _toggleVerseSelection(int verseNum) {
    setState(() {
      _focusVerse = null;
      if (_selectedVerses.contains(verseNum)) {
        _selectedVerses.remove(verseNum);
      } else {
        _selectedVerses.add(verseNum);
      }
    });
  }

  void _clearSelection() => setState(_selectedVerses.clear);

  void _showCommentary(
      int verseNum, String verseText, String bookName, int chapterNum) {
    showCommentaryBottomSheet(
      context,
      book: bookName,
      chapter: chapterNum,
      verse: verseNum,
      verseText: verseText,
    );
  }

  List<AudioChapterRef> _buildAudioQueue() {
    final out = <AudioChapterRef>[];
    for (final p in _passages) {
      final bookName = AudioBibleService.appBookName(p.book.name);
      if (out.isNotEmpty &&
          out.last.bookName == bookName &&
          out.last.chapter == p.chapterNum) {
        continue;
      }
      out.add(AudioChapterRef(bookName, p.chapterNum));
    }
    return out;
  }

  void _openAudioQueue() {
    final passage = _current;
    if (passage == null) return;
    final queue = _buildAudioQueue();
    if (queue.isEmpty) return;
    final currentBook = AudioBibleService.appBookName(passage.book.name);
    var startIdx = queue.indexWhere(
      (q) => q.bookName == currentBook && q.chapter == passage.chapterNum,
    );
    if (startIdx < 0) startIdx = 0;
    unawaited(ref
        .read(audioBibleProvider.notifier)
        .openQueue(queue, startIndex: startIdx));
    unawaited(showAudioBibleSheet(
      context,
      book: passage.book.name,
      chapter: passage.chapterNum,
    ));
  }

  bool _hasEditableFocus() {
    final focusCtx = FocusManager.instance.primaryFocus?.context;
    if (focusCtx == null) return false;
    if (focusCtx.widget is EditableText) return true;
    return focusCtx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _handleKeyEvent(
    FocusNode node,
    KeyEvent event, {
    required bool isPlan,
    required bool canMark,
    required bool isDone,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (ModalRoute.of(context)?.isCurrent != true) {
      return KeyEventResult.ignored;
    }
    if (_hasEditableFocus()) return KeyEventResult.ignored;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.bracketRight) {
      if (!_isLastPassage) {
        _goToPassage(_passageIndex + 1);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.bracketLeft) {
      if (_passageIndex > 0) {
        _goToPassage(_passageIndex - 1);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (_selectedVerses.isNotEmpty) {
        _clearSelection();
      } else {
        Navigator.of(context).maybePop();
      }
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) &&
        (HardwareKeyboard.instance.isMetaPressed ||
            HardwareKeyboard.instance.isControlPressed)) {
      if (isPlan && canMark && _isLastPassage && !isDone) {
        _markReadAndPop();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Theme accent (was a fixed gold): the reader now matches the plan
    // screens in every theme.
    final accent = theme.primaryColor;
    final typography = ref.watch(typographyProvider);
    final appThemeMode = ref.watch(resolvedThemeProvider);
    final surfaceStyle = ref.watch(surfaceStyleProvider);
    ref.watch(pericopesProvider);
    final pericopesNotifier = ref.read(pericopesProvider.notifier);

    final isPlan = widget.payload.mode == StudyMode.plan;
    final planState =
        isPlan ? ref.watch(readingPlanProvider(widget.payload.planId!)) : null;
    final isDone = planState?.isDayComplete(widget.payload.dayNum!) ?? false;
    // A plan previewed before it starts has nothing to mark yet.
    final canMark = planState?.isActive ?? false;

    // Keep _passageIndex synced when queued audio advances chapters; ref.listen
    // is automatically disposed by Riverpod when this screen unmounts.
    ref.listen<AudioBibleState>(audioBibleProvider, (prev, next) {
      if (!mounted || !next.hasQueue || !next.followAudio) return;
      if (prev?.book == next.book && prev?.chapter == next.chapter) return;
      final nextBook = next.book;
      final nextChap = next.chapter;
      if (nextBook == null || nextChap == null) return;
      final targetBook = AudioBibleService.appBookName(nextBook);
      final idx = _passages.indexWhere((p) =>
          AudioBibleService.appBookName(p.book.name) == targetBook &&
          p.chapterNum == nextChap);
      if (idx >= 0 && idx != _passageIndex) {
        setState(() {
          _passageIndex = idx;
          _selectedVerses.clear();
          _focusVerse = null;
        });
      }
    });

    final activeTransId = ref.watch(activeTranslationProvider);
    final audioPlaying = ref.watch(audioBibleProvider.select((s) => s.playing));

    final resolvedMode = appThemeMode.resolve(context);
    final Color redLetterColor = resolvedMode.redLetterColor;

    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: const LoadingView(),
      );
    }

    if (_passages.isEmpty) {
      return Scaffold(
        appBar: AppBar(
            title: Text(context.l10n.studyPassageNotFound),
            backgroundColor: Colors.transparent),
        body: ErrorState(message: context.l10n.studyPassageLoadError),
      );
    }

    final passage = _current!;
    final verses =
        _showFullChapter ? passage.chapter.verses : passage.assignedVerses;
    final chapterPericopes = pericopesNotifier.getPericopesForChapter(
        passage.book.name, passage.chapterNum,
        translationId: activeTransId);
    // Resolve highlights/bookmarks once before the builder — never inside it
    final highlights = ref.watch(highlightsProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    // A verse with a study keeps a quiet marker on its number, including while
    // verses are being selected; the inline icon alone is easy to miss.
    final commentary = ref.watch(commentaryProvider);
    final versesWithStudy = {
      ...?ref.watch(jfbMarkersProvider).value,
      if (commentary.value != null)
        ...ref.read(commentaryProvider.notifier).versesWithCommentarySet,
    };

    // ── Nav footer widget (built once, appended to scroll content) ───────────
    // Mid-day: back + "Next passage" with what comes next. Last passage
    // of a plan day: a finish card that marks the day and returns.
    final palette = context.palette;
    Widget finishCard() {
      final day = widget.payload.dayNum!;
      final next = planState != null && day < planState.planData.length
          ? '${context.l10n.plansDayN(day + 1)} · ${planDayLabel(planState, day + 1, languageCode: Localizations.localeOf(context).languageCode)}'
          : null;
      return Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Radii.xxl),
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isDone
                  ? context.l10n.studyCompletedCheck
                  : context.l10n.planFlowFinishDay(day),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'EB Garamond',
                fontSize: TypeScale.titleLarge,
                fontWeight: FontWeight.bold,
                color: isDone ? palette.success : theme.colorScheme.onSurface,
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 4),
              Text(
                context.l10n.planFlowUpNext(next),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: palette.textMuted),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              height: 52,
              child: isDone
                  ? FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: planTonalStyle(context),
                      child: Text(context.l10n.commonDone),
                    )
                  : FilledButton.icon(
                      onPressed: _markReadAndPop,
                      style: planFilledStyle(context),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(context.l10n.planFlowMarkDayComplete),
                    ),
            ),
            if (isDone)
              TextButton(
                onPressed: _unmarkRead,
                child: Text(context.l10n.plansMarkUnread),
              ),
          ],
        ),
      );
    }

    final Widget navFooter;
    if (_isLastPassage) {
      navFooter = Padding(
        padding: const EdgeInsets.fromLTRB(0, 28, 0, 40),
        child: isPlan && canMark
            ? finishCard()
            : SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: planFilledStyle(context),
                  child: Text(context.l10n.commonDone),
                ),
              ),
      );
    } else {
      navFooter = Padding(
        padding: const EdgeInsets.fromLTRB(0, 28, 0, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.planFlowUpNext(context
                  .referenceInLocale(_passages[_passageIndex + 1].label)),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (_passageIndex > 0) ...[
                  SizedBox(
                    width: 56,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => _goToPassage(_passageIndex - 1),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: BorderSide(color: accent.withValues(alpha: 0.5)),
                        foregroundColor: accent,
                      ),
                      child: Icon(Icons.arrow_back_rounded,
                          size: 20, semanticLabel: context.l10n.commonBack),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: () => _goToPassage(_passageIndex + 1),
                      style: planFilledStyle(context),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                      label: Text(context.l10n.studyNextPassage),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    Color getThemeBackgroundColor() {
      if (surfaceStyle == SurfaceStyle.paperlike) {
        return theme.scaffoldBackgroundColor;
      }
      switch (appThemeMode) {
        case AppThemeMode.dawn:
          return AppColors.dawnBackground;
        case AppThemeMode.lilies:
          return AppColors.liliesBackground;
        case AppThemeMode.roses:
          return AppColors.rosesBackground;
        case AppThemeMode.olives:
          return AppColors.olivesBackground;
        case AppThemeMode.dusk:
          return AppColors.duskBackground;
        case AppThemeMode.fresh:
          return AppColors.freshBackground;
        default:
          return theme.scaffoldBackgroundColor;
      }
    }

    return Focus(
        focusNode: _readerFocusNode,
        autofocus: true,
        onKeyEvent: (node, event) => _handleKeyEvent(
              node,
              event,
              isPlan: isPlan,
              canMark: canMark,
              isDone: isDone,
            ),
        child: PopScope(
            canPop: _selectedVerses.isEmpty,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) return;
              if (_selectedVerses.isNotEmpty) {
                _clearSelection();
              }
            },
            child: Scaffold(
              backgroundColor: getThemeBackgroundColor(),
              body: Stack(
                children: [
                  Column(
                    children: [
                      // ── Compact top bar ──────────────────────────────────────────────
                      Container(
                        color: getThemeBackgroundColor(),
                        padding: EdgeInsets.only(
                            top: MediaQuery.of(context).padding.top + 4),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 740),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        IconButton(
                                          tooltip: context.l10n.commonBack,
                                          icon: const Icon(
                                              Icons.arrow_back_rounded,
                                              size: 22),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                          onPressed: () =>
                                              Navigator.of(context).pop(),
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                context.referenceInLocale(
                                                    passage.label),
                                                style: TextStyle(
                                                  fontFamily: 'EB Garamond',
                                                  fontSize: TypeScale.title,
                                                  fontWeight: FontWeight.bold,
                                                  color: theme.textTheme
                                                      .bodyLarge?.color,
                                                  height: 1.1,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                isPlan
                                                    ? '${activeTransId.toUpperCase()} · ${context.l10n.planFlowReaderSubtitle(widget.payload.dayNum!, planTitleFor(ref, widget.payload.planId!))}'
                                                    : activeTransId
                                                        .toUpperCase(),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: theme
                                                      .colorScheme.onSurface
                                                      .withValues(alpha: 0.4),
                                                  letterSpacing: 1.0,
                                                  fontSize: TypeScale.micro,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (widget.payload.mode !=
                                            StudyMode.deepDive)
                                          IconButton(
                                            tooltip:
                                                context.l10n.plansListenToday,
                                            onPressed: _openAudioQueue,
                                            icon: AudioListenIcon(
                                              playing: audioPlaying,
                                              color: accent,
                                              size: 20,
                                            ),
                                          ),
                                        const SizedBox(width: 4),
                                        // Full chapter toggle — compact pill
                                        Semantics(
                                          button: true,
                                          toggled: _showFullChapter,
                                          child: MouseRegion(
                                            cursor: SystemMouseCursors.click,
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => setState(() =>
                                                  _showFullChapter =
                                                      !_showFullChapter),
                                              // Invisible hit padding: 48dp target.
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 12),
                                                child: ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                          minHeight:
                                                              kMinTouchTarget),
                                                  child: Center(
                                                    widthFactor: 1,
                                                    child: AnimatedContainer(
                                                      duration: Motion.of(
                                                          context,
                                                          const Duration(
                                                              milliseconds:
                                                                  200)),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 10,
                                                          vertical: 5),
                                                      decoration: BoxDecoration(
                                                        color: _showFullChapter
                                                            ? accent.withValues(
                                                                alpha: 0.15)
                                                            : Colors
                                                                .transparent,
                                                        border: Border.all(
                                                            color: _showFullChapter
                                                                ? accent
                                                                : theme
                                                                    .dividerColor,
                                                            width: 1),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(
                                                                    Radii.lg),
                                                      ),
                                                      child: Text(
                                                        context.l10n
                                                            .studyFullChapter,
                                                        style: TextStyle(
                                                          fontSize:
                                                              TypeScale.caption,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: _showFullChapter
                                                              ? accent
                                                              : theme
                                                                  .colorScheme
                                                                  .onSurface
                                                                  .withValues(
                                                                      alpha:
                                                                          0.5),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                // Segmented passage progress (replaces the small
                                // "Passage 1 of 4" caption); tap a segment to jump.
                                if (_passages.length > 1)
                                  Semantics(
                                    label: context.l10n.studyPassageOfTotal(
                                        _passageIndex + 1, _passages.length),
                                    child: ExcludeSemantics(
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            14, 0, 14, 4),
                                        child: Row(
                                          children: [
                                            for (var p = 0;
                                                p < _passages.length;
                                                p++)
                                              Expanded(
                                                child: MouseRegion(
                                                  cursor:
                                                      SystemMouseCursors.click,
                                                  child: GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () =>
                                                        _goToPassage(p),
                                                    child: Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 2,
                                                          vertical: 8),
                                                      child: AnimatedContainer(
                                                        duration: Motion.of(
                                                            context,
                                                            Motion.normal),
                                                        height: 4,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: p <=
                                                                  _passageIndex
                                                              ? accent
                                                              : accent
                                                                  .withValues(
                                                                      alpha:
                                                                          0.18),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(Radii
                                                                      .pill),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                const Divider(height: 1, thickness: 0.5),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // ── Verse list + nav footer ──────────────────────────────────────
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 740),
                            child: GestureDetector(
                              onHorizontalDragEnd: (details) {
                                if (details.primaryVelocity == null) return;
                                const threshold = 300.0;
                                if (details.primaryVelocity! < -threshold &&
                                    !_isLastPassage) {
                                  _goToPassage(_passageIndex + 1);
                                } else if (details.primaryVelocity! >
                                        threshold &&
                                    _passageIndex > 0) {
                                  _goToPassage(_passageIndex - 1);
                                }
                              },
                              child: ListView.builder(
                                // ValueKey resets scroll to top on passage/toggle change — no scrollTo needed
                                key: ValueKey(
                                    '$_passageIndex-$_showFullChapter'),
                                padding:
                                    const EdgeInsets.fromLTRB(20, 12, 20, 0),
                                // +1 for the nav footer appended after the last verse
                                itemCount: verses.length + 1,
                                itemBuilder: (context, i) {
                                  // Last item = nav footer (next/mark-as-read)
                                  if (i == verses.length) return navFooter;

                                  final verse = verses[i];
                                  final verseKey = generateVerseKey(
                                      passage.book.abbreviation,
                                      passage.chapterNum,
                                      verse.number);
                                  final isSelected =
                                      _selectedVerses.contains(verse.number);
                                  // A deep-linked verse keeps its accent wash until the
                                  // reader taps or selects something.
                                  final isFocused =
                                      _focusVerse == verse.number &&
                                          !isSelected;
                                  final isBookmarked =
                                      bookmarks.contains(verseKey);
                                  final hasStudy = versesWithStudy.contains(
                                      '${passage.book.name}|${passage.chapterNum}|${verse.number}');
                                  void openVerseMenu() {
                                    showModalBottomSheet<void>(
                                      context: context,
                                      backgroundColor: Colors.transparent,
                                      useRootNavigator: true,
                                      builder: (ctx) => VerseContextMenuSheet(
                                        verseNumber: verse.number,
                                        bookName: passage.book.name,
                                        chapterNum: passage.chapterNum,
                                        bookNumber: ref
                                                .read(bibleProvider)
                                                .books
                                                .indexOf(passage.book) +
                                            1,
                                        onCustomSelection: () {},
                                      ),
                                    );
                                  }

                                  final savedColorIdx = highlights[verseKey];
                                  Color? highlightColor;
                                  if (savedColorIdx != null &&
                                      savedColorIdx >= 0 &&
                                      savedColorIdx < highlightPalette.length) {
                                    highlightColor =
                                        AppColors.getRenderedHighlightColor(
                                            highlightPalette[savedColorIdx],
                                            theme.brightness,
                                            theme.scaffoldBackgroundColor);
                                  }

                                  PericopeEntry? pericopeHeading;
                                  for (final p in chapterPericopes) {
                                    if (p.startVerse == verse.number) {
                                      pericopeHeading = p;
                                      break;
                                    }
                                  }

                                  final finalHeadingText =
                                      pericopeHeading?.title;

                                  Widget? topCommentary;
                                  if (i == 0 &&
                                      widget.payload.mode ==
                                          StudyMode.deepDive) {
                                    topCommentary = Container(
                                      margin: const EdgeInsets.only(
                                          bottom: 24.0, top: 8.0),
                                      padding: const EdgeInsets.all(16.0),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.1),
                                        borderRadius:
                                            BorderRadius.circular(Radii.lg),
                                        border: Border.all(
                                            color:
                                                accent.withValues(alpha: 0.3)),
                                      ),
                                      child: CommentaryView(
                                        book: widget.payload.deepDiveBook!,
                                        chapter:
                                            widget.payload.deepDiveChapter!,
                                        verse: widget.payload.deepDiveVerse,
                                        verseText:
                                            widget.payload.deepDiveVerseText ??
                                                '',
                                      ),
                                    );
                                  }

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (topCommentary != null) topCommentary,
                                      if (finalHeadingText != null &&
                                          finalHeadingText.isNotEmpty) ...[
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 16.0,
                                            bottom: 8.0,
                                            left:
                                                4.0, // Indent less than main reader since passage is padded
                                            right: 4.0,
                                          ),
                                          child: Text(
                                            finalHeadingText,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              color: theme.primaryColor,
                                              fontSize:
                                                  typography.fontSize * 1.05,
                                              fontFamily: typography.fontFamily,
                                              fontWeight: FontWeight.w600,
                                              fontStyle: FontStyle.italic,
                                              letterSpacing: 0.1,
                                            ),
                                            textAlign: TextAlign.left,
                                          ),
                                        ),
                                      ],
                                      Semantics(
                                        key: _verseKeys.putIfAbsent(
                                            verse.number, GlobalKey.new),
                                        selected: isSelected,
                                        // Screen readers reach the long-press menu
                                        // by name.
                                        customSemanticsActions: {
                                          CustomSemanticsAction(
                                              label: context.l10n
                                                  .spaceMore): openVerseMenu,
                                        },
                                        child: GestureDetector(
                                          onTap: () => _toggleVerseSelection(
                                              verse.number),
                                          onDoubleTap: () {
                                            HapticFeedback.lightImpact();
                                            VerseActionLogic.handleBookmark(
                                                context,
                                                theme,
                                                ref,
                                                passage.book.name,
                                                passage.chapterNum,
                                                [verse.number]);
                                          },
                                          onLongPress: () {
                                            HapticFeedback.mediumImpact();
                                            openVerseMenu();
                                          },
                                          child: AnimatedContainer(
                                            key: ValueKey(
                                                'verse-${passage.chapterNum}-${verse.number}'),
                                            duration: Motion.of(
                                                context,
                                                const Duration(
                                                    milliseconds: 200)),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 7),
                                            margin: const EdgeInsets.only(
                                                bottom: 2),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? (highlightColor != null
                                                      ? highlightColor
                                                          .withValues(
                                                              alpha: 0.4)
                                                      : theme.primaryColor
                                                          .withValues(
                                                              alpha: 0.15))
                                                  : isFocused
                                                      ? accent.withValues(
                                                          alpha: 0.13)
                                                      : (highlightColor != null
                                                          ? highlightColor
                                                              .withValues(
                                                                  alpha: 0.3)
                                                          : Colors.transparent),
                                              border: isFocused
                                                  ? Border(
                                                      left: BorderSide(
                                                          color: accent,
                                                          width: 3))
                                                  : null,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      Radii.sm),
                                            ),
                                            child: Builder(builder: (ctx) {
                                              final fontStyle = TextStyle(
                                                fontFamily:
                                                    typography.fontFamily,
                                                fontStyle: typography.fontStyle,
                                                fontSize: typography.fontSize,
                                                height: typography.lineHeight,
                                                letterSpacing: 0.15,
                                                color: theme
                                                    .textTheme.bodyLarge?.color,
                                                decoration: isBookmarked
                                                    ? TextDecoration.underline
                                                    : null,
                                                decorationColor: isBookmarked
                                                    ? theme.primaryColor
                                                    : null,
                                                decorationThickness: 2.0,
                                              );

                                              final List<TextSpan> spans = [];
                                              final redStyle =
                                                  fontStyle.copyWith(
                                                      color: redLetterColor);
                                              final String text = verse.text;
                                              int cur = 0;
                                              while (cur < text.length) {
                                                final s =
                                                    text.indexOf('‹', cur);
                                                if (s == -1) {
                                                  spans.add(TextSpan(
                                                      text: text.substring(cur),
                                                      style: fontStyle));
                                                  break;
                                                }
                                                if (s > cur) {
                                                  spans.add(TextSpan(
                                                      text: text.substring(
                                                          cur, s),
                                                      style: fontStyle));
                                                }
                                                final e =
                                                    text.indexOf('›', s + 1);
                                                if (e == -1) {
                                                  spans.add(TextSpan(
                                                      text:
                                                          text.substring(s + 1),
                                                      style: redStyle));
                                                  break;
                                                }
                                                spans.add(TextSpan(
                                                    text: text.substring(
                                                        s + 1, e),
                                                    style: redStyle));
                                                cur = e + 1;
                                              }

                                              return RichText(
                                                textScaler:
                                                    MediaQuery.textScalerOf(
                                                        context),
                                                text: TextSpan(
                                                  style: fontStyle,
                                                  children: [
                                                    TextSpan(
                                                      text: '${verse.number}  ',
                                                      style: fontStyle.copyWith(
                                                        color:
                                                            theme.primaryColor,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: typography
                                                                .fontSize *
                                                            0.75,
                                                        decoration: hasStudy
                                                            ? TextDecoration
                                                                .underline
                                                            : null,
                                                        decorationStyle:
                                                            TextDecorationStyle
                                                                .dotted,
                                                        decorationColor: theme
                                                            .primaryColor
                                                            .withValues(
                                                                alpha: 0.6),
                                                      ),
                                                    ),
                                                    ...spans,
                                                  ],
                                                ),
                                              );
                                            }),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // ── Verse action bar (bottom anchored) ───────────────────────────
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: AnimatedSwitcher(
                      duration: Motion.of(context, Motion.normal),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        if (child.key == const ValueKey('empty')) {
                          return const SizedBox.shrink();
                        }
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 1),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        );
                      },
                      child: _selectedVerses.isNotEmpty
                          ? SafeArea(
                              top: false,
                              key: const ValueKey('content'),
                              child: _VerseActionBar(
                                selectedVerses: _selectedVerses.toList()
                                  ..sort(),
                                bookName: passage.book.name,
                                bookAbbrev: passage.book.abbreviation,
                                chapterNum: passage.chapterNum,
                                onDismiss: _clearSelection,
                                onHighlight: () =>
                                    VerseActionLogic.handleHighlightInteraction(
                                  context: context,
                                  ref: ref,
                                  theme: theme,
                                  bookAbbrev: passage.book.abbreviation,
                                  chapterNum: passage.chapterNum,
                                  targetVerses: _selectedVerses.toList()
                                    ..sort(),
                                  isLongPress: false,
                                  onClearSelection: _clearSelection,
                                ),
                                onHighlightLongPress: () =>
                                    VerseActionLogic.handleHighlightInteraction(
                                  context: context,
                                  ref: ref,
                                  theme: theme,
                                  bookAbbrev: passage.book.abbreviation,
                                  chapterNum: passage.chapterNum,
                                  targetVerses: _selectedVerses.toList()
                                    ..sort(),
                                  isLongPress: true,
                                  onClearSelection: _clearSelection,
                                ),
                                onCommentary: (verseNum) {
                                  final vIdx = verseNum - 1;
                                  final verseText = vIdx >= 0 &&
                                          vIdx < passage.chapter.verses.length
                                      ? passage.chapter.verses[vIdx].text
                                      : '';
                                  _showCommentary(verseNum, verseText,
                                      passage.book.name, passage.chapterNum);
                                  _clearSelection();
                                },
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('empty')),
                    ),
                  ),
                ],
              ),
            )));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Verse Action Bar (no Consumer; reads/writes via passed callbacks)
// ─────────────────────────────────────────────────────────────────────────────

class _VerseActionBar extends ConsumerWidget {
  final List<int> selectedVerses;
  final String bookName;
  final String bookAbbrev;
  final int chapterNum;
  final VoidCallback onDismiss;
  final VoidCallback onHighlight;
  final VoidCallback onHighlightLongPress;
  final void Function(int verseNum) onCommentary;

  const _VerseActionBar({
    required this.selectedVerses,
    required this.bookName,
    required this.bookAbbrev,
    required this.chapterNum,
    required this.onDismiss,
    required this.onHighlight,
    required this.onHighlightLongPress,
    required this.onCommentary,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final accent = theme.primaryColor;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0, left: 16, right: 16),
      child: TexturedGlassContainer(
        borderRadius: BorderRadius.circular(Radii.xxxl),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Text(
                    context.l10n.studySelectedCount(selectedVerses.length),
                    style: theme.textTheme.labelMedium),
              ),
              // Highlight — opens color palette sheet
              GestureDetector(
                onLongPress: onHighlightLongPress,
                child: IconButton(
                  tooltip: context.l10n.studyHighlight,
                  icon: Icon(Icons.highlight_rounded, color: accent),
                  onPressed: onHighlight,
                ),
              ),
              // Bookmark
              IconButton(
                tooltip: context.l10n.studyBookmark,
                icon: Icon(Icons.bookmark_rounded, color: accent),
                onPressed: () {
                  VerseActionLogic.handleBookmark(context, theme, ref, bookName,
                      chapterNum, selectedVerses);
                  onDismiss();
                },
              ),
              // Note
              IconButton(
                tooltip: context.l10n.studyAddNote,
                icon: Icon(Icons.note_add_rounded, color: accent),
                onPressed: () async {
                  await VerseActionLogic.handleNote(context, ref, theme,
                      bookName, chapterNum, selectedVerses);
                  onDismiss();
                },
              ),
              // Commentary (first selected verse)
              IconButton(
                tooltip: context.l10n.studyCommentaryEyebrow,
                icon: Icon(Icons.star_rounded, color: accent),
                onPressed: () => onCommentary(selectedVerses.first),
              ),
              // Share
              IconButton(
                tooltip: context.l10n.commonShare,
                icon: Icon(Icons.share_rounded, color: accent),
                onPressed: () async {
                  await VerseActionLogic.handleShare(
                      context, ref, bookName, chapterNum, selectedVerses);
                  onDismiss();
                },
              ),
              IconButton(
                tooltip: context.l10n.commonClose,
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: onDismiss,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
