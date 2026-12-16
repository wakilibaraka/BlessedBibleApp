import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_storage/preferences_service.dart';
import '../../data/let_read.dart';
import '../../data/models/home_data.dart';
import '../../state/home_provider.dart';
import '../../state/reading_plan_provider.dart';
import '../../state/streak_provider.dart';
import '../../state/theme_provider.dart';
import '../widgets/shared_app_bar.dart';
import '../widgets/study_v2_widgets.dart';
import '../widgets/plan_flow.dart';
import '../widgets/plans_library_widgets.dart';
import 'custom_plan_builder_v2_screen.dart';
import '../../data/curated_plans.dart';
import 'reading_plan_detail_v2_screen.dart';
import '../../l10n/l10n.dart';
import '../../theme/design_tokens.dart';

/// Preset book plans for the Books tab: a title, an inclusive book range
/// (matched by book name) and a day count. Tapping one opens the custom
/// plan builder pre-filled — starting it saves a real custom plan, which
/// then lives in My Plans like everything else.
class BookPlanPreset {
  final String title;
  final String startBook;
  final String endBook;
  final int days;
  const BookPlanPreset({
    required this.title,
    required this.startBook,
    required this.endBook,
    required this.days,
  });

  /// Display title in the current language. [title] stays the stable,
  /// English seed used for artwork and initials.
  String localizedTitle(AppLocalizations l10n) => startBook == endBook
      ? l10n.plansPresetBookTitle(startBook, days)
      : (startBook == 'Matthew' && endBook == 'John'
          ? l10n.plansPresetGospelsTitle(days)
          : title);
}

const bookPlanPresets = [
  BookPlanPreset(
      title: 'Genesis in 30 days',
      startBook: 'Genesis',
      endBook: 'Genesis',
      days: 30),
  BookPlanPreset(
      title: 'Psalms in 30 days',
      startBook: 'Psalms',
      endBook: 'Psalms',
      days: 30),
  BookPlanPreset(
      title: 'Proverbs in 31 days',
      startBook: 'Proverbs',
      endBook: 'Proverbs',
      days: 31),
  BookPlanPreset(
      title: 'Matthew in 28 days',
      startBook: 'Matthew',
      endBook: 'Matthew',
      days: 28),
  BookPlanPreset(
      title: 'John in 21 days', startBook: 'John', endBook: 'John', days: 21),
  BookPlanPreset(
      title: 'Acts in 28 days', startBook: 'Acts', endBook: 'Acts', days: 28),
  BookPlanPreset(
      title: 'Romans in 16 days',
      startBook: 'Romans',
      endBook: 'Romans',
      days: 16),
  BookPlanPreset(
      title: 'Gospels in 90 days',
      startBook: 'Matthew',
      endBook: 'John',
      days: 90),
];

/// Length buckets for the Reading tab's filter row.
enum PlanLengthFilter {
  all,

  /// A plan that fits inside a month — the ones someone can finish this
  /// month without rearranging their life.
  short,

  /// A whole-Bible or near-whole-Bible commitment.
  yearLong,
}

/// Focus/category buckets for the Reading tab's filter row.
enum PlanFocusFilter {
  all,
  wholeBible,
  gospelsNt,
  wisdom,
  topical,
}

/// The curated plans that match [query], [length], and optional [focus], in
/// catalog order.
///
/// Search covers what a reader would actually type: a book or title word
/// ("psalms"), a theme ("topical"), or a daily commitment ("10 chapters").
List<PlanMetadata> filterPlanCatalog(
  List<PlanMetadata> plans, {
  String query = '',
  PlanLengthFilter length = PlanLengthFilter.all,
  PlanFocusFilter focus = PlanFocusFilter.all,
}) {
  final needle = query.trim().toLowerCase();
  return [
    for (final plan in plans)
      if (_fitsLength(plan, length) &&
          _fitsFocus(plan, focus) &&
          (needle.isEmpty ||
              plan.title.toLowerCase().contains(needle) ||
              plan.description.toLowerCase().contains(needle) ||
              plan.category.toLowerCase().contains(needle) ||
              plan.badge.toLowerCase().contains(needle)))
        plan,
  ];
}

bool _fitsFocus(PlanMetadata plan, PlanFocusFilter focus) => switch (focus) {
      PlanFocusFilter.all => true,
      PlanFocusFilter.wholeBible => plan.category == 'Whole Bible' ||
          plan.category == 'Classic / 1-Year' ||
          plan.category == 'Chronological',
      PlanFocusFilter.gospelsNt => plan.category == 'Gospels & NT',
      PlanFocusFilter.wisdom => plan.category == 'Wisdom',
      PlanFocusFilter.topical => plan.category == 'Topical',
    };

bool _fitsLength(PlanMetadata plan, PlanLengthFilter length) =>
    switch (length) {
      PlanLengthFilter.short => plan.durationDays <= 31,
      PlanLengthFilter.yearLong => plan.durationDays >= 300,
      PlanLengthFilter.all => true,
    };

/// Plans Library: Reading (all curated plans) · Books (book presets +
/// custom book plans) · My Plans (active plans). Replaces the previous
/// plans hub when the plans-design flag is on; both share providers/prefs.
class PlansLibraryScreen extends ConsumerStatefulWidget {
  const PlansLibraryScreen({super.key});

  @override
  ConsumerState<PlansLibraryScreen> createState() => _PlansLibraryScreenState();
}

class _PlansLibraryScreenState extends ConsumerState<PlansLibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _push(Widget page) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(CupertinoPageRoute<void>(builder: (_) => page));
  }

  String _planTitle(String id) {
    for (final p in availablePlans) {
      if (p.id == id) return p.title;
    }
    try {
      final custom = ref.read(preferencesProvider).getCustomPlan(id);
      final title = custom?['title'] as String?;
      if (title != null && title.isNotEmpty) return title;
    } catch (_) {}
    return id.replaceAll('_', ' ');
  }

  void _openDetail(String id) {
    _push(ReadingPlanDetailV2Screen(planId: id));
  }

  /// Start a curated plan (start-wipe guard included): an already-active
  /// plan is just opened, never reset. Respects the 3-slot limit.
  void _startCurated(PlanMetadata meta) {
    HapticFeedback.selectionClick();
    final existing = ref.read(readingPlanProvider(meta.id));
    if (existing.isActive) {
      _openDetail(meta.id);
      return;
    }
    final added = ref.read(activePlanIdsProvider.notifier).addPlan(meta.id);
    if (!added) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.plansSlotsFull(3)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    ref.read(readingPlanProvider(meta.id).notifier).startPlan(
          planId: meta.id,
          paceMode: 'scheduled',
          startDate: DateTime.now(),
        );
    if (!mounted) return;
    _openDetail(meta.id);
  }

  /// Resume a paused plan without wiping progress, then open it.
  void _resumePlan(String id) {
    HapticFeedback.selectionClick();
    final added = ref.read(activePlanIdsProvider.notifier).addPlan(id);
    if (!added) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.plansSlotsFull(3)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!mounted) return;
    _openDetail(id);
  }

  void _pausePlan(String id) {
    HapticFeedback.selectionClick();
    final active = ref.read(activePlanIdsProvider.notifier);
    final ids = ref.read(activePlanIdsProvider);
    final wasPrimary = ids.isNotEmpty && ids.first == id;
    active.removePlan(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.plansPausedSnack),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: context.l10n.commonUndo,
          onPressed: () {
            if (active.addPlan(id) && wasPrimary) active.makePrimary(id);
          },
        ),
      ),
    );
  }

  void _openCustomBuilder() {
    _push(const CustomPlanBuilderV2Screen());
  }

  void _openPreset(BookPlanPreset preset) {
    _push(CustomPlanBuilderV2Screen(
      initialDays: preset.days,
      initialStartBook: preset.startBook,
      initialEndBook: preset.endBook,
      initialTitle: preset.localizedTitle(context.l10n),
    ));
  }

  /// "Let's Read": year progress plus today's shared verse of the day.
  void _openLetRead() {
    final now = DateTime.now();
    HapticFeedback.selectionClick();
    final verse = verseForDay(ref.read(votdPoolProvider), now);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // A long verse at large text can be taller than a small phone, so the
      // sheet scrolls rather than overflowing its frame.
      builder: (ctx) => SingleChildScrollView(
        child: _LetReadSheet(
          day: YearProgress.dayOfYear(now),
          total: YearProgress.daysInYear(now.year),
          remainingLabel: YearProgress.remainingLabel(now, context.l10n),
          verse: verse,
          onRead: () {
            Navigator.of(ctx).pop();
            _openToday();
          },
        ),
      ),
    );
  }

  void _openToday() {
    final activeIds = ref.read(activePlanIdsProvider);
    if (activeIds.isEmpty) {
      HapticFeedback.selectionClick();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.plansBrowseToStart),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    // Straight to the reader: the day the plan's Read button would open.
    final id = activeIds.first;
    final plan = ref.read(readingPlanProvider(id));
    if (plan.planData.isEmpty) {
      _openDetail(id);
      return;
    }
    openPlanDay(context, id, planTarget(plan).day);
  }

  @override
  Widget build(BuildContext context) {
    final appThemeMode = ref.watch(resolvedThemeProvider);
    final now = DateTime.now();
    final locale = Localizations.localeOf(context).toString();
    final streak = ref.watch(streakProvider);
    final activeIds = ref.watch(activePlanIdsProvider);
    final activeCount = activeIds.length;
    // First active plan drives the progress ring in the Today card.
    // readingPlanProvider is a Notifier (not Async): it exposes
    // isLoading/error inline, and planData is empty until built.
    final activePlan = activeIds.isEmpty
        ? null
        : ref.watch(readingPlanProvider(activeIds.first));

    return V2PageShell(
      appThemeMode: appThemeMode,
      page: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          title: Text(context.l10n.plansTitle),
          // Streak sits on the title row, freeing the hero's right side
          // for the year-progress link.
          actions: [
            StreakChip(count: streak.count),
            const SizedBox(width: 16),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    // Hero + Today card scroll in their own slice on a short
                    // phone; on a normal screen this looks exactly as before.
                    Flexible(
                      fit: FlexFit.loose,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            LibraryHeroHeader(
                              weekday: libraryWeekday(now, locale),
                              date: libraryMonthDay(now, locale),
                              progressLabel:
                                  YearProgress.label(now, context.l10n),
                              onProgressPressed: _openLetRead,
                            ),
                            const SizedBox(height: 16),
                            // Today's reading for the primary plan: the ring shows
                            // plan progress, the panel the reading and its button.
                            if (activeIds.isNotEmpty) ...[
                              V2Card(
                                textured: true,
                                featured: true,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 12, 12),
                                onTap: () => _openDetail(activeIds.first),
                                child: Row(
                                  children: [
                                    V2ProgressRing(
                                      fraction:
                                          activePlan?.percentComplete ?? 0,
                                      size: 56,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: PlanTodayPanel(
                                        planId: activeIds.first,
                                        compact: true,
                                        caption: _planTitle(activeIds.first),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ] else
                              const SizedBox(height: 2),
                          ],
                        ),
                      ),
                    ),
                    V2PillTabs(
                      controller: _tabs,
                      tabs: [
                        context.l10n.plansTabReading,
                        context.l10n.plansTabBooks,
                        activeCount == 0
                            ? context.l10n.planFlowMyPlans
                            : context.l10n.plansTabMyPlans(activeCount),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TabBarView(
                        controller: _tabs,
                        children: [
                          _ReadingTab(
                            onOpen: _openDetail,
                            onStart: _startCurated,
                            onResume: _resumePlan,
                            onPause: _pausePlan,
                          ),
                          _BooksTab(
                            onOpen: _openDetail,
                            onPreset: _openPreset,
                            onCreateCustom: _openCustomBuilder,
                            titleFor: _planTitle,
                          ),
                          _MyPlansTab(
                            onOpen: _openDetail,
                            onPause: _pausePlan,
                            onMakePrimary: (id) {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(activePlanIdsProvider.notifier)
                                  .makePrimary(id);
                            },
                            onCreateCustom: _openCustomBuilder,
                            titleFor: _planTitle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One plan row: cover placeholder, title, status line, progress + menu.
class _LibraryCard extends StatelessWidget {
  final String seed;
  final String title;
  final String statusLine;
  final String? commitmentLine;
  final double fraction;
  final bool featured;
  final VoidCallback onOpen;
  final List<PopupMenuEntry<String>> Function(BuildContext context) menuBuilder;
  final void Function(String action) onMenu;

  /// Set for plans that have never been started: the row then shows the
  /// plan length and a Start button instead of an empty progress bar
  /// (which used to say "Not started" twice).
  final VoidCallback? onStart;

  /// Set on an active plan: opens its next reading in one tap, so keeping up
  /// with a plan never means opening the plan page first.
  final VoidCallback? onRead;
  const _LibraryCard({
    required this.seed,
    required this.title,
    required this.statusLine,
    this.commitmentLine,
    required this.fraction,
    required this.featured,
    required this.onOpen,
    required this.menuBuilder,
    required this.onMenu,
    this.onStart,
    this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: V2Card(
        featured: featured,
        onTap: onOpen,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Square cover keeps rows even and shortens the list, so
            // more plans sit above the fold.
            PlanCoverPlaceholder(
              seed: seed,
              initials: planInitials(title),
              width: 56,
              height: 56,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        statusLine,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: onStart == null
                              ? theme.primaryColor
                              : context.palette.textMuted,
                        ),
                      ),
                      if (commitmentLine != null && commitmentLine!.isNotEmpty)
                        Text(
                          commitmentLine!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: context.palette.textFaint,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  if (onStart == null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: V2ProgressBar(fraction: fraction),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            // Words read better than a bare "0%".
                            fraction <= 0
                                ? context.l10n.plansNotStarted
                                : context.l10n.plansPercentDone(
                                    (fraction.clamp(0.0, 1.0) * 100).round(),
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (onStart != null) ...[
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onStart,
                style: planTonalStyle(context),
                child: Text(context.l10n.plansStart),
              ),
              const SizedBox(width: 4),
            ] else ...[
              if (onRead != null) ...[
                const SizedBox(width: 4),
                FilledButton(
                  onPressed: onRead,
                  style: planTonalStyle(context),
                  child: Text(context.l10n.studyRead),
                ),
              ],
              // 48dp target, icon centred.
              SizedBox(
                width: kMinTouchTarget,
                height: kMinTouchTarget,
                child: PopupMenuButton<String>(
                  tooltip: context.l10n.spaceMore,
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  onSelected: onMenu,
                  itemBuilder: menuBuilder,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

List<PopupMenuEntry<String>> _openMenu(BuildContext context) => [
      PopupMenuItem(value: 'open', child: Text(context.l10n.plansOpen)),
    ];

/// Reading tab: every curated plan with live progress, searchable by title,
/// theme or daily commitment and filterable by length.
class _ReadingTab extends ConsumerStatefulWidget {
  final void Function(String id) onOpen;
  final void Function(PlanMetadata meta) onStart;
  final void Function(String id) onResume;
  final void Function(String id) onPause;
  const _ReadingTab({
    required this.onOpen,
    required this.onStart,
    required this.onResume,
    required this.onPause,
  });

  @override
  ConsumerState<_ReadingTab> createState() => _ReadingTabState();
}

class _ReadingTabState extends ConsumerState<_ReadingTab> {
  final TextEditingController _query = TextEditingController();
  PlanLengthFilter _length = PlanLengthFilter.all;
  PlanFocusFilter _focus = PlanFocusFilter.all;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String _filterLabel(AppLocalizations l10n, PlanLengthFilter filter) =>
      switch (filter) {
        PlanLengthFilter.all => l10n.plansFilterAll,
        PlanLengthFilter.short => l10n.plansFilterShort,
        PlanLengthFilter.yearLong => l10n.plansFilterYear,
      };

  String _focusLabel(AppLocalizations l10n, PlanFocusFilter focus) =>
      switch (focus) {
        PlanFocusFilter.all => l10n.plansFilterAll,
        PlanFocusFilter.wholeBible => l10n.plansFilterWholeBible,
        PlanFocusFilter.gospelsNt => l10n.plansFilterGospelsNt,
        PlanFocusFilter.wisdom => l10n.plansFilterWisdom,
        PlanFocusFilter.topical => l10n.plansFilterTopical,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final activeIds = ref.watch(activePlanIdsProvider);
    ref.watch(planSyncRevisionProvider);
    final results = filterPlanCatalog(
      availablePlans,
      query: _query.text,
      length: _length,
      focus: _focus,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: TextField(
            controller: _query,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.plansSearchHint,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _query.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.commonClear,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _query.clear();
                        setState(() {});
                      },
                    ),
              filled: true,
              fillColor: theme.colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.pill),
                borderSide: BorderSide(color: context.palette.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.pill),
                borderSide: BorderSide(color: context.palette.divider),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            children: [
              for (final filter in PlanLengthFilter.values)
                ChoiceChip(
                  label: Text(_filterLabel(l10n, filter)),
                  selected: _length == filter,
                  onSelected: (_) => setState(() => _length = filter),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 700;
              return ListView(
                scrollCacheExtent: const ScrollCacheExtent.pixels(400),
                padding: const EdgeInsets.only(bottom: 140),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final focus in PlanFocusFilter.values
                              .where((f) => f != PlanFocusFilter.all)) ...[
                            ChoiceChip(
                              label: Text(_focusLabel(l10n, focus)),
                              selected: _focus == focus,
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              onSelected: (selected) => setState(() => _focus =
                                  selected ? focus : PlanFocusFilter.all),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (results.isEmpty)
                    V2Card(
                      padding: const EdgeInsets.symmetric(
                          vertical: 26, horizontal: 20),
                      child: Text(
                        l10n.plansNoMatches,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: context.palette.textMuted),
                      ),
                    )
                  else if (twoColumns)
                    for (var i = 0; i < results.length; i += 2)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _card(results[i], activeIds)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: i + 1 < results.length
                                ? _card(results[i + 1], activeIds)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      )
                  else
                    for (final meta in results) _card(meta, activeIds),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _card(PlanMetadata meta, List<String> activeIds) {
    final l10n = context.l10n;
    final isActive = activeIds.contains(meta.id);
    final hasSaved =
        ref.read(preferencesProvider).getReadingPlanState(meta.id) != null;

    // Lazy load: unstarted curated plans render directly from PlanMetadata
    // without decoding 1.8 MB of bundled JSON until started/tapped.
    if (!isActive && !hasSaved) {
      return _LibraryCard(
        seed: meta.id,
        title: meta.title,
        statusLine: l10n.plansDays(meta.durationDays),
        commitmentLine: meta.dailyCommitment,
        onStart: () => widget.onStart(meta),
        fraction: 0,
        featured: false,
        onOpen: () => widget.onOpen(meta.id),
        menuBuilder: (_) => [
          PopupMenuItem(value: 'open', child: Text(l10n.plansOpen)),
          PopupMenuItem(value: 'start', child: Text(l10n.plansStart)),
        ],
        onMenu: (action) {
          if (action == 'open') {
            widget.onOpen(meta.id);
          } else {
            widget.onStart(meta);
          }
        },
      );
    }

    final st = ref.watch(readingPlanProvider(meta.id));
    final started = st.planStartedOn != null;
    final hasProgress = st.completedReadings.isNotEmpty;
    final total = st.planData.length;
    final current = started ? (st.todayReadingDay ?? total) : 0;
    final behind = st.missedDays.length;
    final pct = started ? st.percentComplete : 0.0;
    final String status;
    if (!started) {
      status = hasProgress ? l10n.plansPaused : l10n.plansNotStarted;
    } else if (total <= 0) {
      status = l10n.plansStarted;
    } else if (behind > 0) {
      status = l10n.plansDaysBehind(behind);
    } else if (current < total && st.isDayComplete(current)) {
      status = l10n.plansCaughtUp;
    } else if (pct >= 1.0) {
      status = l10n.plansComplete;
    } else {
      final left = total - current;
      status = l10n.plansDayOfTotalLeft(current, total, left);
    }
    final fresh = !started && !hasProgress;
    return _LibraryCard(
      seed: meta.id,
      title: meta.title,
      statusLine: fresh ? l10n.plansDays(meta.durationDays) : status,
      commitmentLine: fresh ? meta.dailyCommitment : null,
      onStart: fresh ? () => widget.onStart(meta) : null,
      // A plan that is running can be read from here: one tap, no detour
      // through the plan page.
      onRead: started && isActive && total > 0
          ? () => openPlanDay(context, meta.id, planTarget(st).day)
          : null,
      fraction: started ? st.percentComplete : 0,
      featured: isActive,
      onOpen: () => widget.onOpen(meta.id),
      menuBuilder: (_) => [
        PopupMenuItem(value: 'open', child: Text(l10n.plansOpen)),
        PopupMenuItem(
          value: isActive ? 'pause' : (hasProgress ? 'resume' : 'start'),
          child: Text(isActive
              ? l10n.plansPauseKeepsProgress
              : (hasProgress ? l10n.plansResume : l10n.plansStart)),
        ),
      ],
      onMenu: (action) {
        if (action == 'open') {
          widget.onOpen(meta.id);
        } else if (action == 'pause') {
          widget.onPause(meta.id);
        } else if (action == 'resume') {
          widget.onResume(meta.id);
        } else {
          widget.onStart(meta);
        }
      },
    );
  }
}

/// Books tab: book presets (open the builder pre-filled) + the user's
/// saved custom plans.
class _BooksTab extends ConsumerWidget {
  final void Function(String id) onOpen;
  final void Function(BookPlanPreset preset) onPreset;
  final VoidCallback onCreateCustom;
  final String Function(String id) titleFor;
  const _BooksTab({
    required this.onOpen,
    required this.onPreset,
    required this.onCreateCustom,
    required this.titleFor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    ref.watch(planSyncRevisionProvider);
    List<String> customIds = const [];
    try {
      customIds = ref.watch(preferencesProvider).getCustomPlanIds();
    } catch (_) {}

    Widget presetCard(BookPlanPreset preset) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: V2Card(
            onTap: () => onPreset(preset),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                PlanCoverPlaceholder(
                  seed: preset.title,
                  initials: planInitials(preset.title),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        preset.localizedTitle(context.l10n),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.plansPresetSubtitle(preset.days),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
              ],
            ),
          ),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 700;
        return ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 140),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onCreateCustom,
                  style: planTonalStyle(context),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(context.l10n.plansCreateCustom),
                ),
              ),
            ),
            if (twoColumns)
              for (var i = 0; i < bookPlanPresets.length; i += 2)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: presetCard(bookPlanPresets[i])),
                    const SizedBox(width: 12),
                    Expanded(
                      child: i + 1 < bookPlanPresets.length
                          ? presetCard(bookPlanPresets[i + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                )
            else
              for (final preset in bookPlanPresets) presetCard(preset),
            if (customIds.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                child: Text(
                  context.l10n.plansYourCustomPlans,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
              for (final id in customIds)
                Builder(builder: (_) {
                  final st = ref.watch(readingPlanProvider(id));
                  final started = st.planStartedOn != null;
                  final total = st.planData.length;
                  final current = started ? (st.todayReadingDay ?? total) : 0;
                  return _LibraryCard(
                    seed: id,
                    title: titleFor(id),
                    statusLine: started
                        ? (total > 0
                            ? context.l10n.plansDayOfTotal(current, total)
                            : context.l10n.plansStarted)
                        : context.l10n.plansCustomPlan,
                    fraction: started ? st.percentComplete : 0,
                    featured: false,
                    onOpen: () => onOpen(id),
                    menuBuilder: _openMenu,
                    onMenu: (_) => onOpen(id),
                  );
                }),
            ],
          ],
        );
      },
    );
  }
}

/// My Plans tab: active plans with live progress (replaces Store).
class _MyPlansTab extends ConsumerWidget {
  final void Function(String id) onOpen;
  final void Function(String id) onPause;
  final void Function(String id) onMakePrimary;
  final VoidCallback onCreateCustom;
  final String Function(String id) titleFor;
  const _MyPlansTab({
    required this.onOpen,
    required this.onPause,
    required this.onMakePrimary,
    required this.onCreateCustom,
    required this.titleFor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final activeIds = ref.watch(activePlanIdsProvider);
    if (activeIds.isEmpty) {
      return ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 140),
        children: [
          V2Card(
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
            child: Column(
              children: [
                Icon(Icons.spa_rounded, size: 32, color: theme.primaryColor),
                const SizedBox(height: 10),
                Text(context.l10n.plansNoActivePlans,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    )),
                const SizedBox(height: 4),
                Text(
                  context.l10n.plansNoActivePlansBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onCreateCustom,
                  style: planTonalStyle(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(context.l10n.plansCreateCustom),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 140),
      children: [
        for (final id in activeIds)
          Builder(builder: (_) {
            final st = ref.watch(readingPlanProvider(id));
            final total = st.planData.length;
            final current = st.todayReadingDay ?? total;
            final canMakePrimary =
                activeIds.length > 1 && activeIds.first != id;
            return _LibraryCard(
              seed: id,
              title: titleFor(id),
              statusLine: total > 0
                  ? context.l10n.plansDayOfTotal(current, total)
                  : context.l10n.plansStarted,
              onRead: total > 0
                  ? () => openPlanDay(context, id, planTarget(st).day)
                  : null,
              fraction: st.percentComplete,
              featured: true,
              onOpen: () => onOpen(id),
              menuBuilder: (_) => [
                PopupMenuItem(
                    value: 'open', child: Text(context.l10n.plansOpen)),
                if (canMakePrimary)
                  PopupMenuItem(
                      value: 'primary',
                      child: Text(context.l10n.plansMakePrimary)),
                PopupMenuItem(
                    value: 'pause',
                    child: Text(context.l10n.plansPauseKeepsProgress)),
              ],
              onMenu: (action) {
                if (action == 'pause') {
                  onPause(id);
                } else if (action == 'primary') {
                  onMakePrimary(id);
                } else {
                  onOpen(id);
                }
              },
            );
          }),
      ],
    );
  }
}

/// "Let's Read" sheet: year progress + today's verse of the day.
/// Uses the shared VOTD pool, so Home and Plans always show the same
/// verse on the same day.
class _LetReadSheet extends StatelessWidget {
  final int day;
  final int total;
  final String remainingLabel;
  final VerseOfTheDay verse;
  final VoidCallback onRead;

  const _LetReadSheet({
    required this.day,
    required this.total,
    required this.remainingLabel,
    required this.verse,
    required this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(Radii.xxl),
          border: Border.all(color: theme.dividerColor),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(Radii.xs),
                ),
              ),
            ),
            const SizedBox(height: 14),
            V2Eyebrow(context.l10n.plansLetsRead),
            const SizedBox(height: 6),
            Text(
              context.l10n.plansDayOfTotal(day, total),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              remainingLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 16),
            // Year progress bar: proportional share of the year read.
            LayoutBuilder(
              builder: (context, c) {
                final fraction = total == 0 ? 0.0 : day / total;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.xs),
                  child: LinearProgressIndicator(
                    value: fraction.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor:
                        theme.colorScheme.onSurface.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation(theme.primaryColor),
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            V2Eyebrow(context.l10n.plansVerseOfTheDay),
            const SizedBox(height: 6),
            Text(
              '"${verse.text}"',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '— ${verse.reference}',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.primaryColor,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onRead,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.lg),
                  ),
                ),
                child: Text(context.l10n.plansOpenTodaysReading),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
