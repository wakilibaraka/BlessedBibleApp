import 'dart:async';
import '../../theme/design_tokens.dart';
import 'dart:ui';
import '../widgets/strongs_entry_sheet.dart';

import '../widgets/dictionary_entry_sheet.dart';

import '../sheets/appearance_settings_sheet.dart';

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../l10n/l10n.dart';
import '../../data/localized_book_names.dart';
import '../../services/audio_bible_service.dart';
import '../../theme/app_colors.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bible_story_reader_screen.dart';
import '../../state/devotional_provider.dart';

import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'main_nav_screen.dart' show kBottomDockHeight, kBottomDockInset;

import '../../data/models/bible_model.dart';
import '../../state/bible_provider.dart';
import '../../state/dictionary_provider.dart';
import '../../state/nav_provider.dart';

import '../../state/read_settings_provider.dart';
import '../../state/surface_style_provider.dart';
import '../../state/user_data_provider.dart';
import '../../state/reading_plan_provider.dart';
import '../../state/streak_provider.dart';
import '../../state/pericopes_provider.dart';

import '../../models/pericope_entry.dart';
import '../../state/most_read_provider.dart';
import '../../data/local_storage/preferences_service.dart';
import '../../data/models/translation_model.dart';
import '../../state/hints_provider.dart';
import '../../models/share_content.dart';
import '../../services/share_service.dart';
import '../widgets/audio_bible_sheet.dart';
import '../widgets/audio_listen_icon.dart';
import '../../state/audio_bible_provider.dart';
import '../widgets/share_sheet.dart';
import '../widgets/radial_action_menu.dart';
import '../widgets/cross_references_sheet.dart';
import 'notes_list_screen.dart';
import 'present_screen.dart';

import '../sheets/translation_picker_sheet.dart';

import '../widgets/day_complete_celebration.dart';
import '../widgets/dynamic_toast.dart';
import '../widgets/state_views.dart';
import '../../state/theme_provider.dart';
import '../../state/bbe_substitutions_provider.dart';
import '../../state/typography_provider.dart';
import '../../state/immersive_mode_provider.dart';
import '../../state/read_selection_provider.dart';
import '../../state/commentary_provider.dart';
import '../../state/read_location_provider.dart';
import '../widgets/textured_glass_container.dart';

import '../../state/translation_provider.dart';
import '../../theme/reading_tokens.dart';
import '../widgets/commentary_view.dart';
import '../widgets/verse_link_text.dart';
import '../widgets/verse_preview_modal.dart';
import '../../utils/passage.dart';
import '../sheets/verse_context_menu_sheet.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../sheets/book_chapter_selector_sheet.dart';

class ExpandedChipsNotifier extends Notifier<Map<int, String?>> {
  @override
  Map<int, String?> build() => {};

  void toggle(int verseNumber) {
    if (state.containsKey(verseNumber)) {
      state = {...state}..remove(verseNumber);
    } else {
      state = {...state, verseNumber: null};
    }
  }

  void setLanguage(int verseNumber, String languageId) {
    state = {...state, verseNumber: languageId};
  }

  void clear(int verseNumber) {
    if (state.containsKey(verseNumber)) {
      state = {...state}..remove(verseNumber);
    }
  }
}

/// A callback to open the book/chapter selector from outside ReadScreen (e.g. from FAB).
class NavMenuTriggerNotifier extends Notifier<VoidCallback?> {
  @override
  VoidCallback? build() => null;
  void set(VoidCallback? callback) => state = callback;
}

final navMenuTriggerProvider =
    NotifierProvider<NavMenuTriggerNotifier, VoidCallback?>(
        NavMenuTriggerNotifier.new);

final expandedChipsProvider =
    NotifierProvider<ExpandedChipsNotifier, Map<int, String?>>(
        ExpandedChipsNotifier.new);

String _getLanguageAbbr(String languageName) {
  switch (languageName.toLowerCase()) {
    case 'english':
      return 'EN';
    case 'swahili':
      return 'SW';
    case 'french':
      return 'FR';
    case 'italian':
      return 'IT';
    case 'spanish':
      return 'ES';
    case 'tagalog':
      return 'TL';
    case 'arabic':
      return 'AR';
    case 'chinese':
      return 'ZH';
    case 'hindi':
      return 'HI';
    case 'korean':
      return 'KO';
    case 'russian':
      return 'RU';
    case 'german':
      return 'DE';
    case 'japanese':
      return 'JA';
    case 'portuguese':
      return 'PT';
    case 'dutch':
      return 'NL';
    case 'romanian':
      return 'RO';
    case 'ukrainian':
      return 'UK';
    case 'polish':
      return 'PL';
    case 'indonesian':
      return 'ID';
    default:
      return languageName.length >= 2
          ? languageName.substring(0, 2).toUpperCase()
          : languageName.toUpperCase();
  }
}

String _getTranslationLabel(
    String translationId, List<TranslationInfo> allInstalled,
    {String? defaultName}) {
  try {
    final info =
        allInstalled.firstWhere((t) => t.translationId == translationId);
    final sameLanguageVersions =
        allInstalled.where((t) => t.languageName == info.languageName).toList();
    if (sameLanguageVersions.length > 1) {
      return info.abbreviation.toUpperCase();
    }
    return _getLanguageAbbr(info.languageName);
  } catch (_) {
    if (defaultName != null) return _getLanguageAbbr(defaultName);
    return translationId.toUpperCase();
  }
}

class ReadScreen extends ConsumerStatefulWidget {
  const ReadScreen({super.key});

  @override
  ConsumerState<ReadScreen> createState() => _ReadScreenState();
}

class _ReadScreenState extends ConsumerState<ReadScreen>
    with WidgetsBindingObserver {
  late PageController _pageController;
  bool _hasInitialJumped = false;
  int _currentPageIndex = 0;
  final Map<int, ItemScrollController> _itemScrollControllers = {};
  final Map<int, ItemPositionsListener> _itemPositionsListeners = {};

  void _showDictionaryPopover(String normalizedWord, {int? verseNumber}) {
    final style = ref.read(readSettingsProvider).popupStyle;
    final isFloating = style == PopupStyle.floating;
    final loc = ref.read(readLocationProvider);
    final book = verseNumber != null ? loc.bookName : null;
    final chapter = verseNumber != null ? loc.chapter : null;

    if (isFloating) {
      showDialog<void>(
        context: context,
        builder: (context) => DictionaryEntrySheet(
          normalizedWord: normalizedWord,
          isFloating: true,
          verseBook: book,
          verseChapter: chapter,
          verseNumber: verseNumber,
        ),
      );
    } else {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => DictionaryEntrySheet(
          normalizedWord: normalizedWord,
          isFloating: false,
          verseBook: book,
          verseChapter: chapter,
          verseNumber: verseNumber,
        ),
      );
    }
  }

  /// Global press point captured by onLongPressStart, used to anchor the
  /// radial menu (a plain onLongPress has no position).
  Offset? _pendingLongPressPosition;

  /// Verse long-press: the radial ring when that style is selected,
  /// otherwise the classic context sheet. Both come from one place so the
  /// gesture contract stays identical.
  void _handleVerseLongPress(
    Offset? globalPosition,
    int verseNumber,
    String bookName,
    int chapterNumber,
    int bookNumber,
  ) {
    final radial =
        ref.read(readSettingsProvider.select((s) => s.verseActionStyle)) ==
            VerseActionStyle.radial;
    if (radial && globalPosition != null) {
      final theme = Theme.of(context);
      RadialActionMenu.show(
        context,
        anchor: globalPosition,
        actions: [
          RadialAction(
            icon: Icons.copy_rounded,
            label: context.l10n.commonCopy,
            onTap: () => VerseActionLogic.handleCopy(
                context, ref, bookName, chapterNumber, [verseNumber]),
          ),
          RadialAction(
            icon: Icons.bookmark_border_rounded,
            label: context.l10n.readActionBookmark,
            onTap: () => VerseActionLogic.handleBookmark(
                context, theme, ref, bookName, chapterNumber, [verseNumber]),
          ),
          RadialAction(
            icon: Icons.note_add_outlined,
            label: context.l10n.readActionNote,
            onTap: () => VerseActionLogic.handleNote(
                context, ref, theme, bookName, chapterNumber, [verseNumber]),
          ),
          RadialAction(
            icon: Icons.menu_book_rounded,
            label: context.l10n.readActionCommentary,
            onTap: () => VerseActionLogic.handleCommentary(context, ref,
                bookName, chapterNumber, verseNumber, [verseNumber]),
          ),
          RadialAction(
            icon: Icons.translate_rounded,
            label: context.l10n.studyWordStudy,
            onTap: () => VerseActionLogic.handleWordStudy(context, ref,
                bookName, chapterNumber, verseNumber, [verseNumber]),
          ),
          RadialAction(
            icon: Icons.link_rounded,
            label: context.l10n.readActionRelated,
            onTap: () => showCrossReferencesSheet(
              context,
              bookNumber: bookNumber,
              chapter: chapterNumber,
              verse: verseNumber,
              bookName: bookName,
            ),
          ),
          RadialAction(
            icon: Icons.ios_share_rounded,
            label: context.l10n.commonShare,
            onTap: () => VerseActionLogic.handleShareOptions(
                context, ref, bookName, chapterNumber, [verseNumber]),
          ),
        ],
      );
      return;
    }

    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => VerseContextMenuSheet(
        verseNumber: verseNumber,
        bookName: bookName,
        chapterNum: chapterNumber,
        bookNumber: bookNumber,
        onCustomSelection: _enterPageSelection,
      ),
    );
  }

  int? _navigatedVerseIndex;

  /// True once the listener drags the text away from the narration; auto
  /// follow stops until they tap "back to the playing verse".
  bool _audioFollowPaused = false;

  /// The chapter the paused follow belongs to, so moving to another chapter
  /// starts following again.
  String? _followedAudioChapterId;

  Timer? _scrollDebounceTimer;
  VoidCallback? _pendingScrollSave;
  Timer? _visitTimer;
  Timer? _scrollEndTimer;

  Timer? _pageDebounceTimer;
  bool _requestedJfbWarmup = false;
  void Function(bool disposing)? _pendingPageSave;

  void _flushPendingReadState({bool disposing = false}) {
    if (_pageDebounceTimer?.isActive ?? false) {
      _pageDebounceTimer?.cancel();
      final fn = _pendingPageSave;
      _pendingPageSave = null;
      fn?.call(disposing);
    }
    if (_scrollDebounceTimer?.isActive ?? false) {
      _scrollDebounceTimer?.cancel();
      final fn = _pendingScrollSave;
      _pendingScrollSave = null;
      fn?.call();
    }
  }

  final ValueNotifier<bool> _isScrolling = ValueNotifier(false);

  // ── Hints ────────────────────────────────────────────────────────
  String? _currentHintId;
  String? _currentHintMessage;
  Timer? _hintTimer;

  void _showHint(String id, String message) {
    if (mounted && _currentHintId == null) {
      setState(() {
        _currentHintId = id;
        _currentHintMessage = message;
      });
      _hintTimer?.cancel();
      _hintTimer = Timer(const Duration(seconds: 8), _dismissHint);
    }
  }

  void _dismissHint() {
    if (mounted && _currentHintId != null) {
      ref.read(hintsProvider.notifier).markSeen(_currentHintId!);
      setState(() {
        _currentHintId = null;
        _currentHintMessage = null;
      });
    }
  }

  void _tryShowHint(String id, String message) {
    if (ref.read(preferencesProvider).showReadingTips) {
      ref.read(hintsProvider.notifier).maybeShowHint(id, () {
        Future.microtask(() => _showHint(id, message));
      });
    }
  }
  // ────────────────────────────────────────────────────────────────

  bool _isPageSelectionMode = false;

  /// Selection-mode verse keys per page. The PageView keeps neighbour pages
  /// built, so a single shared list would repeat the same GlobalKeys in the
  /// tree.
  final Map<int, List<GlobalKey>> _selectionVerseKeys = {};
  int _selectionTargetIndex = 0;

  List<GlobalKey> _selectionKeysFor(int pageIndex, int count) {
    final keys = _selectionVerseKeys.putIfAbsent(pageIndex, () => []);
    if (keys.length != count) {
      keys
        ..clear()
        ..addAll(List.generate(count, (_) => GlobalKey()));
    }
    return keys;
  }

  void _enterPageSelection() {
    int topIndex = 0;
    final positions =
        _itemPositionsListeners[_currentPageIndex]?.itemPositions.value;
    if (positions != null && positions.isNotEmpty) {
      final visible = positions.where((p) => p.itemTrailingEdge > 0).toList();
      visible.sort((a, b) => a.itemLeadingEdge.compareTo(b.itemLeadingEdge));
      if (visible.isNotEmpty) {
        topIndex = visible.first.index;
      }
    }
    _selectionTargetIndex = topIndex;

    ref.read(navHiddenProvider.notifier).set(true);
    setState(() {
      _isPageSelectionMode = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final keys = _selectionVerseKeys[_currentPageIndex];
      if (keys == null ||
          _selectionTargetIndex < 0 ||
          _selectionTargetIndex >= keys.length) {
        return;
      }
      final verseContext = keys[_selectionTargetIndex].currentContext;
      final verseBox = verseContext?.findRenderObject();
      // Scroll only the vertical verse list. Scrollable.ensureVisible also
      // shifts the horizontal PageView by the list padding, and the page
      // snaps to the next chapter.
      final list = verseContext == null
          ? null
          : Scrollable.maybeOf(verseContext, axis: Axis.vertical);
      if (verseBox != null && list != null) {
        unawaited(list.position
            .ensureVisible(verseBox, alignment: 0.0, duration: Duration.zero));
      }
    });
  }

  void _exitPageSelection() {
    int topIndex = 0;
    final keys = _selectionVerseKeys[_currentPageIndex] ?? const [];
    for (int i = 0; i < keys.length; i++) {
      final key = keys[i];
      final ctx = key.currentContext;
      if (ctx != null) {
        final box = ctx.findRenderObject() as RenderBox?;
        final scrollableState = Scrollable.maybeOf(ctx);
        if (box != null && scrollableState != null) {
          final scrollableBox =
              scrollableState.context.findRenderObject() as RenderBox?;
          if (scrollableBox != null) {
            final position =
                box.localToGlobal(Offset.zero, ancestor: scrollableBox);
            if (position.dy >= 0) {
              topIndex = i;
              break;
            }
          }
        }
      }
    }

    ref.read(navHiddenProvider.notifier).set(false);
    setState(() {
      _isPageSelectionMode = false;
    });

    if (topIndex > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _itemScrollControllers[_currentPageIndex]?.jumpTo(index: topIndex);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (ref.read(navProvider) == 1) {
          ref.read(streakProvider.notifier).markReadToday();
        }

        // The reader is built after Home, so a verse opened from Home in
        // the meantime is already waiting for it.
        final pending = ref.read(readLocationProvider);
        if (pending.requestedVerse != null) _applyLocationRequest(pending);

        // Cancellable (not Future.delayed) so tests disposing the tree
        // don't trip on a pending timer — and so it never fires post-dispose.
        _hintTimer = Timer(const Duration(seconds: 2), () {
          if (!mounted || ref.read(navProvider) != 1) return;
          final prefs = ref.read(preferencesProvider);
          if (!prefs.showReadingTips) return;

          final hints = ref.read(hintsProvider);
          if (!hints.contains('seen_commentary_hint')) {
            _tryShowHint(
                'seen_commentary_hint', context.l10n.readCommentaryHint);
          }
        });
      }
    });
  }

  /// Applies a location request (page jump, verse scroll, commentary) made
  /// from elsewhere in the app. Runs for every change to the location, and
  /// once when the reader is first built in case the request came first.
  void _applyLocationRequest(ReadLocationState next) {
    if (!mounted) return;
    final flatChapters = ref.read(flatChaptersProvider);
    final bibleState = ref.read(bibleProvider);
    final isLoading = bibleState.isLoading;
    final allBooks = bibleState.books;
    if (flatChapters.isNotEmpty && _hasInitialJumped) {
      final targetIndex = _pageIndexFor(next, flatChapters);
      if (targetIndex != -1 && _pageController.hasClients) {
        final currentPage = _pageController.page?.round() ?? 0;
        if (currentPage != targetIndex) {
          if ((currentPage - targetIndex).abs() == 1) {
            _animateToPage(targetIndex);
          } else {
            _pageController.jumpToPage(targetIndex);
          }
        }
      }
    }

    final reqVerse = next.requestedVerse;
    if (reqVerse != null) {
      _scrollToVerse(reqVerse, next);
      ref.read(readLocationProvider.notifier).clearRequestedVerse();
    }
    if (next.openCommentary && reqVerse != null) {
      if (!isLoading && allBooks.isNotEmpty) {
        try {
          int bookIdx =
              allBooks.indexWhere((b) => b.abbreviation == next.bookAbbrev);
          if (bookIdx == -1) bookIdx = 0;
          final book = allBooks[bookIdx];

          if (book.chapters.isEmpty) return;
          int chapIdx =
              book.chapters.indexWhere((c) => c.number == next.chapter);
          if (chapIdx == -1) chapIdx = 0;
          final chapter = book.chapters[chapIdx];
          if (reqVerse <= chapter.verses.length) {
            final verseText = chapter.verses[reqVerse - 1].text;
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                _showCommentaryBottomSheet(reqVerse, verseText);
              }
            });
          }
        } catch (_) {}
      }
      ref.read(readLocationProvider.notifier).clearCommentary();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Release wakelock and flush any debounced scroll/page position when the
    // app goes to background or closes; re-enable wakelock on resume.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _flushPendingReadState();
      WakelockPlus.disable();
    } else if (state == AppLifecycleState.resumed) {
      final readSettings = ref.read(readSettingsProvider);
      if (readSettings.keepScreenAwake) WakelockPlus.enable();
    }
  }

  @override
  void dispose() {
    _flushPendingReadState(disposing: true);
    _hintTimer?.cancel();
    _scrollDebounceTimer?.cancel();
    _visitTimer?.cancel();
    _scrollEndTimer?.cancel();
    _pageDebounceTimer?.cancel();

    _isScrolling.dispose();

    _pageController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable(); // Release wakelock
    super.dispose();
  }

  void _toggleVerseSelection(int index) {
    setState(() {
      _navigatedVerseIndex = null;
    });
    ref.read(readSelectionProvider.notifier).toggle(index);
  }

  void _clearSelection() {
    setState(() {
      _navigatedVerseIndex = null;
    });
    ref.read(readSelectionProvider.notifier).clear();
  }

  /// The page that holds [loc]'s chapter. The book *name* wins when the two
  /// halves of the location disagree, so a stale abbreviation can never open
  /// a different book's chapter (the bug behind "tap to read in context"
  /// landing on the wrong book).
  int _pageIndexFor(ReadLocationState loc, List<FlatChapter> flatChapters) {
    final name = loc.bookName.toLowerCase();
    final abbrev = loc.bookAbbrev.toLowerCase();
    final byName = flatChapters.indexWhere((fc) =>
        fc.book.name.toLowerCase() == name && fc.chapter.number == loc.chapter);
    if (byName != -1) return byName;
    return flatChapters.indexWhere((fc) =>
        fc.book.abbreviation.toLowerCase() == abbrev &&
        fc.chapter.number == loc.chapter);
  }

  /// The reader page showing the chapter that is playing, or -1.
  int _audioPageIndex() {
    final audio = ref.read(audioBibleProvider);
    final book = audio.book;
    final chapter = audio.chapter;
    if (book == null || chapter == null) return -1;
    final flatChapters = ref.read(flatChaptersProvider);
    // Both sides in the app's spelling, so the recording's "Song of Songs"
    // still finds the reader's "Song of Solomon" page.
    final wanted = AudioBibleService.appBookName(book).toLowerCase();
    return flatChapters.indexWhere((fc) =>
        AudioBibleService.appBookName(fc.book.name).toLowerCase() == wanted &&
        fc.chapter.number == chapter);
  }

  /// Scrolls the reader to the verse being narrated. Only called when the
  /// narrated verse changes, and never while the listener is dragging.
  void _followAudioVerse(int verse) {
    if (_audioFollowPaused || _isScrolling.value) return;
    final audio = ref.read(audioBibleProvider);
    if (!audio.followAudio || !audio.isCurrentChapter) return;
    final index = _audioPageIndex();
    if (index < 0) return;
    if (_currentPageIndex != index) {
      _animateToPage(index);
      // The new page's list has no scroll controller until it builds; the
      // next verse change will scroll it.
      return;
    }
    final controller = _itemScrollControllers[index];
    if (controller == null || !controller.isAttached) return;
    final duration = Motion.of(context, const Duration(milliseconds: 450));
    if (duration == Duration.zero) {
      controller.jumpTo(index: verse - 1, alignment: 0.25);
    } else {
      controller.scrollTo(
        index: verse - 1,
        duration: duration,
        curve: Curves.easeInOutCubic,
        alignment: 0.25,
      );
    }
  }

  void _backToPlayingVerse() {
    setState(() => _audioFollowPaused = false);
    final verse = ref.read(audioBibleProvider).currentVerse;
    if (verse != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _followAudioVerse(verse);
      });
    }
  }

  /// A drag means the listener took over, so auto follow steps aside until
  /// they ask for it back. Programmatic scrolls have no drag details and are
  /// ignored here.
  void _noteManualScroll(ScrollNotification notification) {
    if (notification is! ScrollStartNotification) return;
    if (notification.dragDetails == null) return;
    final audio = ref.read(audioBibleProvider);
    if (!audio.playing || _audioFollowPaused) return;
    setState(() => _audioFollowPaused = true);
  }

  Widget _buildBackToVersePill(BuildContext context, ThemeData theme) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.pill),
        onTap: _backToPlayingVerse,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: AppColors.goldAccent.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: context.palette.shadow,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AudioListenIcon(
                playing: true,
                color: AppColors.goldAccent,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                context.l10n.audioBackToVerse,
                style: theme.textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToVerse(int verse, ReadLocationState loc) {
    void tryScroll(int retries) {
      if (!mounted) return;
      final flatChapters = ref.read(flatChaptersProvider);
      if (flatChapters.isEmpty) return;

      final targetIndex = _pageIndexFor(loc, flatChapters);
      if (targetIndex != -1) {
        final controller = _itemScrollControllers[targetIndex];
        final listener = _itemPositionsListeners[targetIndex];

        if (controller != null && controller.isAttached) {
          final scrollDuration =
              Motion.of(context, const Duration(milliseconds: 600));
          if (scrollDuration == Duration.zero) {
            // Reduced motion: jump straight to the verse.
            controller.jumpTo(index: verse - 1, alignment: 0.15);
          } else {
            controller.scrollTo(
              index: verse - 1,
              duration: scrollDuration,
              curve: Curves.easeInOutCubic,
              alignment: 0.15, // Account for top header
            );
          }

          if (listener != null) {
            // Overscroll hack has been removed since we no longer have massive bottom padding.
          }

          // Keep the jumped-to verse marked until the reader interacts
          // (turns the page or taps a verse), so it is still visible when the
          // jump crosses hundreds of pages.
          if (mounted && _navigatedVerseIndex != verse - 1) {
            setState(() {
              _navigatedVerseIndex = verse - 1;
            });
          }
        } else if (retries < 20) {
          Future.delayed(
              const Duration(milliseconds: 50), () => tryScroll(retries + 1));
        }
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      tryScroll(0);
    });
  }

  /// Animated page change, or a jump when the system asks for reduced
  /// motion (page animations cannot run with a zero duration).
  void _animateToPage(int index) {
    final d = Motion.of(context, const Duration(milliseconds: 300));
    if (d == Duration.zero) {
      _pageController.jumpToPage(index);
    } else {
      _pageController.animateToPage(index,
          duration: d, curve: Curves.easeInOut);
    }
  }

  void _showTypographyBottomSheet() {
    AppearanceSettingsSheet.show(context, initialTab: AppearanceTab.typography);
  }

  void _showSelectorBottomSheet(List<BibleBook> allBooks) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: false,
      builder: (context) {
        final loc = ref.read(readLocationProvider);
        return BookChapterSelectorSheet(
          books: allBooks,
          selectedBookAbbrev: loc.bookAbbrev,
          selectedChapter: loc.chapter,
          onSelectionChanged: (abbrev, name, chapter, verse,
              {bool autoClose = true}) {
            final bool changedChapter =
                loc.bookAbbrev != abbrev || loc.chapter != chapter;
            ref.read(readLocationProvider.notifier).updateLocation(
                  bookAbbrev: abbrev,
                  bookName: name,
                  chapter: chapter,
                );
            ref.read(activePlanContextProvider.notifier).setContext(null);
            if (changedChapter) {
              // Chapter changed, list will rebuild automatically
            }
            _clearSelection();
            if (autoClose) {
              Navigator.pop(context);
            }

            if (verse != null) {
              _scrollToVerse(verse, ref.read(readLocationProvider));
            }
          },
        );
      },
    );
  }

  Widget _buildThemedPill(
      {required Widget child,
      required ReadingTokens tokens,
      required VoidCallback onTap,
      String? semanticLabel,
      bool replaceSemantics = false}) {
    final surfaceStyle = ref.watch(surfaceStyleProvider);
    final isEarth = surfaceStyle == SurfaceStyle.flat;
    final opaque = reduceTransparency(context);

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: replaceSemantics,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // 48 dp tall hit area around the 36 dp pill.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
              minWidth: kMinTouchTarget, minHeight: kMinTouchTarget),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.xxl),
                  boxShadow: isEarth
                      ? [
                          BoxShadow(
                            color: context.palette.shadow,
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.xxl),
                  child: Stack(
                    children: [
                      if (!opaque)
                        Positioned.fill(
                          child: BackdropFilter(
                            filter:
                                ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
                            child: const SizedBox.shrink(),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: tokens.readingPaper
                              .withValues(alpha: opaque ? 1.0 : 0.85),
                          borderRadius: BorderRadius.circular(Radii.xxl),
                          border: Border.all(
                            color: tokens.readingBorder.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: child,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSideButton(BuildContext context, ReadingTokens tokens,
      Widget child, VoidCallback onTap,
      {String? semanticLabel, bool replaceSemantics = false}) {
    return _buildThemedPill(
      child: child,
      tokens: tokens,
      onTap: onTap,
      semanticLabel: semanticLabel,
      replaceSemantics: replaceSemantics,
    );
  }

  /// The verse number at the top of the reader's viewport, so the projector
  /// opens where the operator is reading rather than at verse 1.
  int _visibleVerseNumber = 1;

  /// Opens the projector on the chapter being read, at the verse on screen.
  void _openPresenter(
      List<BibleBook> allBooks, String bookName, int chapterNumber) {
    final bookNumber = allBooks.indexWhere((b) => b.name == bookName) + 1;
    if (bookNumber < 1) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PresentScreen(
        bookNumber: bookNumber,
        bookName: bookName,
        chapterNumber: chapterNumber,
        startVerse: _visibleVerseNumber,
      ),
    ));
  }

  Widget _buildTopRow(BuildContext context, WidgetRef ref, ThemeData theme,
      String currentBookName, int currentChapter, List<BibleBook> allBooks) {
    final tokens = theme.extension<ReadingTokens>()!;

    final centerPill = _buildThemedPill(
      tokens: tokens,
      onTap: _isPageSelectionMode
          ? () {}
          : () => _showSelectorBottomSheet(allBooks),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_isPageSelectionMode) ...[
            // Kept inside the pill, before the book name: a separate top-row
            // button would squeeze the centred label on narrow phones, and
            // the pill stays the big book/chapter navigation target.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showAudioBibleSheet(
                context,
                book: currentBookName,
                chapter: currentChapter,
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Semantics(
                  label: context.l10n.audioListen,
                  child: AudioListenIcon(
                    playing:
                        ref.watch(audioBibleProvider.select((s) => s.playing)),
                    color: tokens.readingInk.withValues(alpha: 0.8),
                    size: 17,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 1,
              height: 14,
              color: tokens.readingInk.withValues(alpha: 0.18),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                '${context.bookNameInLocale(currentBookName)} $currentChapter',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.readingInk,
                ),
              ),
            ),
          ),
          if (!_isPageSelectionMode) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: tokens.readingInk.withValues(alpha: 0.7),
            ),
          ],
        ],
      ),
    );

    final leadingButton = _isPageSelectionMode
        ? const SizedBox(width: 48)
        : Consumer(builder: (context, ref, _) {
            final activeTransId = ref.watch(activeTranslationProvider);
            final installed =
                ref.watch(availableTranslationsProvider).value ?? [];
            String activeTransLabel =
                _getTranslationLabel(activeTransId, installed);

            final readingLayout = ref.watch(readSettingsProvider).readingLayout;
            final secondaryTransId = ref.watch(secondaryTranslationProvider);

            if (readingLayout != ReadingLayout.single &&
                readingLayout != ReadingLayout.chips) {
              if (secondaryTransId != null &&
                  secondaryTransId != activeTransId) {
                final secondaryLabel =
                    _getTranslationLabel(secondaryTransId, installed);
                if (secondaryLabel != activeTransLabel) {
                  activeTransLabel = '$activeTransLabel / $secondaryLabel';
                }
              }
            }

            return _buildSideButton(
                context,
                tokens,
                Text(
                  activeTransLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.readingInk,
                  ),
                ), () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useRootNavigator: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => const TranslationPickerSheet(),
              );
            }, semanticLabel: context.l10n.readTranslationTitle);
          });

    // Handing a chapter to a projector is a big-screen job: on a phone this
    // button would squeeze the centred book/chapter pill, so wide windows only.
    final showPresentButton =
        !_isPageSelectionMode && MediaQuery.sizeOf(context).width >= 720;
    final presentButton = showPresentButton
        ? _buildSideButton(
            context,
            tokens,
            Icon(
              Icons.cast_rounded,
              size: 18,
              color: tokens.readingInk.withValues(alpha: 0.85),
            ),
            () => _openPresenter(allBooks, currentBookName, currentChapter),
            semanticLabel: context.l10n.presentOpen,
            replaceSemantics: true)
        : null;

    final trailingButton = _isPageSelectionMode
        ? _buildSideButton(
            context,
            tokens,
            Text(
              context.l10n.commonDone,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.readingInk,
                letterSpacing: -0.5,
              ),
            ),
            _exitPageSelection)
        : _buildSideButton(
            context,
            tokens,
            Text(
              'Aa',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.readingInk,
                letterSpacing: -0.5,
              ),
            ),
            _showTypographyBottomSheet,
            semanticLabel: context.l10n.settingsAppearanceText,
            replaceSemantics: true);

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context)
            .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: leadingButton,
            ),
            Align(
              alignment: Alignment.center,
              child: centerPill,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (presentButton != null) ...[
                    presentButton,
                    const SizedBox(width: 8),
                  ],
                  trailingButton,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final double defaultSlop = mq.gestureSettings.touchSlop ?? kTouchSlop;
    final mqHighSlop = mq.copyWith(
      gestureSettings: DeviceGestureSettings(touchSlop: defaultSlop * 3.0),
    );
    final mqNormalSlop = mq.copyWith(
      gestureSettings: DeviceGestureSettings(touchSlop: defaultSlop),
    );

    final theme = Theme.of(context);
    final appThemeMode = ref.watch(resolvedThemeProvider);
    final typography = ref.watch(typographyProvider);
    // Read is mounted only when it is first opened (lazy tab stack), and it
    // stays active from then on. Do not subscribe to the tab index here: that
    // rebuilt this whole 4k-line screen on every tab switch, which was the
    // main UI spike when leaving or returning to Read. Providers watched below
    // are not high-frequency; the audio follow listener checks the tab itself.
    final isReadTabActive = ref.read(navProvider) == 1;
    ref.listen<int>(navProvider, (prev, next) {
      if (next == 1 && prev != 1) {
        ref.read(streakProvider.notifier).markReadToday();
      }
    });

    if (isReadTabActive) {
      ref.watch(pericopesProvider); // Trigger rebuild on load
      ref.watch(commentaryProvider); // trigger rebuild on state changes
      // Warm the JFB text in the background once the reader is visible. This
      // makes the first commentary sheet open fast and lets definition-only
      // verses show their Word study icon without waiting for a tap.
      if (!_requestedJfbWarmup) {
        _requestedJfbWarmup = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(loadJfbProvider.notifier).open();
        });
      }
    }
    final pericopesNotifier = ref.read(pericopesProvider.notifier);
    final selectedVerses = ref.watch(readSelectionProvider);

    final jfbMarkers = isReadTabActive
        ? ref.watch(jfbMarkersProvider).value ?? const <String>{}
        : const <String>{};
    final Set<String> versesWithCommentary = isReadTabActive
        ? ref.read(commentaryProvider.notifier).versesWithCommentarySet
        : const <String>{};
    final Set<String> versesWithDevotionals = isReadTabActive
        ? ref.read(commentaryProvider.notifier).versesWithDevotionalsSet
        : const <String>{};
    final Set<String> versesWithNotes = isReadTabActive
        ? ref.read(commentaryProvider.notifier).versesWithNotesSet
        : const <String>{};
    final Set<String> chaptersWithCommentary = isReadTabActive
        ? ref.read(commentaryProvider.notifier).chaptersWithCommentarySet
        : const <String>{};

    final bibleState = ref.watch(bibleProvider);
    final isLoading = bibleState.isLoading;
    final allBooks = bibleState.books;

    // Register the trigger for the FAB
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(navMenuTriggerProvider.notifier)
            .set(() => _showSelectorBottomSheet(allBooks));
      }
    });

    final flatChapters = ref.watch(flatChaptersProvider);
    final loc = ref.watch(readLocationProvider);

    if (flatChapters.isNotEmpty) {
      final targetIndex = _pageIndexFor(loc, flatChapters);
      final safeTarget = targetIndex != -1 ? targetIndex : 0;
      if (!_hasInitialJumped) {
        _hasInitialJumped = true;
        _currentPageIndex = safeTarget;
        if (!_pageController.hasClients) {
          _pageController.dispose();
          _pageController = PageController(initialPage: safeTarget);
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _pageController.hasClients) {
              _pageController.jumpToPage(safeTarget);
            }
          });
        }
      }
    }

    ref.listen<ReadLocationState>(readLocationProvider, (previous, next) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _applyLocationRequest(next));
    });

    // Read-along: the narration moves a verse at a time, so the text follows
    // it unless the listener scrolled away.
    ref.listen<({String? book, int? chapter})>(
      audioBibleProvider.select((s) => (book: s.book, chapter: s.chapter)),
      (previous, next) {
        final id = next.book == null ? null : '${next.book}:${next.chapter}';
        if (id == _followedAudioChapterId) return;
        _followedAudioChapterId = id;
        if (!_audioFollowPaused) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _audioFollowPaused) {
            setState(() => _audioFollowPaused = false);
          }
        });
      },
    );

    ref.listen<int?>(
      audioBibleProvider.select((s) => s.currentVerse),
      (previous, next) {
        if (next == null || next == previous) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // Hidden Read must not scroll its pages while narration plays on
          // another tab; the page catches up when the tab is opened again.
          if (mounted && ref.read(navProvider) == 1) _followAudioVerse(next);
        });
      },
    );

    String currentBookName = loc.bookName;
    int currentChapter = loc.chapter;

    if (flatChapters.isNotEmpty &&
        _currentPageIndex >= 0 &&
        _currentPageIndex < flatChapters.length) {
      final fc = flatChapters[_currentPageIndex];
      currentBookName = fc.book.name;
      currentChapter = fc.chapter.number;
    }

    final tokens = theme.extension<ReadingTokens>()!;
    Color getThemeBackgroundColor() {
      return appThemeMode.is3DTheme
          ? appThemeMode.backgroundColor
          : tokens.readingPaper;
    }

    final isAudioPlaying =
        ref.watch(audioBibleProvider.select((s) => s.playing));

    final scripture = Scaffold(
      backgroundColor: getThemeBackgroundColor(),
      body: Stack(
        children: [
          // ── Scripture Content Layer ──────────────────────────────────
          Positioned.fill(
            child: Stack(
              children: [
                // Scripture View
                Positioned.fill(
                  child: isLoading
                      ? const LoadingView()
                      : flatChapters.isEmpty
                          ? Center(
                              child: Text(context.l10n.readPassageNotFound,
                                  style: theme.textTheme.bodyLarge),
                            )
                          : MediaQuery(
                              data: mqHighSlop,
                              child: PageView.builder(
                                allowImplicitScrolling: true,
                                dragStartBehavior: DragStartBehavior.start,
                                physics: _isPageSelectionMode
                                    ? const NeverScrollableScrollPhysics()
                                    : const PageScrollPhysics(),
                                controller: _pageController,
                                itemCount: flatChapters.length,
                                onPageChanged: (pageIndex) {
                                  setState(() {
                                    _currentPageIndex = pageIndex;
                                  });

                                  _pageDebounceTimer?.cancel();
                                  final fc = flatChapters[pageIndex];
                                  final prefs = ref.read(preferencesProvider);
                                  _pendingPageSave = (disposing) {
                                    if (disposing) {
                                      prefs.saveLastReadLocation(
                                        bookAbbrev: fc.book.abbreviation,
                                        bookName: fc.book.name,
                                        chapter: fc.chapter.number,
                                        verseIndex:
                                            prefs.getChapterScrollPosition(
                                                    fc.book.abbreviation,
                                                    fc.chapter.number) ??
                                                0,
                                      );
                                      return;
                                    }
                                    final currentLoc =
                                        ref.read(readLocationProvider);
                                    if ((currentLoc.bookAbbrev.toLowerCase() !=
                                                fc.book.abbreviation
                                                    .toLowerCase() &&
                                            currentLoc.bookName.toLowerCase() !=
                                                fc.book.name.toLowerCase()) ||
                                        currentLoc.chapter !=
                                            fc.chapter.number) {
                                      ref
                                          .read(readLocationProvider.notifier)
                                          .updateLocation(
                                            bookAbbrev: fc.book.abbreviation,
                                            bookName: fc.book.name,
                                            chapter: fc.chapter.number,
                                          );
                                    }
                                  };
                                  _pageDebounceTimer = Timer(
                                      const Duration(milliseconds: 120), () {
                                    final fn = _pendingPageSave;
                                    _pendingPageSave = null;
                                    fn?.call(false);
                                  });
                                  _clearSelection();
                                },
                                itemBuilder: (context, pageIndex) {
                                  final fc = flatChapters[pageIndex];

                                  final controller =
                                      _itemScrollControllers.putIfAbsent(
                                          pageIndex, ItemScrollController.new);
                                  final positionsListener =
                                      _itemPositionsListeners
                                          .putIfAbsent(pageIndex, () {
                                    final listener =
                                        ItemPositionsListener.create();
                                    listener.itemPositions.addListener(() {
                                      if (!mounted ||
                                          pageIndex != _currentPageIndex) {
                                        return;
                                      }
                                      final positions =
                                          listener.itemPositions.value;
                                      if (positions.isNotEmpty) {
                                        final activeTrans =
                                            ref.read(activeTranslationProvider);
                                        final currentVerses = activeTrans ==
                                                'kjv'
                                            ? fc.chapter.verses
                                            : ref
                                                    .read(
                                                        translationChapterProvider((
                                                      translationId:
                                                          activeTrans,
                                                      bookNumber: fc.bookNumber,
                                                      chapterNumber:
                                                          fc.chapter.number,
                                                    )))
                                                    .value ??
                                                fc.chapter.verses;

                                        final firstVisible = positions
                                            .where(
                                                (p) => p.itemTrailingEdge > 0)
                                            .reduce((min, p) =>
                                                p.itemLeadingEdge <
                                                        min.itemLeadingEdge
                                                    ? p
                                                    : min);
                                        if (firstVisible.index <
                                            currentVerses.length) {
                                          _scrollDebounceTimer?.cancel();
                                          _visitTimer?.cancel();
                                          final visibleIdx = firstVisible.index;
                                          _visibleVerseNumber =
                                              currentVerses[visibleIdx].number;
                                          final currentBookName = fc.book.name;
                                          final currentChapter =
                                              fc.chapter.number;
                                          final currentAbbrev =
                                              fc.book.abbreviation;
                                          final prefs =
                                              ref.read(preferencesProvider);
                                          _pendingScrollSave = () {
                                            if (pageIndex ==
                                                _currentPageIndex) {
                                              prefs.saveLastReadLocation(
                                                bookAbbrev: currentAbbrev,
                                                bookName: currentBookName,
                                                chapter: currentChapter,
                                                verseIndex: visibleIdx,
                                              );
                                            }
                                            prefs.saveChapterScrollPosition(
                                              currentAbbrev,
                                              currentChapter,
                                              visibleIdx,
                                            );
                                          };
                                          _scrollDebounceTimer = Timer(
                                              const Duration(milliseconds: 500),
                                              () {
                                            final fn = _pendingScrollSave;
                                            _pendingScrollSave = null;
                                            fn?.call();
                                          });
                                          _visitTimer = Timer(
                                              const Duration(seconds: 4), () {
                                            if (!mounted) return;
                                            ref
                                                .read(mostReadProvider.notifier)
                                                .incrementVisit(
                                                  fc.book.abbreviation,
                                                  fc.book.name,
                                                  fc.chapter.number,
                                                  currentVerses[
                                                          firstVisible.index]
                                                      .number,
                                                );
                                          });
                                        }
                                      }
                                    });
                                    return listener;
                                  });

                                  return _ReaderChapter(
                                    onDispose: () {
                                      _itemScrollControllers.remove(pageIndex);
                                      _itemPositionsListeners.remove(pageIndex);
                                    },
                                    builder: (context, ref) {
                                      final activeTrans =
                                          ref.watch(activeTranslationProvider);
                                      final secondaryTrans = ref
                                          .watch(secondaryTranslationProvider);
                                      final bookNum = fc.bookNumber;
                                      final readSettings =
                                          ref.watch(readSettingsProvider);
                                      final readingLayout =
                                          readSettings.readingLayout;
                                      final strongsChapter = readSettings
                                              .showStrongsNumbers
                                          ? ref
                                                  .watch(
                                                      strongsChapterProvider((
                                                    bookNumber: bookNum,
                                                    chapterNumber:
                                                        fc.chapter.number,
                                                  )))
                                                  .value ??
                                              const <int, String>{}
                                          : const <int, String>{};
                                      List<BibleVerse>? versesFor(
                                          String translationId) {
                                        if (translationId == 'kjv') {
                                          return fc.chapter.verses;
                                        }
                                        return ref
                                            .watch(translationChapterProvider((
                                              translationId: translationId,
                                              bookNumber: bookNum,
                                              chapterNumber: fc.chapter.number,
                                            )))
                                            .value;
                                      }

                                      final verses = versesFor(activeTrans) ??
                                          fc.chapter.verses;
                                      final secondaryVerses =
                                          secondaryTrans != null &&
                                                  readingLayout !=
                                                      ReadingLayout.single
                                              ? versesFor(secondaryTrans)
                                              : null;

                                      final secondaryVerseMap =
                                          <int, BibleVerse>{};
                                      if (secondaryVerses != null) {
                                        for (final v in secondaryVerses) {
                                          secondaryVerseMap[v.number] = v;
                                        }
                                      }

                                      final availableTrans = ref
                                              .watch(
                                                  availableTranslationsProvider)
                                              .value ??
                                          [];
                                      final transInfo =
                                          availableTrans.firstWhere(
                                              (t) =>
                                                  t.translationId ==
                                                  activeTrans,
                                              orElse: () => availableTrans
                                                      .isNotEmpty
                                                  ? availableTrans.first
                                                  : TranslationInfo(
                                                      translationId: 'kjv',
                                                      languageCode: 'en',
                                                      languageName: 'English',
                                                      translationName:
                                                          'King James Version',
                                                      abbreviation: 'KJV',
                                                      license: 'Public Domain',
                                                      isComplete: true,
                                                    ));
                                      final isRtl = ['ar', 'he', 'fa', 'ur']
                                          .contains(transInfo.languageCode);

                                      final chapterDictMap = isReadTabActive
                                          ? ref.watch(
                                              chapterUnderlineMapProvider(
                                              ChapterUnderlineArgs(
                                                bookNumber: bookNum,
                                                chapterNumber:
                                                    fc.chapter.number,
                                                verses: verses,
                                                isEnglish:
                                                    transInfo.languageCode ==
                                                        'en',
                                                translationId:
                                                    transInfo.translationId,
                                              ),
                                            ))
                                          : const <int, Set<int>>{};
                                      final chapterPericopes = pericopesNotifier
                                          .getPericopesForChapter(
                                        fc.book.name,
                                        fc.chapter.number,
                                        translationId: activeTrans,
                                      );

                                      return MediaQuery(
                                        data: mqNormalSlop,
                                        child: RepaintBoundary(
                                          child: GestureDetector(
                                            onTap: _isPageSelectionMode
                                                ? null
                                                : () {
                                                    if (selectedVerses
                                                        .isNotEmpty) {
                                                      _clearSelection();
                                                    } else {
                                                      final mode = ref
                                                          .read(
                                                              readSettingsProvider)
                                                          .readingViewMode;
                                                      if (mode ==
                                                              ReadingViewMode
                                                                  .full ||
                                                          mode ==
                                                              ReadingViewMode
                                                                  .partial) {
                                                        ref
                                                            .read(
                                                                chromeHiddenProvider
                                                                    .notifier)
                                                            .toggle();
                                                      }
                                                    }
                                                  },
                                            behavior:
                                                HitTestBehavior.translucent,
                                            child: NotificationListener<
                                                ScrollNotification>(
                                              onNotification: (notification) {
                                                _noteManualScroll(notification);
                                                if (notification
                                                        is ScrollStartNotification ||
                                                    notification
                                                        is ScrollUpdateNotification) {
                                                  if (!_isScrolling.value) {
                                                    _isScrolling.value = true;
                                                  }
                                                  _scrollEndTimer?.cancel();
                                                } else if (notification
                                                    is ScrollEndNotification) {
                                                  _scrollEndTimer?.cancel();
                                                  _scrollEndTimer = Timer(
                                                      const Duration(
                                                          milliseconds: 150),
                                                      () {
                                                    if (mounted) {
                                                      _isScrolling.value =
                                                          false;
                                                    }
                                                  });
                                                }

                                                // ── Deliberate-drag gate for navigation ──
                                                if (_isPageSelectionMode) {
                                                  return false;
                                                }

                                                if (notification
                                                    is UserScrollNotification) {
                                                  if (notification
                                                          .metrics.axis !=
                                                      Axis.vertical) {
                                                    return false;
                                                  }
                                                  final mode = ref
                                                      .read(
                                                          readSettingsProvider)
                                                      .readingViewMode;
                                                  final isImmersive = mode ==
                                                          ReadingViewMode
                                                              .full ||
                                                      mode ==
                                                          ReadingViewMode
                                                              .partial;
                                                  if (isImmersive && mounted) {
                                                    if (notification
                                                            .direction !=
                                                        ScrollDirection.idle) {
                                                      ref
                                                          .read(
                                                              chromeHiddenProvider
                                                                  .notifier)
                                                          .set(true);
                                                    }
                                                  }
                                                } else if (notification
                                                    is ScrollEndNotification) {
                                                  // No longer need to cancel timers
                                                }
                                                return false;
                                              },
                                              child:
                                                  Builder(builder: (context) {
                                                return Directionality(
                                                  textDirection: isRtl
                                                      ? TextDirection.rtl
                                                      : TextDirection.ltr,
                                                  child: Center(
                                                    child: ConstrainedBox(
                                                      constraints:
                                                          const BoxConstraints(
                                                              maxWidth: 800),
                                                      child: Builder(
                                                          builder: (context) {
                                                        final double
                                                            chromeScale =
                                                            MediaQuery
                                                                    .textScalerOf(
                                                                        context)
                                                                .clamp(
                                                                    minScaleFactor:
                                                                        1.0,
                                                                    maxScaleFactor:
                                                                        1.3)
                                                                .scale(1.0);
                                                        final double
                                                            dynamicTopBarHeight =
                                                            48.0 * chromeScale;
                                                        final double
                                                            dynamicBottomDockHeight =
                                                            kBottomDockHeight *
                                                                chromeScale;

                                                        final listPadding = EdgeInsets.only(
                                                            top: MediaQuery.viewPaddingOf(context).top +
                                                                dynamicTopBarHeight +
                                                                32.0,
                                                            left: math.max(
                                                                MediaQuery.viewPaddingOf(context)
                                                                    .left,
                                                                MediaQuery.sizeOf(context).width *
                                                                    (typography.marginPercent /
                                                                        100.0)),
                                                            right: math.max(
                                                                MediaQuery.viewPaddingOf(context)
                                                                    .right,
                                                                MediaQuery.sizeOf(context).width *
                                                                    (typography.marginPercent /
                                                                        100.0)),
                                                            bottom: MediaQuery.viewPaddingOf(context)
                                                                    .bottom +
                                                                dynamicBottomDockHeight +
                                                                kBottomDockInset +
                                                                24.0);

                                                        final commentaryNotifier =
                                                            ref.read(
                                                                commentaryProvider
                                                                    .notifier);
                                                        final proseCommentaryVerses =
                                                            commentaryNotifier
                                                                .versesWithProseCommentaryInChapter(
                                                                    fc.book
                                                                        .name,
                                                                    fc.chapter
                                                                        .number);
                                                        final wordStudyVerses =
                                                            commentaryNotifier
                                                                .versesWithWordStudyInChapter(
                                                                    fc.book
                                                                        .name,
                                                                    fc.chapter
                                                                        .number);

                                                        Widget buildVerseItem(
                                                            BuildContext
                                                                context,
                                                            int index) {
                                                          if (index ==
                                                              verses.length) {
                                                            final bool
                                                                hasChapterCommentary =
                                                                chaptersWithCommentary
                                                                        .contains(
                                                                            '${fc.book.name}|${fc.chapter.number}') ||
                                                                    jfbMarkers
                                                                        .contains(
                                                                            '${fc.book.name}|${fc.chapter.number}');
                                                            return _buildEndOfChapterBlock(
                                                                fc,
                                                                pageIndex,
                                                                theme,
                                                                hasChapterCommentary);
                                                          }
                                                          final verse =
                                                              verses[index];
                                                          final isSelected =
                                                              selectedVerses
                                                                  .contains(verse
                                                                      .number);
                                                          final isSelectionMode =
                                                              selectedVerses
                                                                  .isNotEmpty;

                                                          PericopeEntry?
                                                              pericopeHeading;
                                                          for (final p
                                                              in chapterPericopes) {
                                                            if (p.startVerse ==
                                                                verse.number) {
                                                              pericopeHeading =
                                                                  p;
                                                              break;
                                                            }
                                                          }

                                                          final finalHeadingText =
                                                              pericopeHeading
                                                                  ?.title;
                                                          final hasChapterCommentary =
                                                              chaptersWithCommentary
                                                                      .contains(
                                                                          '${fc.book.name}|${fc.chapter.number}') ||
                                                                  jfbMarkers
                                                                      .contains(
                                                                          '${fc.book.name}|${fc.chapter.number}');

                                                          return Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .stretch,
                                                            children: [
                                                              if (finalHeadingText !=
                                                                      null &&
                                                                  finalHeadingText
                                                                      .isNotEmpty) ...[
                                                                Padding(
                                                                  padding:
                                                                      const EdgeInsets
                                                                          .only(
                                                                    top: 16.0,
                                                                    bottom: 8.0,
                                                                    left: 15.0,
                                                                    right: 12.0,
                                                                  ),
                                                                  child:
                                                                      Semantics(
                                                                    button:
                                                                        hasChapterCommentary,
                                                                    label:
                                                                        '$finalHeadingText. ${context.l10n.readChapterCommentary}',
                                                                    child:
                                                                        InkWell(
                                                                      onTap: hasChapterCommentary
                                                                          ? () => showCommentaryBottomSheet(
                                                                                context,
                                                                                book: fc.book.name,
                                                                                chapter: fc.chapter.number,
                                                                                verse: null,
                                                                                chapterOnly: true,
                                                                              )
                                                                          : null,
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              Radii.sm),
                                                                      child:
                                                                          Padding(
                                                                        padding: const EdgeInsets
                                                                            .symmetric(
                                                                            vertical:
                                                                                4),
                                                                        child:
                                                                            Text(
                                                                          finalHeadingText,
                                                                          style: theme
                                                                              .textTheme
                                                                              .titleSmall
                                                                              ?.copyWith(
                                                                            color:
                                                                                theme.primaryColor,
                                                                            fontSize:
                                                                                typography.fontSize * 1.05,
                                                                            fontFamily:
                                                                                typography.fontFamily,
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            fontStyle:
                                                                                FontStyle.italic,
                                                                            letterSpacing:
                                                                                0.1,
                                                                          ),
                                                                          textAlign:
                                                                              TextAlign.left,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                              // Check for commentary
                                                              AnimatedOpacity(
                                                                duration: Motion.of(
                                                                    context,
                                                                    const Duration(
                                                                        milliseconds:
                                                                            250)),
                                                                opacity:
                                                                    (isSelectionMode &&
                                                                            !isSelected)
                                                                        ? 0.85
                                                                        : 1.0,
                                                                alwaysIncludeSemantics:
                                                                    true,
                                                                child: Consumer(
                                                                    builder:
                                                                        (context,
                                                                            itemRef,
                                                                            _) {
                                                                  final verseKey =
                                                                      '${fc.book.name}|${fc.chapter.number}|${verse.number}';
                                                                  final bool
                                                                      hasProseCommentary =
                                                                      proseCommentaryVerses
                                                                          .contains(
                                                                              verse.number);
                                                                  final bool
                                                                      hasWordStudy =
                                                                      wordStudyVerses
                                                                          .contains(
                                                                              verse.number);
                                                                  final bool hasCommentary = versesWithCommentary
                                                                          .contains(
                                                                              verseKey) ||
                                                                      jfbMarkers
                                                                          .contains(
                                                                              verseKey) ||
                                                                      hasProseCommentary ||
                                                                      hasWordStudy;
                                                                  final bool
                                                                      wordStudyOnly =
                                                                      !hasProseCommentary &&
                                                                          hasWordStudy;
                                                                  final bool
                                                                      hasDevotional =
                                                                      versesWithDevotionals
                                                                          .contains(
                                                                              verseKey);
                                                                  final bool
                                                                      hasStudyNote =
                                                                      versesWithNotes
                                                                          .contains(
                                                                              verseKey);

                                                                  final highlights =
                                                                      itemRef.watch(
                                                                          highlightsProvider);
                                                                  final bookmarks =
                                                                      itemRef.watch(
                                                                          bookmarksProvider);
                                                                  final refStr = generateVerseKey(
                                                                      fc.book
                                                                          .abbreviation,
                                                                      fc.chapter
                                                                          .number,
                                                                      verse
                                                                          .number);
                                                                  final isBookmarked =
                                                                      bookmarks
                                                                          .contains(
                                                                              refStr);
                                                                  final savedColorIndex =
                                                                      highlights[
                                                                          refStr];
                                                                  Color?
                                                                      highlightColor;
                                                                  if (savedColorIndex !=
                                                                          null &&
                                                                      savedColorIndex >=
                                                                          0 &&
                                                                      savedColorIndex <
                                                                          highlightPalette
                                                                              .length) {
                                                                    highlightColor = AppColors.getRenderedHighlightColor(
                                                                        highlightPalette[
                                                                            savedColorIndex],
                                                                        theme
                                                                            .brightness,
                                                                        theme
                                                                            .scaffoldBackgroundColor);
                                                                  }

                                                                  final verseWidget =
                                                                      _buildReadingLayoutVerse(
                                                                    context,
                                                                    ref,
                                                                    verse,
                                                                    secondaryVerseMap[
                                                                        verse
                                                                            .number],
                                                                    allBooks.indexOf(
                                                                            fc.book) +
                                                                        1,
                                                                    fc.chapter
                                                                        .number,
                                                                    readSettings
                                                                        .readingLayout,
                                                                    theme,
                                                                    typography,
                                                                    appThemeMode,
                                                                    strongsChapter:
                                                                        strongsChapter,
                                                                    hasCommentary:
                                                                        hasCommentary,
                                                                    wordStudyOnly:
                                                                        wordStudyOnly,
                                                                    hasDevotional:
                                                                        hasDevotional,
                                                                    hasStudyNote:
                                                                        hasStudyNote,
                                                                    onCommentaryTap: () => _showCommentaryBottomSheet(
                                                                        verse
                                                                            .number,
                                                                        verse
                                                                            .text,
                                                                        initialTab: wordStudyOnly
                                                                            ? StudySheetTab.wordStudy
                                                                            : StudySheetTab.commentary),
                                                                    onDevotionalTap:
                                                                        () async {
                                                                      unawaited(
                                                                          HapticFeedback
                                                                              .selectionClick());
                                                                      final refStr =
                                                                          '${fc.book.name} ${fc.chapter.number}:${verse.number}';
                                                                      final service =
                                                                          ref.read(
                                                                              devotionalServiceProvider);
                                                                      await service
                                                                          .loadAllStoryRefs();
                                                                      final story =
                                                                          service
                                                                              .storyByKeyVerse[refStr];
                                                                      if (story !=
                                                                              null &&
                                                                          context
                                                                              .mounted) {
                                                                        unawaited(
                                                                            Navigator.of(context).push(MaterialPageRoute<void>(
                                                                          builder: (_) =>
                                                                              BibleStoryReaderScreen(initialStory: story),
                                                                        )));
                                                                      } else {
                                                                        _showCommentaryBottomSheet(
                                                                            verse.number,
                                                                            verse.text);
                                                                      }
                                                                    },
                                                                    onStudyNoteTap: () => _showCommentaryBottomSheet(
                                                                        verse
                                                                            .number,
                                                                        verse
                                                                            .text),
                                                                    isBookmarked:
                                                                        isBookmarked,
                                                                    isSelectionMode:
                                                                        _isPageSelectionMode,
                                                                    dictTokens:
                                                                        chapterDictMap[
                                                                            verse.number],
                                                                    onDictTap: _isPageSelectionMode
                                                                        ? null
                                                                        : (word) => _showDictionaryPopover(
                                                                            word,
                                                                            verseNumber:
                                                                                verse.number),
                                                                  );

                                                                  // Long-press menu as a screen reader action
                                                                  // (VoiceOver has no long-press gesture).
                                                                  return Semantics(
                                                                    selected:
                                                                        isSelected,
                                                                    customSemanticsActions:
                                                                        _isPageSelectionMode
                                                                            ? null
                                                                            : {
                                                                                CustomSemanticsAction(label: context.l10n.readVerseActions): () => _handleVerseLongPress(
                                                                                      null,
                                                                                      verse.number,
                                                                                      fc.book.name,
                                                                                      fc.chapter.number,
                                                                                      allBooks.indexOf(fc.book) + 1,
                                                                                    ),
                                                                              },
                                                                    child:
                                                                        GestureDetector(
                                                                      behavior:
                                                                          HitTestBehavior
                                                                              .opaque,
                                                                      onDoubleTap: _isPageSelectionMode
                                                                          ? null
                                                                          : () {
                                                                              HapticFeedback.lightImpact();
                                                                              VerseActionLogic.handleBookmark(context, theme, ref, fc.book.name, fc.chapter.number, [
                                                                                verse.number
                                                                              ]);
                                                                            },
                                                                      onTap: _isPageSelectionMode
                                                                          ? null
                                                                          : () {
                                                                              if (ref.read(chromeHiddenProvider)) {
                                                                                ref.read(chromeHiddenProvider.notifier).set(false);
                                                                              } else {
                                                                                _toggleVerseSelection(verse.number);
                                                                              }
                                                                            },
                                                                      onLongPressStart: _isPageSelectionMode
                                                                          ? null
                                                                          : (d) =>
                                                                              _pendingLongPressPosition = d.globalPosition,
                                                                      onLongPress: _isPageSelectionMode
                                                                          ? null
                                                                          : () => _handleVerseLongPress(
                                                                                _pendingLongPressPosition,
                                                                                verse.number,
                                                                                fc.book.name,
                                                                                fc.chapter.number,
                                                                                allBooks.indexOf(fc.book) + 1,
                                                                              ),
                                                                      child:
                                                                          Stack(
                                                                        children: [
                                                                          AnimatedContainer(
                                                                            duration:
                                                                                Motion.of(context, Motion.normal),
                                                                            clipBehavior:
                                                                                Clip.antiAlias,
                                                                            padding: const EdgeInsets.only(
                                                                                top: 6.0,
                                                                                bottom: 6.0,
                                                                                left: 12.0,
                                                                                right: 12.0),
                                                                            decoration:
                                                                                BoxDecoration(
                                                                              color: isSelected ? (highlightColor != null ? highlightColor.withValues(alpha: 0.35) : theme.primaryColor.withValues(alpha: 0.15)) : (_navigatedVerseIndex == index ? theme.primaryColor.withValues(alpha: 0.22) : (highlightColor != null ? highlightColor.withValues(alpha: 0.35) : Colors.transparent)),
                                                                              borderRadius: BorderRadius.circular(Radii.md),
                                                                              border: (isSelected || _navigatedVerseIndex == index) ? Border.all(color: theme.primaryColor.withValues(alpha: 0.5), width: 1.5) : Border.all(color: Colors.transparent, width: 1.5),
                                                                            ),
                                                                            child:
                                                                                verseWidget,
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  );
                                                                }),
                                                              ),
                                                            ],
                                                          );
                                                        } // end buildVerseItem

                                                        final ScrollPhysics
                                                            basePhysics =
                                                            const AlwaysScrollableScrollPhysics();

                                                        Widget listWidget;
                                                        if (_isPageSelectionMode) {
                                                          final selectionKeys =
                                                              _selectionKeysFor(
                                                                  pageIndex,
                                                                  verses.length +
                                                                      1);

                                                          // Axis-lock: freeze the vertical list while PageView swipes horizontally
                                                          listWidget =
                                                              SingleChildScrollView(
                                                            padding:
                                                                listPadding,
                                                            dragStartBehavior:
                                                                DragStartBehavior
                                                                    .down,
                                                            physics:
                                                                basePhysics,
                                                            child:
                                                                SelectionArea(
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .stretch,
                                                                children: List
                                                                    .generate(
                                                                        verses.length +
                                                                            1,
                                                                        (index) {
                                                                  return KeyedSubtree(
                                                                    key: selectionKeys[
                                                                        index],
                                                                    child: Builder(
                                                                        builder: (ctx) => buildVerseItem(
                                                                            ctx,
                                                                            index)),
                                                                  );
                                                                }),
                                                              ),
                                                            ),
                                                          );
                                                        } else {
                                                          // Axis-lock: freeze the vertical list while PageView swipes horizontally
                                                          listWidget =
                                                              ScrollablePositionedList
                                                                  .builder(
                                                            itemScrollController:
                                                                controller,
                                                            itemPositionsListener:
                                                                positionsListener,
                                                            initialScrollIndex: (pageIndex ==
                                                                        _currentPageIndex
                                                                    ? _navigatedVerseIndex
                                                                    : null) ??
                                                                ref
                                                                    .read(
                                                                        preferencesProvider)
                                                                    .getChapterScrollPosition(
                                                                        fc.book
                                                                            .abbreviation,
                                                                        fc.chapter
                                                                            .number) ??
                                                                0,
                                                            padding:
                                                                listPadding,
                                                            itemCount:
                                                                verses.length +
                                                                    1,
                                                            itemBuilder:
                                                                buildVerseItem,
                                                            physics:
                                                                basePhysics,
                                                          );
                                                        }
                                                        return listWidget;
                                                      }), // end Builder
                                                    ), // end ConstrainedBox
                                                  ), // end Center
                                                ); // end Directionality
                                              }), // end outer Builder
                                            ), // end NotificationListener
                                          ), // end GestureDetector
                                        ), // end RepaintBoundary
                                      ); // end MediaQuery
                                    }, // end Consumer's builder
                                  );
                                },
                              ),
                            ),
                ),
                // Top scrim: scrolled text fades out under the status bar and
                // the floating top pills so words never collide with the
                // clock or the pill labels.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Builder(builder: (context) {
                      final isHidden = ref.watch(chromeHiddenProvider);
                      final mode =
                          ref.watch(readSettingsProvider).readingViewMode;
                      final hideTopNav =
                          isHidden && mode == ReadingViewMode.full;
                      final paper = getThemeBackgroundColor();
                      return AnimatedOpacity(
                        key: const ValueKey('readerTopScrim'),
                        duration: Motion.of(
                            context, const Duration(milliseconds: 300)),
                        opacity: hideTopNav ? 0.0 : 1.0,
                        child: Container(
                          height: MediaQuery.paddingOf(context).top +
                              8.0 +
                              48.0 +
                              24.0,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                paper,
                                paper,
                                paper.withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.62, 1.0],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                // Top Navigation Bar Layer (Floating pills over the scrim)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Builder(builder: (context) {
                    final isHidden = ref.watch(chromeHiddenProvider);
                    final mode =
                        ref.watch(readSettingsProvider).readingViewMode;
                    final hideTopNav = isHidden && mode == ReadingViewMode.full;
                    return AnimatedSlide(
                      duration:
                          Motion.of(context, const Duration(milliseconds: 300)),
                      curve: Curves.easeOutCubic,
                      offset: hideTopNav ? const Offset(0, -1.0) : Offset.zero,
                      child: AnimatedOpacity(
                        duration: Motion.of(
                            context, const Duration(milliseconds: 300)),
                        opacity: hideTopNav ? 0.0 : 1.0,
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: MediaQuery.of(context).padding.top + 8.0,
                            left: 24.0,
                            right: 24.0,
                          ),
                          child: _buildTopRow(
                            context,
                            ref,
                            theme,
                            currentBookName,
                            currentChapter,
                            allBooks,
                          ),
                        ),
                      ),
                    );
                  }),
                ),

                // ── Back to the narrated verse ────────────────────────
                if (_audioFollowPaused && isAudioPlaying)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: kBottomDockHeight + kBottomDockInset + 24,
                    child: Center(
                      child: _buildBackToVersePill(context, theme),
                    ),
                  ),

                // ── Hints UI ──────────────────────────────────────────────────
                if (_currentHintMessage != null)
                  Positioned.fill(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: AnimatedOpacity(
                          opacity: _currentHintMessage != null ? 1.0 : 0.0,
                          duration: Motion.of(
                              context, const Duration(milliseconds: 300)),
                          alwaysIncludeSemantics: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(Radii.md),
                              boxShadow: [
                                BoxShadow(
                                  color: context.palette.shadow,
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.lightbulb_rounded,
                                    color: AppColors.goldAccent, size: 18),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _currentHintMessage!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: context.l10n.commonClose,
                                  icon: Icon(Icons.close_rounded,
                                      size: 16,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6)),
                                  onPressed: _dismissHint,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_isPageSelectionMode)
                  Positioned(
                    left: 0,
                    right: 0,
                    // Near the bottom so it never covers the middle verses.
                    bottom: MediaQuery.paddingOf(context).bottom + 28,
                    child: Center(
                      child: FilledButton.icon(
                        onPressed: _exitPageSelection,
                        icon: const Icon(Icons.check, size: 20),
                        label: Text(context.l10n.commonDone),
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.primaryColor,
                          foregroundColor: theme.colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Radii.xxxl),
                          ),
                          elevation: 8,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    final study = _sideStudy;
    final reference = _sideReference;
    final passage = reference == null ? null : PassageRef.parse(reference);
    return Row(children: [
      Expanded(child: scripture),
      if (study != null && MediaQuery.sizeOf(context).width >= 900) ...[
        const VerticalDivider(width: 1),
        SizedBox(
          width: 380,
          child: SafeArea(
              child: Column(children: [
            Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: context.l10n.commonClose,
                  onPressed: () => setState(() {
                    _sideStudy = null;
                    _sideReference = null;
                  }),
                  icon: const Icon(Icons.close),
                )),
            Expanded(
                child: VerseLinkScope(
              onOpen: (reference) => setState(() => _sideReference = reference),
              child: Stack(fit: StackFit.expand, children: [
                Offstage(
                    offstage: passage != null,
                    child: CommentaryView(
                      key: ValueKey((
                        study.book,
                        study.chapter,
                        study.verse,
                        study.initialTab
                      )),
                      book: study.book,
                      chapter: study.chapter,
                      verse: study.verse,
                      verseText: study.text,
                      initialTab: study.initialTab,
                      isCompact: true,
                    )),
                if (passage != null)
                  VersePreviewModal(
                    reference: reference!,
                    bookName: passage.bookName,
                    chapter: passage.chapter,
                    startVerse: passage.startVerse,
                    endVerse: passage.endVerse,
                    endChapter: passage.endChapter,
                    wholeChapter: passage.wholeChapter,
                    moreVerses: passage.moreVerses,
                    onClose: () => setState(() => _sideReference = null),
                  ),
              ]),
            )),
          ])),
        ),
      ],
    ]);
  }

  ({
    String book,
    int chapter,
    int verse,
    String text,
    StudySheetTab initialTab
  })? _sideStudy;
  String? _sideReference;

  void _showCommentaryBottomSheet(int verseNumber, String verseText,
      {StudySheetTab initialTab = StudySheetTab.commentary}) {
    if (!mounted) return;
    final loc = ref.read(readLocationProvider);
    if (MediaQuery.sizeOf(context).width >= 900) {
      setState(() {
        _sideReference = null;
        _sideStudy = (
          book: loc.bookName,
          chapter: loc.chapter,
          verse: verseNumber,
          text: verseText,
          initialTab: initialTab
        );
      });
      return;
    }
    showCommentaryBottomSheet(
      context,
      book: loc.bookName,
      chapter: loc.chapter,
      verse: verseNumber,
      verseText: verseText,
      initialTab: initialTab,
    );
  }

  Widget _buildReadingLayoutVerse(
      BuildContext context,
      WidgetRef ref,
      BibleVerse primaryVerse,
      BibleVerse? secondaryVerse,
      int bookNumber,
      int chapterNumber,
      ReadingLayout layout,
      ThemeData theme,
      TypographyState typography,
      AppThemeMode appThemeMode,
      {Map<int, String> strongsChapter = const {},
      bool hasCommentary = false,
      bool wordStudyOnly = false,
      bool hasDevotional = false,
      bool hasStudyNote = false,
      VoidCallback? onCommentaryTap,
      VoidCallback? onDevotionalTap,
      VoidCallback? onStudyNoteTap,
      bool isBookmarked = false,
      bool isSelectionMode = false,
      Set<int>? dictTokens,
      void Function(String word)? onDictTap}) {
    final activeTrans = ref.read(activeTranslationProvider);
    final secondaryTrans = ref.read(secondaryTranslationProvider);
    final showStrongs =
        ref.watch(readSettingsProvider.select((s) => s.showStrongsNumbers));
    final strongsStyle =
        ref.watch(readSettingsProvider.select((s) => s.strongsIndicatorStyle));
    BibleVerse displayVerse(BibleVerse verse, String? translationId) {
      if (showStrongs &&
          translationId == 'kjv' &&
          strongsChapter[verse.number] != null) {
        return BibleVerse(
          number: verse.number,
          text: strongsChapter[verse.number]!,
        );
      }
      return verse;
    }

    final primary = _buildNormalVerse(
      context,
      displayVerse(primaryVerse, activeTrans),
      theme,
      typography,
      appThemeMode,
      hasCommentary: hasCommentary,
      wordStudyOnly: wordStudyOnly,
      hasDevotional: hasDevotional,
      hasStudyNote: hasStudyNote,
      onCommentaryTap: onCommentaryTap,
      onDevotionalTap: onDevotionalTap,
      onStudyNoteTap: onStudyNoteTap,
      isBookmarked: isBookmarked,
      isSelectionMode: isSelectionMode,
      translationId: activeTrans,
      bookNumber: bookNumber,
      chapterNumber: chapterNumber,
      showStrongsNumbers: showStrongs,
      strongsIndicatorStyle: strongsStyle,
      dictTokens: dictTokens,
      onDictTap: onDictTap,
    );

    if (secondaryVerse == null || layout == ReadingLayout.single) {
      return primary;
    }

    if (layout == ReadingLayout.interleaved) {
      final tokens = theme.extension<ReadingTokens>();
      final secondaryColor = tokens?.readingInk.withValues(alpha: 0.65) ??
          theme.colorScheme.onSurface.withValues(alpha: 0.65);

      final secondaryTypography = typography.copyWith(
        fontSize: typography.fontSize * 0.95,
      );

      final secondary = _buildNormalVerse(
        context,
        displayVerse(secondaryVerse, secondaryTrans),
        theme,
        secondaryTypography,
        appThemeMode,
        hasCommentary: false,
        isBookmarked: false,
        overrideColor: secondaryColor,
        hideVerseNumber: true,
        isSelectionMode: isSelectionMode,
        translationId: secondaryTrans,
        bookNumber: bookNumber,
        chapterNumber: chapterNumber,
        showStrongsNumbers: showStrongs,
        strongsIndicatorStyle: strongsStyle,
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          primary,
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                secondary,
              ],
            ),
          ),
        ],
      );
    }

    if (layout == ReadingLayout.sideBySide) {
      final tokens = theme.extension<ReadingTokens>();
      final secondaryColor = tokens?.readingInk.withValues(alpha: 0.75) ??
          theme.colorScheme.onSurface.withValues(alpha: 0.75);

      final secondaryTypography = typography.copyWith(
        fontSize: typography.fontSize * 0.95,
      );

      final secondary = _buildNormalVerse(
        context,
        displayVerse(secondaryVerse, secondaryTrans),
        theme,
        secondaryTypography,
        appThemeMode,
        hasCommentary: false,
        isBookmarked: false,
        overrideColor: secondaryColor,
        hideVerseNumber: true,
        isSelectionMode: isSelectionMode,
        translationId: secondaryTrans,
        bookNumber: bookNumber,
        chapterNumber: chapterNumber,
        showStrongsNumbers: showStrongs,
        strongsIndicatorStyle: strongsStyle,
      );

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: primary),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                secondary,
              ],
            ),
          ),
        ],
      );
    }

    if (layout == ReadingLayout.chips) {
      final expandedChipsMap = ref.watch(expandedChipsProvider);
      final activeChipId = expandedChipsMap[primaryVerse.number];

      final tokens = theme.extension<ReadingTokens>();
      final secondaryColor = tokens?.readingInk.withValues(alpha: 0.75) ??
          theme.colorScheme.onSurface.withValues(alpha: 0.75);

      final secondaryTypography = typography.copyWith(
        fontSize: typography.fontSize * 0.95,
      );

      final installedTranslations =
          ref.watch(availableTranslationsProvider).value ?? [];
      final activeTransId = ref.watch(activeTranslationProvider);

      final targetLanguages = <String, String>{};
      for (final t in installedTranslations) {
        if (!targetLanguages.containsKey(t.languageName)) {
          targetLanguages[t.languageName] = _getLanguageAbbr(t.languageName);
        }
      }

      final availableChips = <String, String>{};
      String? activeLanguageLabel;
      for (final t in installedTranslations) {
        final label = targetLanguages[t.languageName]!;
        if (!availableChips.containsKey(label)) {
          availableChips[label] = t.translationId;
        }
        if (t.translationId == activeTransId) {
          activeLanguageLabel = label;
        }
      }

      final chipsToRender = targetLanguages.entries
          .where((e) => e.value != activeLanguageLabel)
          .toList();

      Widget? activeTranslationWidget;
      if (activeChipId != null) {
        final verseAsync = ref.watch(verseTranslationProvider((
          translationId: activeChipId,
          bookNumber: bookNumber,
          chapter: chapterNumber,
          verse: primaryVerse.number,
        )));

        activeTranslationWidget = verseAsync.when(
          data: (verse) {
            if (verse == null) return const SizedBox.shrink();
            return _buildNormalVerse(
              context,
              displayVerse(verse, activeChipId),
              theme,
              secondaryTypography,
              appThemeMode,
              hasCommentary: false,
              isBookmarked: false,
              overrideColor: secondaryColor,
              hideVerseNumber: true,
              isSelectionMode: isSelectionMode,
              translationId: activeChipId,
              bookNumber: bookNumber,
              chapterNumber: chapterNumber,
              showStrongsNumbers: showStrongs,
              strongsIndicatorStyle: strongsStyle,
            );
          },
          loading: () => Padding(
            padding: const EdgeInsets.all(8.0),
            child: SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: theme.primaryColor),
            ),
          ),
          error: (_, __) => const SizedBox.shrink(),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          primary,
          const SizedBox(height: 8),
          Row(
            children: [
              for (int i = 0; i < chipsToRender.length; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                        right: i == chipsToRender.length - 1 ? 0.0 : 6.0),
                    child: Builder(builder: (context) {
                      final langEntry = chipsToRender[i];
                      final isInstalled =
                          availableChips.containsKey(langEntry.value);
                      final translationId = availableChips[langEntry.value];
                      final isSelected = activeChipId == translationId;

                      void onChipTap() {
                        if (isInstalled) {
                          if (isSelected) {
                            ref
                                .read(expandedChipsProvider.notifier)
                                .clear(primaryVerse.number);
                          } else {
                            if (translationId != null) {
                              ref
                                  .read(expandedChipsProvider.notifier)
                                  .setLanguage(
                                      primaryVerse.number, translationId);
                            }
                          }
                        } else {
                          // Uninstalled: Prompt download by opening picker
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            useRootNavigator: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) =>
                                const TranslationPickerSheet(),
                          );
                        }
                      }

                      // Long-press: make this the main translation.
                      void onChipLongPress() {
                        if (isInstalled && translationId != null) {
                          final currentPrimary =
                              ref.read(activeTranslationProvider);
                          ref
                              .read(activeTranslationProvider.notifier)
                              .setTranslation(translationId);
                          ref
                              .read(expandedChipsProvider.notifier)
                              .setLanguage(primaryVerse.number, currentPrimary);
                        }
                      }

                      // The slim chip keeps its look; the area around it
                      // takes taps too, for a 44 dp target (dense row).
                      return Semantics(
                        button: true,
                        selected: isSelected,
                        customSemanticsActions: isInstalled &&
                                translationId != null
                            ? {
                                CustomSemanticsAction(
                                        label: context.l10n.a11yMakePrimary):
                                    onChipLongPress,
                              }
                            : null,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onChipTap,
                          onLongPress: onChipLongPress,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                minHeight: kMinTouchTarget - 4),
                            child: Center(
                              child: Material(
                                color: isSelected
                                    ? theme.primaryColor.withValues(alpha: 0.15)
                                    : theme.colorScheme.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(Radii.lg),
                                  side: BorderSide(
                                    color: isSelected
                                        ? theme.primaryColor
                                            .withValues(alpha: 0.5)
                                        : theme.colorScheme.onSurface
                                            .withValues(
                                                alpha:
                                                    isInstalled ? 0.15 : 0.05),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: onChipTap,
                                  onLongPress: onChipLongPress,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4.0, vertical: 6.0),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            _getTranslationLabel(
                                                isInstalled
                                                    ? (translationId ??
                                                        langEntry.value)
                                                    : langEntry.value,
                                                installedTranslations,
                                                defaultName: langEntry.key),
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                              color: isSelected
                                                  ? theme.primaryColor
                                                  : theme.colorScheme.onSurface
                                                      .withValues(
                                                          alpha: isInstalled
                                                              ? 0.7
                                                              : 0.3),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (!isInstalled) ...[
                                          const SizedBox(width: 2),
                                          Icon(Icons.download_rounded,
                                              size: 10,
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.3)),
                                        ]
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),
          if (activeTranslationWidget != null) ...[
            const SizedBox(height: 12),
            activeTranslationWidget,
          ],
        ],
      );
    }

    // Fallback for other modes not implemented yet
    return primary;
  }

  Widget _buildNormalVerse(BuildContext context, BibleVerse verse,
      ThemeData theme, TypographyState typography, AppThemeMode appThemeMode,
      {bool hasCommentary = false,
      bool wordStudyOnly = false,
      bool hasDevotional = false,
      bool hasStudyNote = false,
      VoidCallback? onCommentaryTap,
      VoidCallback? onDevotionalTap,
      VoidCallback? onStudyNoteTap,
      bool isBookmarked = false,
      Color? overrideColor,
      bool hideVerseNumber = false,
      bool isSelectionMode = false,
      String? translationId,
      int? bookNumber,
      int? chapterNumber,
      bool showStrongsNumbers = false,
      StrongsIndicatorStyle strongsIndicatorStyle =
          StrongsIndicatorStyle.asterisk,
      Set<int>? dictTokens,
      void Function(String word)? onDictTap}) {
    final tokens = theme.extension<ReadingTokens>();
    final fontStyle = theme.textTheme.bodyMedium?.copyWith(
          fontFamily: typography.fontFamily,
          fontStyle: typography.fontStyle,
          fontWeight: typography.fontWeight,
          fontSize: typography.fontSize,
          height: typography.lineHeight,
          letterSpacing: 0.15,
          color: overrideColor ??
              tokens?.readingInk ??
              theme.colorScheme.onSurface,
          decoration: isBookmarked ? TextDecoration.underline : null,
          decorationColor: isBookmarked ? theme.primaryColor : null,
          decorationStyle: isBookmarked ? TextDecorationStyle.solid : null,
          decorationThickness: isBookmarked ? 2.0 : null,
        ) ??
        const TextStyle();

    Color starColor;
    // Red-letter ink is a fixed, hand-tuned scripture palette per theme
    // family (like highlight colours), so these stay literal.
    Color redLetterColor;
    switch (appThemeMode.resolve(context)) {
      case AppThemeMode.light:
      case AppThemeMode.priestlyPurple:
      case AppThemeMode.galileeBlue:
      case AppThemeMode.scarletRed:
      case AppThemeMode.dawn:
      case AppThemeMode.lilies:
      case AppThemeMode.roses:
      case AppThemeMode.olives:
      case AppThemeMode.fresh:
        starColor = Colors.deepOrange.shade400;
        redLetterColor = const Color(0xFFB33A3A); // Soft crimson
        break;
      case AppThemeMode.dark:
      case AppThemeMode.oled:
      case AppThemeMode.dusk:
      case AppThemeMode.automatic:
        starColor = Colors.amber.shade400;
        redLetterColor = const Color(0xFFD46A6A); // Lighter muted red
        break;
      case AppThemeMode.sepia:
        starColor = Colors.orange.shade700;
        redLetterColor = const Color(0xFFA63C3C); // Warm crimson
        break;
    }

    final redLetterStyle = fontStyle.copyWith(color: redLetterColor);
    final List<InlineSpan> textSpans = [];

    String text = verse.text;

    // If not showing strongs, simply strip the tags
    if (!showStrongsNumbers) {
      text = text.replaceAll(RegExp(r'\[[HG]\d+\]'), '');
    }

    int currentIndex = 0;
    int globalTokenIndex = 0;

    final List<TapGestureRecognizer> localRecognizers = [];

    void processChunk(String chunk, TextStyle style) {
      if (!showStrongsNumbers && (dictTokens == null || dictTokens.isEmpty)) {
        textSpans.add(TextSpan(text: chunk, style: style));
        final matches = RegExp(r'[a-zA-Z]+').allMatches(chunk);
        globalTokenIndex += matches.length;
        return;
      }

      final regex = showStrongsNumbers
          ? RegExp(r'\[[HG]\d+\]|[a-zA-Z]+')
          : RegExp(r'[a-zA-Z]+');
      final matches = regex.allMatches(chunk);
      int lastMatchEnd = 0;

      for (final match in matches) {
        if (match.start > lastMatchEnd) {
          textSpans.add(TextSpan(
              text: chunk.substring(lastMatchEnd, match.start), style: style));
        }

        final word = match.group(0)!;

        if (word.startsWith('[') && word.endsWith(']')) {
          final strongsId = word.substring(1, word.length - 1);
          TapGestureRecognizer? tapGesture;
          if (strongsIndicatorStyle != StrongsIndicatorStyle.chain) {
            tapGesture = TapGestureRecognizer()
              ..onTap = () => showStrongsEntrySheet(context, strongsId);
            localRecognizers.add(tapGesture);
          }

          InlineSpan strongsSpan;
          if (strongsIndicatorStyle == StrongsIndicatorStyle.asterisk) {
            strongsSpan = TextSpan(
              text: '*',
              style: style.copyWith(
                color: theme.colorScheme.primary.withValues(alpha: 0.8),
                fontWeight: FontWeight.bold,
              ),
              recognizer: tapGesture,
            );
          } else if (strongsIndicatorStyle == StrongsIndicatorStyle.number) {
            strongsSpan = TextSpan(
              text: strongsId,
              style: style.copyWith(
                fontSize: (style.fontSize ?? 16) * 0.7,
                color: theme.colorScheme.primary.withValues(alpha: 0.9),
                fontWeight: FontWeight.bold,
              ),
              recognizer: tapGesture,
            );
          } else {
            strongsSpan = WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Semantics(
                button: true,
                label: strongsId,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => showStrongsEntrySheet(context, strongsId),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.0),
                    child: Icon(
                      Icons.link,
                      size: (style.fontSize ?? 16) * 0.85,
                      color: theme.colorScheme.primary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            );
          }
          textSpans.add(strongsSpan);
        } else {
          final isUnderlined = dictTokens?.contains(globalTokenIndex) ?? false;

          if (isUnderlined) {
            final tapGesture = TapGestureRecognizer()
              ..onTap = () {
                onDictTap?.call(word.toLowerCase());
              };
            localRecognizers.add(tapGesture);

            textSpans.add(TextSpan(
              text: word,
              style: style.copyWith(
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dotted,
                decorationColor: theme.primaryColor,
              ),
              recognizer: tapGesture,
            ));
          } else {
            textSpans.add(TextSpan(text: word, style: style));
          }
          globalTokenIndex++;
        }

        lastMatchEnd = match.end;
      }

      if (lastMatchEnd < chunk.length) {
        textSpans
            .add(TextSpan(text: chunk.substring(lastMatchEnd), style: style));
      }
    }

    while (currentIndex < text.length) {
      final int startIndex = text.indexOf('‹', currentIndex);
      if (startIndex == -1) {
        processChunk(text.substring(currentIndex), fontStyle);
        break;
      }

      if (startIndex > currentIndex) {
        processChunk(text.substring(currentIndex, startIndex), fontStyle);
      }

      final int endIndex = text.indexOf('›', startIndex + 1);
      if (endIndex == -1) {
        processChunk(text.substring(startIndex + 1), redLetterStyle);
        break;
      }

      processChunk(text.substring(startIndex + 1, endIndex), redLetterStyle);
      currentIndex = endIndex + 1;
    }

    final textAlign = () {
      switch (typography.textAlignMode) {
        case TextAlignMode.left:
          return TextAlign.start;
        case TextAlignMode.center:
          return TextAlign.center;
        case TextAlignMode.right:
          return TextAlign.end;
        case TextAlignMode.justified:
          return TextAlign.justify;
      }
    }();

    bool isBbeSubstituted = false;
    if (translationId == 'bbe' &&
        bookNumber != null &&
        chapterNumber != null &&
        true) {
      final subs = ref.read(bbeSubstitutionsProvider).value ?? {};
      isBbeSubstituted =
          subs.contains('${bookNumber}_${chapterNumber}_${verse.number}');
    }

    final textSpan = TextSpan(
      style: fontStyle,
      children: [
        if (!hideVerseNumber)
          TextSpan(
            text: '${verse.number}  ',
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens?.readingAccent ?? theme.primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: typography.fontSize * 0.75, // Scale number down
              // A verse with a study keeps a quiet, persistent marker; the
              // inline icon alone is easy to miss and vanishes on selection.
              decoration: hasCommentary
                  ? TextDecoration.underline
                  : TextDecoration.none,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: (tokens?.readingAccent ?? theme.primaryColor)
                  .withValues(alpha: 0.6),
            ),
          ),
        ...textSpans,
        if (hasDevotional && !isSelectionMode)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Semantics(
              button: true,
              label: context.l10n.studyCategoryDevotional,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onDevotionalTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6.0, vertical: 8.0),
                  child: Icon(
                    Icons.favorite_rounded,
                    color: tokens?.readingAccent ?? theme.primaryColor,
                    size: typography.fontSize * 0.85,
                  ),
                ),
              ),
            ),
          ),
        if (hasStudyNote && !isSelectionMode)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Semantics(
              button: true,
              label: context.l10n.studyCategoryStudyNote,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onStudyNoteTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6.0, vertical: 8.0),
                  child: Icon(
                    Icons.edit_note_rounded,
                    color: starColor,
                    size: typography.fontSize * 0.85,
                  ),
                ),
              ),
            ),
          ),
        if (hasCommentary && !isSelectionMode)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Semantics(
              button: true,
              label: wordStudyOnly
                  ? context.l10n.studyWordStudy
                  : context.l10n.readActionCommentary,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onCommentaryTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6.0, vertical: 8.0),
                  child: Icon(
                    wordStudyOnly
                        ? Icons.rate_review_rounded
                        : Icons.library_books_rounded,
                    color: starColor,
                    size: typography.fontSize * 0.85,
                  ),
                ),
              ),
            ),
          ),
        if (isBbeSubstituted && !isSelectionMode)
          WidgetSpan(
            alignment: PlaceholderAlignment.top,
            child: Container(
              margin: const EdgeInsets.only(left: 4),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(Radii.xs),
              ),
              child: Text(
                'WEB',
                style: TextStyle(
                  fontSize: typography.fontSize * 0.45,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );

    final Widget textWidget = isSelectionMode
        ? Text.rich(textSpan, textAlign: textAlign)
        : RichText(textAlign: textAlign, text: textSpan);

    // No wrapper gesture layer here on purpose: the reader's gesture
    // surface is chapter drag + verse tap + verse long-press only.
    return localRecognizers.isEmpty
        ? textWidget
        : _VerseText(recognizers: localRecognizers, child: textWidget);
  }

  Widget _buildEndOfChapterBlock(FlatChapter fc, int pageIndex, ThemeData theme,
      bool hasChapterCommentary) {
    final flatChapters = ref.read(flatChaptersProvider);
    final hasPrevious = pageIndex > 0;
    final hasNext = pageIndex < flatChapters.length - 1;
    final tokens = theme.extension<ReadingTokens>();

    return Padding(
      padding: const EdgeInsets.only(top: 80.0, bottom: 32.0), // Above nav pill
      child: Column(
        children: [
          // Divider
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                  width: 40,
                  height: 1,
                  color: tokens?.readingBorder ?? theme.dividerColor),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  context.l10n.readEndOfChapter(
                      '${context.bookNameInLocale(fc.book.name)} '
                      '${fc.chapter.number}'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontFamily: 'Georgia',
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
              Container(
                  width: 40,
                  height: 1,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.2)),
            ],
          ),
          const SizedBox(height: 32),

          // Commentary Button
          TextButton.icon(
            onPressed: hasChapterCommentary
                ? () {
                    showCommentaryBottomSheet(
                      context,
                      book: fc.book.name,
                      chapter: fc.chapter.number,
                      verse: null,
                    );
                  }
                : null,
            icon: Icon(Icons.school_rounded,
                color: hasChapterCommentary
                    ? (tokens?.readingAccent ?? theme.primaryColor)
                    : theme.disabledColor),
            label: Text(
              context.l10n.readChapterCommentary,
              style: theme.textTheme.titleSmall?.copyWith(
                color: hasChapterCommentary
                    ? (tokens?.readingInk ?? theme.colorScheme.onSurface)
                    : theme.disabledColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              backgroundColor:
                  (tokens?.readingInk ?? theme.colorScheme.onSurface)
                      .withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.lg)),
            ),
          ),
          const SizedBox(height: 32),

          // Prev/Next Navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Flexible: long labels at large text wrap, not overflow.
              if (hasPrevious)
                Flexible(
                    child: TextButton(
                  onPressed: () {
                    _animateToPage(pageIndex - 1);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                  child: Text(context.l10n.readPreviousChapter,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens?.readingAccent ?? theme.primaryColor)),
                ))
              else
                const SizedBox(width: 100),
              const SizedBox(width: 24),
              if (hasNext)
                Flexible(
                    child: TextButton(
                  onPressed: () {
                    _animateToPage(pageIndex + 1);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                  child: Text(context.l10n.readNextChapter,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens?.readingAccent ?? theme.primaryColor)),
                ))
              else
                const SizedBox(width: 100),
            ],
          ),

          // Plan End-of-Chapter Prompt
          Consumer(
            builder: (context, ref, child) {
              final activePlanDay = ref.watch(activePlanContextProvider);
              if (activePlanDay == null) return const SizedBox.shrink();

              final activePlanIds = ref.watch(activePlanIdsProvider);
              if (activePlanIds.isEmpty) return const SizedBox.shrink();
              final primaryPlanId = activePlanIds.first;
              final planState = ref.watch(readingPlanProvider(primaryPlanId));
              if (activePlanDay < 1 ||
                  activePlanDay > planState.planData.length) {
                return const SizedBox.shrink();
              }

              final dayTarget = planState.planData[activePlanDay - 1];
              final chapterId = '${fc.book.name}_${fc.chapter.number}';

              final isPartOfDay =
                  dayTarget.chapters.any((c) => c.id == chapterId);
              if (!isPartOfDay) return const SizedBox.shrink();

              final isCompleted =
                  planState.completedChapters.contains(chapterId);
              if (isCompleted) {
                return const Padding(
                  padding: EdgeInsets.only(top: 32.0),
                  child: Center(
                      child: Icon(Icons.check_circle_rounded,
                          color: Colors.green, size: 32)),
                );
              }

              return Padding(
                padding: const EdgeInsets.only(top: 32.0, bottom: 16.0),
                child: TexturedGlassContainer(
                  borderRadius: BorderRadius.circular(Radii.xxl),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    children: [
                      Text(
                        context.l10n.readPlanDay(activePlanDay),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          onPressed: () {
                            final notifier = ref.read(
                                readingPlanProvider(primaryPlanId).notifier);
                            final chapterToMark = PlanChapter(
                                bookName: fc.book.name,
                                chapterNum: fc.chapter.number);
                            notifier.markChapterComplete(chapterToMark);

                            final updatedPlanState =
                                ref.read(readingPlanProvider(primaryPlanId));
                            if (updatedPlanState.isDayComplete(activePlanDay)) {
                              ref
                                  .read(activePlanContextProvider.notifier)
                                  .setContext(null);
                              showDialog<void>(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (dialogContext) =>
                                      DayCompleteCelebration(
                                          day: activePlanDay,
                                          onComplete: () {
                                            final nav =
                                                Navigator.of(dialogContext);
                                            final messenger =
                                                ScaffoldMessenger.of(context);
                                            final planCompletedMsg =
                                                context.l10n.readPlanCompleted;

                                            nav.pop();
                                            if (!mounted) return;

                                            notifier
                                                .markDayComplete(activePlanDay);

                                            final finalState = ref.read(
                                                readingPlanProvider(
                                                    primaryPlanId));
                                            if (finalState.isPlanComplete) {
                                              messenger.showSnackBar(SnackBar(
                                                  content:
                                                      Text(planCompletedMsg)));
                                            } else {
                                              final nextDay =
                                                  finalState.currentDay;
                                              if (nextDay > 0 &&
                                                  nextDay <=
                                                      finalState
                                                          .planData.length) {
                                                ref
                                                    .read(
                                                        activePlanContextProvider
                                                            .notifier)
                                                    .setContext(nextDay);
                                                final nextDayTarget = finalState
                                                    .planData[nextDay - 1];
                                                PlanChapter? firstUnread;
                                                for (final c
                                                    in nextDayTarget.chapters) {
                                                  if (!finalState
                                                      .completedChapters
                                                      .contains(c.id)) {
                                                    firstUnread = c;
                                                    break;
                                                  }
                                                }
                                                if (firstUnread == null) {
                                                  return;
                                                }
                                                final targetUnread =
                                                    firstUnread;
                                                final fcList = ref
                                                    .read(flatChaptersProvider);
                                                final match = fcList
                                                    .where((c) =>
                                                        c.book.name
                                                                .toLowerCase() ==
                                                            targetUnread
                                                                .bookName
                                                                .toLowerCase() &&
                                                        c.chapter.number ==
                                                            targetUnread
                                                                .chapterNum)
                                                    .toList();
                                                if (match.isNotEmpty) {
                                                  ref
                                                      .read(readLocationProvider
                                                          .notifier)
                                                      .updateLocation(
                                                          bookAbbrev: match
                                                              .first
                                                              .book
                                                              .abbreviation,
                                                          chapter: firstUnread
                                                              .chapterNum,
                                                          verse: 1);
                                                }
                                              }
                                            }
                                          }));
                            } else {
                              PlanChapter? nextUnread;
                              for (final c in dayTarget.chapters) {
                                if (!updatedPlanState.completedChapters
                                    .contains(c.id)) {
                                  nextUnread = c;
                                  break;
                                }
                              }
                              if (nextUnread != null) {
                                final targetUnread = nextUnread;
                                final fcList = ref.read(flatChaptersProvider);
                                final match = fcList
                                    .where((c) =>
                                        c.book.name.toLowerCase() ==
                                            targetUnread.bookName
                                                .toLowerCase() &&
                                        c.chapter.number ==
                                            targetUnread.chapterNum)
                                    .toList();
                                if (match.isNotEmpty) {
                                  ref
                                      .read(readLocationProvider.notifier)
                                      .updateLocation(
                                          bookAbbrev:
                                              match.first.book.abbreviation,
                                          chapter: nextUnread.chapterNum,
                                          verse: 1);
                                }
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: theme.colorScheme.onPrimary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(Radii.lg)),
                          ),
                          label: Text(
                              context.l10n.readMarkDoneContinue(
                                  context.bookNameInLocale(fc.book.name),
                                  fc.chapter.number),
                              style: const TextStyle(
                                  fontSize: TypeScale.bodyLarge,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReaderChapter extends ConsumerStatefulWidget {
  const _ReaderChapter({required this.builder, required this.onDispose});

  final Widget Function(BuildContext, WidgetRef) builder;
  final VoidCallback onDispose;

  @override
  ConsumerState<_ReaderChapter> createState() => _ReaderChapterState();
}

class _ReaderChapterState extends ConsumerState<_ReaderChapter> {
  @override
  Widget build(BuildContext context) => widget.builder(context, ref);

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }
}

class _VerseText extends StatefulWidget {
  const _VerseText({required this.child, required this.recognizers});

  final Widget child;
  final List<TapGestureRecognizer> recognizers;

  @override
  State<_VerseText> createState() => _VerseTextState();
}

class _VerseTextState extends State<_VerseText> {
  @override
  void didUpdateWidget(_VerseText oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final recognizer in oldWidget.recognizers) {
      recognizer.dispose();
    }
  }

  @override
  void dispose() {
    for (final recognizer in widget.recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class VerseActionLogic {
  static void _showFeedback(
      BuildContext context, ThemeData theme, String message,
      {IconData? icon, VoidCallback? onUndo}) {
    DynamicToast.show(
      context,
      message,
      icon: icon,
      actionLabel: onUndo == null ? null : context.l10n.commonUndo,
      onAction: onUndo,
    );
  }

  /// Puts back the highlights captured in [previous] (reference -> color,
  /// null when the verse had none). Reads through the container so Undo
  /// still works after the sheet that started it has closed.
  static void _restoreHighlights(
      ProviderContainer container, Map<String, int?> previous) {
    final notifier = container.read(highlightsProvider.notifier);
    previous.forEach((refStr, color) {
      final current = container.read(highlightsProvider)[refStr];
      if (color == null) {
        notifier.removeHighlight(refStr);
      } else if (current != color) {
        notifier.toggleHighlight(refStr, color);
      }
    });
  }

  /// Clears the highlight on [targetVerses], offering Undo.
  static void clearHighlights(
      BuildContext context,
      ThemeData theme,
      WidgetRef ref,
      String bookAbbrev,
      int chapterNum,
      List<int> targetVerses) {
    final container = ProviderScope.containerOf(context, listen: false);
    final current = ref.read(highlightsProvider);
    final previous = <String, int?>{
      for (final v in targetVerses)
        if (current[generateVerseKey(bookAbbrev, chapterNum, v)] != null)
          generateVerseKey(bookAbbrev, chapterNum, v):
              current[generateVerseKey(bookAbbrev, chapterNum, v)],
    };
    for (final refStr in previous.keys) {
      ref.read(highlightsProvider.notifier).removeHighlight(refStr);
    }
    if (previous.isEmpty) return;
    _showFeedback(
      context,
      theme,
      context.l10n.readHighlightsRemoved(previous.length),
      icon: Icons.format_paint_outlined,
      onUndo: () => _restoreHighlights(container, previous),
    );
  }

  static void showHighlightPaletteModal(
      BuildContext context,
      ThemeData theme,
      WidgetRef ref,
      String bookAbbrev,
      int chapterNum,
      List<int> targetVerses,
      VoidCallback onClearSelection) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(Radii.xl),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Clear highlight button. Swatches: 44 dp wide hit areas
                  // (six must fit a narrow phone).
                  Semantics(
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        VerseActionLogic.clearHighlights(ctx, theme, ref,
                            bookAbbrev, chapterNum, targetVerses);
                        Navigator.of(ctx).pop();
                        onClearSelection();
                      },
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(minWidth: kMinTouchTarget - 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: theme.scaffoldBackgroundColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.2),
                                    width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                      color: ctx.palette.shadow,
                                      blurRadius: 4,
                                      spreadRadius: 1)
                                ],
                              ),
                              child: Icon(Icons.block,
                                  size: 20,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.6)),
                            ),
                            const SizedBox(height: 6),
                            Text(context.l10n.readNone,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.7),
                                )),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ...List.generate(highlightPalette.length, (i) {
                    final color = AppColors.getRenderedHighlightColor(
                        highlightPaletteSwatches[i],
                        theme.brightness,
                        theme.scaffoldBackgroundColor);
                    return Semantics(
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          ref
                              .read(readSettingsProvider.notifier)
                              .setActiveHighlightColorIndex(i);
                          VerseActionLogic.handleHighlight(ctx, theme, ref,
                              bookAbbrev, chapterNum, targetVerses, i);
                          Navigator.of(ctx).pop();
                          onClearSelection();
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                              minWidth: kMinTouchTarget - 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.2),
                                      width: 1.5),
                                  boxShadow: [
                                    BoxShadow(
                                        color: ctx.palette.shadow,
                                        blurRadius: 4,
                                        spreadRadius: 1)
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(highlightPaletteName(i, context.l10n),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.7),
                                  )),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static void handleHighlightInteraction({
    required BuildContext context,
    required WidgetRef ref,
    required ThemeData theme,
    required String bookAbbrev,
    required int chapterNum,
    required List<int> targetVerses,
    required bool isLongPress,
    required VoidCallback onClearSelection,
  }) {
    showHighlightPaletteModal(context, theme, ref, bookAbbrev, chapterNum,
        targetVerses, onClearSelection);
  }

  static void handleHighlight(
      BuildContext context,
      ThemeData theme,
      WidgetRef ref,
      String bookAbbrev,
      int chapterNum,
      List<int> targetVerses,
      int activeIndex) {
    final bool isRemoving = targetVerses.every((v) {
      final refStr = generateVerseKey(bookAbbrev, chapterNum, v);
      return ref.read(highlightsProvider)[refStr] == activeIndex;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    final before = ref.read(highlightsProvider);
    final previous = <String, int?>{
      for (final v in targetVerses)
        generateVerseKey(bookAbbrev, chapterNum, v):
            before[generateVerseKey(bookAbbrev, chapterNum, v)],
    };

    for (var v in targetVerses) {
      final refStr = generateVerseKey(bookAbbrev, chapterNum, v);
      if (kHighlightDebug) {}
      ref
          .read(highlightsProvider.notifier)
          .toggleHighlight(refStr, activeIndex);
    }
    if (kHighlightDebug) {}
    final count = targetVerses.length;
    _showFeedback(
        context,
        theme,
        isRemoving
            ? context.l10n.readHighlightsRemoved(count)
            : context.l10n.readVersesHighlighted(count),
        icon: isRemoving
            ? Icons.format_paint_outlined
            : Icons.format_paint_rounded,
        onUndo:
            isRemoving ? () => _restoreHighlights(container, previous) : null);
  }

  static void handleBookmark(
      BuildContext context,
      ThemeData theme,
      WidgetRef ref,
      String canonicalBookName,
      int chapterNum,
      List<int> targetVerses) {
    final isAllBookmarked = targetVerses.every((v) => ref
        .read(bookmarksProvider)
        .contains(generateVerseKey(canonicalBookName, chapterNum, v)));
    final container = ProviderScope.containerOf(context, listen: false);
    // Folder of each bookmark about to be removed, so Undo can put it back
    // where it was.
    final nodes = ref.read(bookmarkDataProvider).nodes;
    final removedFolders = <String, String?>{
      if (isAllBookmarked)
        for (final v in targetVerses)
          generateVerseKey(canonicalBookName, chapterNum, v):
              nodes[generateVerseKey(canonicalBookName, chapterNum, v)]
                  ?.folderId,
    };
    for (var v in targetVerses) {
      final refStr = generateVerseKey(canonicalBookName, chapterNum, v);
      if (isAllBookmarked) {
        ref.read(bookmarksProvider.notifier).toggle(refStr);
      } else if (!ref.read(bookmarksProvider).contains(refStr)) {
        ref.read(bookmarksProvider.notifier).toggle(refStr);
      }
    }
    _showFeedback(
        context,
        theme,
        isAllBookmarked
            ? context.l10n.readBookmarksRemoved(targetVerses.length)
            : context.l10n.readVersesBookmarked(targetVerses.length),
        icon: isAllBookmarked
            ? Icons.bookmark_outline_rounded
            : Icons.bookmark_rounded,
        onUndo: isAllBookmarked
            ? () {
                final data = container.read(bookmarkDataProvider.notifier);
                removedFolders.forEach((refStr, folderId) {
                  if (container.read(bookmarksProvider).contains(refStr)) {
                    return;
                  }
                  data.toggle(refStr);
                  if (folderId != null) data.moveBookmark(refStr, folderId);
                });
              }
            : null);
  }

  static Future<void> handleNote(
      BuildContext context,
      WidgetRef ref,
      ThemeData theme,
      String bookName,
      int chapterNum,
      List<int> targetVerses) async {
    final sorted = targetVerses.toList()..sort();
    final refStr = '$bookName $chapterNum:${sorted.join(', ')}';
    await showAddNoteSheet(context, ref, theme, initialReference: refStr);
  }

  /// One verse payload for copy, share and the share sheet, so all three
  /// show exactly the same text and reference.
  static Future<ShareContent> verseShareContent(
    WidgetRef ref,
    String bookName,
    int chapterNum,
    List<int> targetVerses, {
    String? translationId,
    String eyebrow = '',
    String? artworkPath,
  }) async {
    final share = await ShareService.collectVerseShare(
      ref,
      bookName: bookName,
      chapterNum: chapterNum,
      targetVerses: targetVerses,
      translationId: translationId,
    );
    return ShareContent.verse(
      reference: share.reference,
      texts: share.texts,
      translationTag: share.tag,
      eyebrow: eyebrow,
      verseNumbers: share.verseNumbers,
      secondaryTexts: share.secondaryTexts,
      secondaryReference: share.reference,
      secondaryTag: share.secondaryTag,
      artworkPath: artworkPath,
    );
  }

  static Future<void> handleCopy(BuildContext context, WidgetRef ref,
      String bookName, int chapterNum, List<int> targetVerses) async {
    final content =
        await verseShareContent(ref, bookName, chapterNum, targetVerses);
    if (!context.mounted) return;
    await ShareService.copyText(context, content.plain);
  }

  static void handleCommentary(
      BuildContext context,
      WidgetRef ref,
      String bookName,
      int chapterNum,
      int verseNumberFallback,
      List<int> targetVerses) {
    final sorted = targetVerses.toList()..sort();
    final firstVerse = sorted.isNotEmpty ? sorted.first : verseNumberFallback;
    showCommentaryBottomSheet(
      context,
      book: bookName,
      chapter: chapterNum,
      verse: firstVerse,
    );
  }

  static void handleWordStudy(
      BuildContext context,
      WidgetRef ref,
      String bookName,
      int chapterNum,
      int verseNumberFallback,
      List<int> targetVerses) {
    final sorted = targetVerses.toList()..sort();
    final firstVerse = sorted.isNotEmpty ? sorted.first : verseNumberFallback;
    showCommentaryBottomSheet(
      context,
      book: bookName,
      chapter: chapterNum,
      verse: firstVerse,
      initialTab: StudySheetTab.wordStudy,
    );
  }

  static Future<void> handleShare(BuildContext context, WidgetRef ref,
      String bookName, int chapterNum, List<int> targetVerses,
      {String? translationId}) async {
    final content = await verseShareContent(
        ref, bookName, chapterNum, targetVerses,
        translationId: translationId);
    if (!context.mounted) return;
    await ShareService.shareText(
      body: content.whatsapp,
      subject: content.reference,
    );
  }

  /// Verse share sheet: copy, share text or image, with format controls.
  static Future<void> handleShareOptions(BuildContext context, WidgetRef ref,
      String bookName, int chapterNum, List<int> targetVerses,
      {String? translationId}) async {
    // Optional artwork backdrop: today's bundled Doré plate.
    final plate =
        await ref.read(devotionalServiceProvider).plateForDay(DateTime.now());
    if (!context.mounted) return;
    final content = await verseShareContent(
      ref,
      bookName,
      chapterNum,
      targetVerses,
      artworkPath: plate?.assetPath,
      translationId: translationId,
    );
    if (!context.mounted) return;
    await showShareSheet(context: context, content: content);
  }
}
