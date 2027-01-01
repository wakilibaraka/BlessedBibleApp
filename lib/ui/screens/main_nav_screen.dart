import 'dart:async';
import '../../theme/design_tokens.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../l10n/l10n.dart';
import 'package:flutter/cupertino.dart';
import '../../theme/app_colors.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/nav_provider.dart';
import '../../state/nav_settings_provider.dart';
import '../../state/read_selection_provider.dart';
import '../../state/theme_provider.dart';
import 'home_screen.dart';
import 'read_screen.dart';
import 'search_screen.dart';
import 'study_screen_v2.dart';
import 'settings_screen.dart';
import '../sheets/search_settings_sheet.dart';
import '../widgets/animated_background.dart';
import '../widgets/mini_audio_player.dart';
import '../widgets/bouncy_entrance.dart';
import '../widgets/settings_back_icon.dart';
import '../widgets/verse_action_sheet.dart';
import '../widgets/textured_glass_container.dart';
import '../widgets/action_icon.dart';
import '../../state/immersive_mode_provider.dart';
import '../../state/user_data_provider.dart';
import '../../state/read_location_provider.dart';
import '../../state/bible_provider.dart';
import '../../state/read_settings_provider.dart';
import '../../state/study_provider.dart';
import '../../state/commentary_provider.dart';
import '../widgets/commentary_view.dart';
import '../../services/firebase_setup.dart';
import '../../utils/log.dart';

/// An [IndexedStack] that builds the open tab first and the others one per
/// frame after that, instead of all five in the first frame.
///
/// Every tab used to build the moment Home appeared: the reader, search,
/// study and settings screens (and the providers they start) all landed in
/// one frame, which is part of why Home froze on launch. Tabs still stay
/// alive once built, and a tab that is opened before its turn is built
/// right away.
class _StaggeredTabStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const _StaggeredTabStack({required this.index, required this.children});

  @override
  State<_StaggeredTabStack> createState() => _StaggeredTabStackState();
}

class _StaggeredTabStackState extends State<_StaggeredTabStack> {
  // Lets Home's own first frames, entrance animations, and initial data
  // settle completely before hidden offscreen tabs start warming up.
  static const _firstDelay = Duration(milliseconds: 1500);
  static const _gap = Duration(milliseconds: 250);

  late final Set<int> _built = {widget.index};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_firstDelay, _buildNext);
  }

  void _buildNext() {
    if (!mounted) return;
    final next = Iterable<int>.generate(widget.children.length)
        .where((i) => !_built.contains(i))
        .firstOrNull;
    if (next == null) return;
    setState(() => _built.add(next));
    // Wait for that tab's frame before starting the next one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _timer = Timer(_gap, _buildNext);
    });
  }

  @override
  void didUpdateWidget(covariant _StaggeredTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _built.add(widget.index);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          if (_built.contains(i))
            TickerMode(enabled: i == widget.index, child: widget.children[i])
          else
            const SizedBox.shrink(),
      ],
    );
  }
}

const double kBottomDockHeight = 64.0;
const double kBottomDockInset = 16.0;
const double kBottomDockGap = 12.0;

class MainNavScreen extends ConsumerWidget {
  const MainNavScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(navProvider);
    final isNavVisible = ref.watch(bottomNavVisibilityProvider);
    final isNavHidden = !isNavVisible;
    final selectedVerses = ref.watch(readSelectionProvider);
    final readLoc = ref.watch(readLocationProvider);
    final screens = [
      const HomeScreen(),
      const ReadScreen(),
      const SearchScreen(),
      const StudyScreenV2(),
      const SettingsScreen(),
    ];

    final appThemeMode = ref.watch(resolvedThemeProvider);

    // Sheet style: a fresh selection pops the compact action sheet. The
    // reader owns the selection state, so we listen rather than poll.
    ref.listen<int>(readSelectionProvider.select((s) => s.length),
        (prev, next) {
      if (next > 0 && (prev ?? 0) == 0) {
        final style =
            ref.read(readSettingsProvider.select((s) => s.verseActionStyle));
        if (style == VerseActionStyle.classic && currentIndex == 1) {
          // Post-frame: the selection rebuild must land first.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) showVerseActionSheet(context, ref);
          });
        }
      }
    });

    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;

          if (!context.mounted) return;

          // Ensure this PopScope only acts if we are truly at the root route.
          // This prevents the exit dialog from firing when popping modal sheets.
          if (ModalRoute.of(context)?.isCurrent != true) {
            return;
          }

          final selectedVerses = ref.read(readSelectionProvider);
          if (selectedVerses.isNotEmpty) {
            ref.read(readSelectionProvider.notifier).clear();
            return;
          }

          // If we are not on the Home tab (0), navigating back should just take us to the previous tab.
          final currentTab = ref.read(navProvider);
          if (currentTab != 0) {
            ref.read(navProvider.notifier).goBack();
            return;
          }

          final shouldExit = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
              return AlertDialog(
                title: Text(dialogContext.l10n.navExitTitle),
                content: Text(dialogContext.l10n.navExitMessage),
                backgroundColor:
                    Theme.of(dialogContext).scaffoldBackgroundColor,
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: Text(dialogContext.l10n.commonCancel,
                        style: TextStyle(
                            color: Theme.of(dialogContext).primaryColor)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: Text(dialogContext.l10n.navExit,
                        style: TextStyle(
                            color: Theme.of(dialogContext).primaryColor)),
                  ),
                ],
              );
            },
          );

          if (shouldExit == true) {
            unawaited(SystemNavigator.pop());
          }
        },
        child: Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              // Narration stays reachable above the dock after the player
              // sheet is dismissed.
              Positioned(
                left: 0,
                right: 0,
                bottom:
                    kBottomDockInset * 2 + kBottomDockHeight + kBottomDockGap,
                child: const MiniAudioPlayer(),
              ),
              _StaggeredTabStack(
                index: currentIndex,
                children: screens.asMap().entries.map((entry) {
                  // The reader's opaque Scaffold supplies its own background.
                  if (entry.value is ReadScreen) return entry.value;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedBackground(
                          appThemeMode: appThemeMode,
                          tabIndex: entry.key,
                        ),
                      ),
                      entry.value,
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Builder(
              builder: (context) {
                final style = ref.watch(
                    readSettingsProvider.select((s) => s.verseActionStyle));
                final isMinimalAction = currentIndex == 1 &&
                    selectedVerses.isNotEmpty &&
                    style == VerseActionStyle.horizontal;
                final isRaindropAction = currentIndex == 1 &&
                    selectedVerses.isNotEmpty &&
                    style == VerseActionStyle.raindrop;
                final effectiveNavHidden =
                    isNavHidden && !isRaindropAction && !isMinimalAction;
                final double rawWidth = MediaQuery.of(context).size.width;
                final double availableWidth = rawWidth > 0 ? rawWidth : 360.0;
                final double maxDockWidth = 450.0;
                final double dockMaxWidth = math.max(
                    250.0,
                    math.min(maxDockWidth,
                        availableWidth - 40 - kBottomDockHeight - 16));
                final double totalExpandedWidth =
                    dockMaxWidth + 12.0 + kBottomDockHeight;
                final double rightOffset =
                    math.max(20.0, (availableWidth - totalExpandedWidth) / 2);
                final double clampedScale = MediaQuery.textScalerOf(context)
                    .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3)
                    .scale(1.0);
                final double dynamicDockHeight =
                    kBottomDockHeight * clampedScale;
                // Only the inline classic expands the dock; the compact
                // sheet and the radial menu leave it at its normal height.
                final double height = (currentIndex == 1 &&
                        selectedVerses.isNotEmpty &&
                        style == VerseActionStyle.classicInline)
                    ? 420.0
                    : dynamicDockHeight;

                return SizedBox(
                  height: height + (kBottomDockInset * 2),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        right: rightOffset,
                        bottom: kBottomDockInset,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            AnimatedOpacity(
                              duration: Motion.of(context, Motion.normal),
                              opacity: effectiveNavHidden ? 0.0 : 1.0,
                              alwaysIncludeSemantics: true,
                              child: IgnorePointer(
                                ignoring: effectiveNavHidden,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    _buildGlassWrapper(
                                      key: const ValueKey(
                                          'unified_bar_container'),
                                      dockMaxWidth: dockMaxWidth,
                                      child: _buildUnifiedDockContent(
                                          context,
                                          ref,
                                          Theme.of(context),
                                          currentIndex,
                                          isRaindropAction,
                                          isMinimalAction),
                                    ),
                                    if ((isMinimalAction || isRaindropAction) &&
                                        selectedVerses.isNotEmpty)
                                      Positioned(
                                        top: -18,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .scaffoldBackgroundColor
                                                .withValues(alpha: 0.9),
                                            borderRadius:
                                                BorderRadius.circular(Radii.md),
                                            border: Border.all(
                                                color: Theme.of(context)
                                                    .primaryColor
                                                    .withValues(alpha: 0.2)),
                                          ),
                                          child: Text(
                                            context.l10n.a11yVersesSelected(
                                                selectedVerses.length),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .primaryColor,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: TypeScale.micro,
                                                  letterSpacing: 0.2,
                                                ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            AnimatedContainer(
                              duration: Motion.of(context, Motion.slow),
                              width: effectiveNavHidden
                                  ? 0.0
                                  : kBottomDockGap, // Collapse the gap too!
                            ),
                            // ── Dynamic Contextual FAB (Right) ──
                            AnimatedScale(
                              scale: (currentIndex == 1 &&
                                      ref
                                              .watch(readSettingsProvider)
                                              .readingViewMode ==
                                          ReadingViewMode.full &&
                                      ref.watch(chromeHiddenProvider))
                                  ? 0.0
                                  : 1.0,
                              duration: Motion.of(
                                  context, const Duration(milliseconds: 300)),
                              curve: Curves.easeOutCubic,
                              child: TweenAnimationBuilder<double>(
                                duration: Motion.of(context, Motion.slow),
                                curve: Curves.easeOutCubic,
                                tween: Tween<double>(
                                  begin: kBottomDockHeight,
                                  end: (currentIndex == 1 &&
                                          selectedVerses.isNotEmpty &&
                                          style ==
                                              VerseActionStyle.classicInline)
                                      ? 400.0
                                      : kBottomDockHeight,
                                ),
                                builder: (context, height, child) {
                                  final bool isClassicAction = currentIndex ==
                                          1 &&
                                      selectedVerses.isNotEmpty &&
                                      style == VerseActionStyle.classicInline;
                                  final bool isRaindropAction =
                                      currentIndex == 1 &&
                                          selectedVerses.isNotEmpty &&
                                          style == VerseActionStyle.raindrop;
                                  return Stack(
                                    alignment: Alignment.bottomRight,
                                    clipBehavior: Clip.none,
                                    children: [
                                      // Expand bounds to catch Top Pill hits
                                      if (isClassicAction)
                                        SizedBox(
                                            width: 250, height: height + 70),

                                      // Expand bounds to catch Raindrop Vertical Pill hits
                                      if (isRaindropAction)
                                        SizedBox(
                                            width: kBottomDockHeight,
                                            height: 300),

                                      // ── Raindrop Vertical Pill ──
                                      if (isRaindropAction)
                                        Positioned(
                                          bottom: kBottomDockHeight +
                                              kBottomDockGap, // Above the FAB
                                          right: 0,
                                          child: BouncyEntrance(
                                            isVisible: true,
                                            delay: const Duration(
                                                milliseconds: 40),
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                Positioned.fill(
                                                  child: GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () {},
                                                  ),
                                                ),
                                                TexturedGlassContainer(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          kBottomDockHeight /
                                                              2),
                                                  padding: EdgeInsets.zero,
                                                  child: SizedBox(
                                                    width: kBottomDockHeight,
                                                    child:
                                                        _buildActionMenuIcons(
                                                            context,
                                                            ref,
                                                            Theme.of(context),
                                                            showCloseIcon:
                                                                false),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                      // ── Classic Top Pill (Verse + Colors) ──
                                      Positioned(
                                        bottom: height + kBottomDockGap,
                                        left: 16,
                                        right: 16,
                                        child: IgnorePointer(
                                          ignoring: !isClassicAction,
                                          child: BouncyEntrance(
                                            isVisible: isClassicAction,
                                            delay: const Duration(
                                                milliseconds: 40),
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                Positioned.fill(
                                                  child: GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap:
                                                        () {}, // Eat taps on the background
                                                  ),
                                                ),
                                                GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTap:
                                                      () {}, // Also eat taps inside the container bounds
                                                  child: TexturedGlassContainer(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            36),
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 16.0,
                                                        vertical: 12.0),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.max,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        // Count sits in a
                                                        // tinted badge: a
                                                        // bare digit read as
                                                        // a stray mark, and a
                                                        // full label does not
                                                        // fit beside 5 dots.
                                                        Container(
                                                          width: 26,
                                                          height: 26,
                                                          alignment:
                                                              Alignment.center,
                                                          decoration:
                                                              BoxDecoration(
                                                            shape:
                                                                BoxShape.circle,
                                                            color: Theme.of(
                                                                    context)
                                                                .primaryColor
                                                                .withValues(
                                                                    alpha:
                                                                        0.14),
                                                          ),
                                                          child: Text(
                                                            '${selectedVerses.length}',
                                                            style: Theme.of(
                                                                    context)
                                                                .textTheme
                                                                .labelSmall
                                                                ?.copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  color: Theme.of(
                                                                          context)
                                                                      .primaryColor,
                                                                ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 8),
                                                        ...List.generate(
                                                            highlightPalette
                                                                .length, (i) {
                                                          final color = AppColors
                                                              .getRenderedHighlightColor(
                                                                  highlightPaletteSwatches[
                                                                      i],
                                                                  Theme.of(
                                                                          context)
                                                                      .brightness,
                                                                  Theme.of(
                                                                          context)
                                                                      .scaffoldBackgroundColor);
                                                          final highlights =
                                                              ref.watch(
                                                                  highlightsProvider);
                                                          final allHaveThisColor =
                                                              selectedVerses
                                                                  .every((v) {
                                                            final refStr =
                                                                generateVerseKey(
                                                                    readLoc
                                                                        .bookName,
                                                                    readLoc
                                                                        .chapter,
                                                                    v);
                                                            return highlights
                                                                    .containsKey(
                                                                        refStr) &&
                                                                highlights[
                                                                        refStr] ==
                                                                    i;
                                                          });

                                                          return _buildColorDot(
                                                            context,
                                                            color,
                                                            label:
                                                                highlightPaletteName(
                                                                    i,
                                                                    context
                                                                        .l10n),
                                                            isSelected:
                                                                allHaveThisColor,
                                                            onTap: () {
                                                              final currentTheme =
                                                                  Theme.of(
                                                                      context);
                                                              Future(() {
                                                                if (!context
                                                                    .mounted) {
                                                                  return;
                                                                }
                                                                ref
                                                                    .read(readSettingsProvider
                                                                        .notifier)
                                                                    .setActiveHighlightColorIndex(
                                                                        i);
                                                                VerseActionLogic.handleHighlight(
                                                                    context,
                                                                    currentTheme,
                                                                    ref,
                                                                    readLoc
                                                                        .bookName,
                                                                    readLoc
                                                                        .chapter,
                                                                    selectedVerses
                                                                        .toList(),
                                                                    i);
                                                              });
                                                            },
                                                          );
                                                        }),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      // ── Morphing FAB / Bottom Pill ──
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {},
                                        child: TexturedGlassContainer(
                                          borderRadius: BorderRadius.circular(
                                              kBottomDockHeight / 2),
                                          padding: EdgeInsets.zero,
                                          child: SizedBox(
                                            width: kBottomDockHeight,
                                            height: height,
                                            child: ClipRect(
                                              child: OverflowBox(
                                                minHeight: kBottomDockHeight,
                                                maxHeight: 400,
                                                alignment:
                                                    Alignment.bottomCenter,
                                                child: AnimatedSwitcher(
                                                  duration: Motion.of(
                                                      context,
                                                      const Duration(
                                                          milliseconds: 300)),
                                                  child: isClassicAction
                                                      ? _buildActionMenuIcons(
                                                          context,
                                                          ref,
                                                          Theme.of(context))
                                                      : SizedBox(
                                                          key: const ValueKey(
                                                              'fab'),
                                                          height:
                                                              kBottomDockHeight,
                                                          child: Center(
                                                            child: IconButton(
                                                              tooltip: _fabTooltip(
                                                                  context,
                                                                  ref,
                                                                  currentIndex,
                                                                  selectedVerses
                                                                      .isNotEmpty),
                                                              icon:
                                                                  AnimatedSwitcher(
                                                                duration: Motion.of(
                                                                    context,
                                                                    const Duration(
                                                                        milliseconds:
                                                                            300)),
                                                                transitionBuilder: (Widget
                                                                        child,
                                                                    Animation<
                                                                            double>
                                                                        animation) {
                                                                  return ScaleTransition(
                                                                    scale:
                                                                        animation,
                                                                    child:
                                                                        RotationTransition(
                                                                      turns: Tween<double>(
                                                                              begin: 0.5,
                                                                              end: 1.0)
                                                                          .animate(animation),
                                                                      child:
                                                                          child,
                                                                    ),
                                                                  );
                                                                },
                                                                child: (currentIndex ==
                                                                            1 &&
                                                                        selectedVerses
                                                                            .isNotEmpty)
                                                                    ? const Icon(
                                                                        Icons
                                                                            .close_rounded,
                                                                        size:
                                                                            28,
                                                                        key: ValueKey(
                                                                            'raindrop_close'))
                                                                    : _buildFabIcon(
                                                                        currentIndex,
                                                                        ref),
                                                              ),
                                                              color: Theme.of(
                                                                      context)
                                                                  .primaryColor,
                                                              onPressed: () {
                                                                if (currentIndex ==
                                                                        1 &&
                                                                    selectedVerses
                                                                        .isNotEmpty) {
                                                                  ref
                                                                      .read(readSelectionProvider
                                                                          .notifier)
                                                                      .clear();
                                                                } else {
                                                                  _handleFabTap(
                                                                      currentIndex,
                                                                      ref,
                                                                      context);
                                                                }
                                                              },
                                                              onLongPress: () {
                                                                if (currentIndex ==
                                                                        1 &&
                                                                    ref
                                                                        .read(
                                                                            readSettingsProvider)
                                                                        .fabLongPressToNav) {
                                                                  HapticFeedback
                                                                      .heavyImpact();
                                                                  ref
                                                                      .read(
                                                                          navMenuTriggerProvider)
                                                                      ?.call();
                                                                }
                                                              },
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
                                  );
                                },
                              ), // TweenAnimationBuilder
                            ), // AnimatedScale
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ));
  }

  /// What the contextual FAB does right now, for its tooltip and screen
  /// reader label (mirrors [_handleFabTap]).
  String _fabTooltip(BuildContext context, WidgetRef ref, int currentIndex,
      bool hasSelection) {
    final l10n = context.l10n;
    if (currentIndex == 1 && hasSelection) return l10n.commonClose;
    return switch (currentIndex) {
      0 => l10n.settingsTitle,
      1 => ref.watch(navHiddenProvider) ? l10n.a11yShowNav : l10n.a11yHideNav,
      2 => l10n.settingsSearchSettings,
      3 => l10n.todayActionSurprise,
      _ => l10n.navHome,
    };
  }

  Widget _buildFabIcon(int currentIndex, WidgetRef ref) {
    if (currentIndex == 0) {
      return const Icon(
        Icons.settings,
        size: 28,
        key: ValueKey('settings_entry'),
      );
    } else if (currentIndex == 4) {
      // Morphing back mark: the settings gear collapses into a back arrow,
      // so leaving Settings reads as "go back" in the same spot.
      return const SettingsBackIcon(key: ValueKey('settings_close'));
    }

    IconData iconData;
    switch (currentIndex) {
      case 1: // Read
        iconData = ref.watch(navHiddenProvider)
            ? Icons.fullscreen_exit_rounded
            : Icons.fullscreen_rounded;
        break;
      case 2: // Search
        iconData = Icons.tune_rounded;
        break;
      case 3: // Study
        iconData = Icons.casino_rounded;
        break;
      default:
        iconData = Icons.add_rounded;
    }
    return Icon(
      iconData,
      key: ValueKey<int>(
          currentIndex * 10 + (ref.watch(navHiddenProvider) ? 1 : 0)),
      size: 24,
    );
  }

  void _changeTab(int index, WidgetRef ref, BuildContext context) {
    HapticFeedback.selectionClick();
    // 1. Clear active verse selection
    ref.read(readSelectionProvider.notifier).clear();
    // 2. Dismiss any active keyboard
    FocusManager.instance.primaryFocus?.unfocus();
    // 3. Clear any transient SnackBars/Banners
    ScaffoldMessenger.of(context).clearSnackBars();

    // Switch tab
    ref.read(navProvider.notifier).setIndex(index);
  }

  void _handleFabTap(int currentIndex, WidgetRef ref, BuildContext context) {
    switch (currentIndex) {
      case 0:
        // Home -> Opens global settings
        _changeTab(4, ref, context);
        break;
      case 1:
        // Read -> Toggle actual visibility
        final isVisuallyHidden = !ref.read(bottomNavVisibilityProvider);
        if (isVisuallyHidden) {
          ref.read(readSettingsProvider.notifier).setManualNavHidden(false);
          ref.read(navHiddenProvider.notifier).set(false);
          ref.read(chromeHiddenProvider.notifier).set(false);
        } else {
          ref.read(readSettingsProvider.notifier).setManualNavHidden(true);
          ref.read(navHiddenProvider.notifier).set(true);
        }
        break;
      case 2:
        // Search tab: open Search Settings
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => const SearchSettingsSheet(),
        );
        break;
      case 3:
        // Study -> I'm Feeling Lucky
        _handleImFeelingLucky(context, ref);
        break;
      case 4:
        // Settings -> Return to the tab Settings was opened from.
        HapticFeedback.selectionClick();
        ref.read(readSelectionProvider.notifier).clear();
        FocusManager.instance.primaryFocus?.unfocus();
        ScaffoldMessenger.of(context).clearSnackBars();
        ref.read(navProvider.notifier).goBack();
        break;
    }
  }

  Widget _buildMorphingSlot(
    BuildContext context,
    WidgetRef ref, {
    required bool isAction,
    required IconData navIcon,
    required IconData navActiveIcon,
    required String navLabel,
    required int navIndex,
    required int currentIndex,
    required IconData actionIcon,
    required String actionLabel,
    required Color actionColor,
    required VoidCallback onActionTap,
    VoidCallback? onActionLongPress,
  }) {
    final theme = Theme.of(context);
    final isActiveNav = navIndex == currentIndex;

    final navColor = isActiveNav
        ? theme.primaryColor
        : theme.colorScheme.onSurface.withValues(alpha: 0.4);

    final currentIcon =
        isAction ? actionIcon : (isActiveNav ? navActiveIcon : navIcon);
    final currentColor = isAction ? actionColor : navColor;
    final currentLabel = isAction ? actionLabel : navLabel;
    final isNavActiveStyle = !isAction && isActiveNav;

    Widget buildIcon() {
      if (!isAction) {
        if (navIndex == 3) {
          return TweenAnimationBuilder<double>(
            duration: Motion.of(context, const Duration(milliseconds: 300)),
            curve: Curves.easeOutCubic,
            tween: Tween<double>(begin: 0.0, end: isActiveNav ? 0.2 : 0.0),
            builder: (context, rotation, child) =>
                Transform.rotate(angle: rotation, child: child),
            child: Icon(Icons.school, color: currentColor, size: 24),
          );
        } else if (navIndex == 2) {
          return TweenAnimationBuilder<double>(
            duration: Motion.of(context, const Duration(milliseconds: 300)),
            curve: Curves.easeOutBack,
            tween: Tween<double>(begin: 1.0, end: isActiveNav ? 1.2 : 1.0),
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Icon(Icons.search, color: currentColor, size: 24),
          );
        }
      }
      return Icon(currentIcon, color: currentColor, size: 24);
    }

    void activate() {
      if (isAction) {
        onActionTap();
      } else {
        _changeTab(navIndex, ref, context);
      }
    }

    return Expanded(
      child: Semantics(
        button: true,
        selected: isNavActiveStyle,
        child: GestureDetector(
          onTap: activate,
          onLongPress: isAction ? onActionLongPress : null,
          behavior: HitTestBehavior.opaque,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration:
                        Motion.of(context, const Duration(milliseconds: 300)),
                    transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        alwaysIncludeSemantics: true,
                        child: child),
                    child: KeyedSubtree(
                      key: ValueKey(
                          '${isAction ? 'action' : 'nav'}_$currentIcon'),
                      child: buildIcon(),
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedSwitcher(
                    duration:
                        Motion.of(context, const Duration(milliseconds: 300)),
                    transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        alwaysIncludeSemantics: true,
                        child: child),
                    child: Text(
                      currentLabel,
                      key: ValueKey(currentLabel),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontFamily: 'Inter',
                        color: currentColor,
                        fontWeight: isNavActiveStyle
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionIcon(
      IconData icon, String tooltip, Color color, VoidCallback onTap) {
    return ActionIcon(
      icon: icon,
      tooltip: tooltip,
      color: color,
      onTap: onTap,
      size: 24,
    );
  }

  Widget _buildColorDot(BuildContext context, Color color,
      {required String label, bool isSelected = false, VoidCallback? onTap}) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // 44 dp hit area (5 swatches must fit a narrow phone); the dot
        // itself stays 20 dp.
        child: Container(
          width: kMinTouchTarget - 4,
          height: kMinTouchTarget - 4,
          alignment: Alignment.center,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.8),
              shape: BoxShape.circle,
              // Highlight swatch ring: white reads against every swatch
              // colour, so it stays fixed across themes.
              border: Border.all(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.35),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                          color: color.withValues(alpha: 0.4),
                          blurRadius: 4,
                          spreadRadius: 2)
                    ]
                  : [
                      BoxShadow(
                          color: context.palette.shadow,
                          blurRadius: 4,
                          spreadRadius: 1)
                    ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionMenuIcons(
      BuildContext context, WidgetRef ref, ThemeData theme,
      {bool showCloseIcon = true}) {
    final readLoc = ref.watch(readLocationProvider);
    final selectedVerses = ref.watch(readSelectionProvider);
    final bookmarks = ref.watch(bookmarksProvider);

    return Padding(
      key: const ValueKey('action_menu_icons'),
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildActionIcon(
            selectedVerses.every((v) => bookmarks.contains(
                    generateVerseKey(readLoc.bookName, readLoc.chapter, v)))
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            context.l10n.readActionBookmark,
            selectedVerses.every((v) => bookmarks.contains(
                    generateVerseKey(readLoc.bookName, readLoc.chapter, v)))
                ? theme.primaryColor
                : theme.colorScheme.onSurface,
            () {
              VerseActionLogic.handleBookmark(context, theme, ref,
                  readLoc.bookName, readLoc.chapter, selectedVerses.toList());
              ref.read(readSelectionProvider.notifier).clear();
            },
          ),
          const SizedBox(height: 2),
          _buildActionIcon(
            Icons.copy_rounded,
            context.l10n.commonCopy,
            theme.colorScheme.onSurface,
            () {
              VerseActionLogic.handleCopy(context, ref, readLoc.bookName,
                  readLoc.chapter, selectedVerses.toList());
              ref.read(readSelectionProvider.notifier).clear();
            },
          ),
          const SizedBox(height: 2),
          _buildActionIcon(
            Icons.note_add_outlined,
            context.l10n.readActionNote,
            theme.colorScheme.onSurface,
            () async {
              await VerseActionLogic.handleNote(context, ref, theme,
                  readLoc.bookName, readLoc.chapter, selectedVerses.toList());
              ref.read(readSelectionProvider.notifier).clear();
            },
          ),
          const SizedBox(height: 2),
          _buildActionIcon(
            Icons.lightbulb_outline_rounded,
            context.l10n.readActionCommentary,
            theme.colorScheme.onSurface,
            () {
              VerseActionLogic.handleCommentary(context, ref, readLoc.bookName,
                  readLoc.chapter, 1, selectedVerses.toList());
            },
          ),
          const SizedBox(height: 2),
          _buildActionIcon(
            Icons.ios_share_rounded,
            context.l10n.commonShare,
            theme.colorScheme.onSurface,
            () async {
              await VerseActionLogic.handleShare(context, ref, readLoc.bookName,
                  readLoc.chapter, selectedVerses.toList());
              ref.read(readSelectionProvider.notifier).clear();
            },
          ),
          if (showCloseIcon) ...[
            const SizedBox(height: 2),
            IconButton(
              tooltip: context.l10n.commonClose,
              icon: const Icon(Icons.close_rounded, size: 20),
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              onPressed: () => ref.read(readSelectionProvider.notifier).clear(),
            ),
          ],
        ],
      ),
    );
  }

  void _handleImFeelingLucky(BuildContext context, WidgetRef ref) {
    final availableVerses =
        ref.read(commentaryProvider.notifier).versesWithCommentary;

    if (availableVerses.isNotEmpty) {
      final randomVerse =
          availableVerses[math.Random().nextInt(availableVerses.length)];

      final lastSpaceIdx = randomVerse.lastIndexOf(' ');
      if (lastSpaceIdx == -1) return; // malformed reference guard

      final bookName = randomVerse.substring(0, lastSpaceIdx);
      final refParts = randomVerse.substring(lastSpaceIdx + 1).split(':');
      if (refParts.length < 2) return; // must have chapter:verse

      final chapter = int.tryParse(refParts[0]);
      final verseNum = int.tryParse(refParts[1]);
      if (chapter == null || verseNum == null) return; // non-numeric guard

      final flatChapters = ref.read(flatChaptersProvider);
      try {
        final fc = flatChapters.firstWhere(
            (c) => c.book.name == bookName && c.chapter.number == chapter);

        // Guard: verse index must be within the chapter's verse list.
        if (verseNum < 1 || verseNum > fc.chapter.verses.length) return;

        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => const CastingLotsDialog(),
        ).then((_) {
          if (!context.mounted) return;

          HapticFeedback.selectionClick();
          // Just push the VerseDetailScreen without switching the active tab.
          ref.read(readLocationProvider.notifier).updateLocation(
                bookAbbrev: fc.book.abbreviation,
                bookName: bookName,
                chapter: chapter,
                verse: verseNum,
              );
          ref
              .read(activeStudyVerseProvider.notifier)
              .setVerse('$bookName $chapter:$verseNum');

          Navigator.of(context).push(CupertinoPageRoute<void>(
              builder: (_) => Scaffold(
                    body: CommentaryView(
                      book: bookName,
                      chapter: chapter,
                      verse: verseNum,
                      verseText: fc.chapter.verses[verseNum - 1].text,
                      isCompact: false,
                    ),
                  )));
        });
      } catch (e, st) {
        logDebug('Casting lots error: $e\n$st');
        reportNonFatal('cast lots', code: e.runtimeType.toString());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.navCastLotsError),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Widget _buildUnifiedDockContent(
      BuildContext context,
      WidgetRef ref,
      ThemeData theme,
      int currentIndex,
      bool isRaindropAction,
      bool isMinimalAction) {
    if (isRaindropAction) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 0.0),
        child: _buildRaindropColorRow(context, ref, theme),
      );
    }

    final readLoc = ref.watch(readLocationProvider);
    final selectedVerses = ref.watch(readSelectionProvider);
    final targetVerses = selectedVerses.toList();
    final chapterNum = readLoc.chapter;
    final bookName = readLoc.bookName;
    final actionIconColor = theme.colorScheme.onSurface.withValues(alpha: 0.85);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double hPad = constraints.maxWidth < 280 ? 8.0 : 24.0;
        return SafeArea(
          bottom: true,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: hPad),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              child: Row(
                key: const ValueKey('unified_tabs'),
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMorphingSlot(
                    context,
                    ref,
                    isAction: isMinimalAction,
                    navIcon: Icons.home_outlined,
                    navActiveIcon: Icons.home,
                    navLabel: context.l10n.navHome,
                    navIndex: 0,
                    currentIndex: currentIndex,
                    actionIcon: Icons.copy_rounded,
                    actionLabel: context.l10n.commonCopy,
                    actionColor: actionIconColor,
                    onActionTap: () {
                      VerseActionLogic.handleCopy(
                          context, ref, bookName, chapterNum, targetVerses);
                      ref.read(readSelectionProvider.notifier).clear();
                    },
                  ),
                  _buildMorphingSlot(
                    context,
                    ref,
                    isAction: isMinimalAction,
                    navIcon: Icons.menu_book_outlined,
                    navActiveIcon: Icons.menu_book,
                    navLabel: context.l10n.navRead,
                    navIndex: 1,
                    currentIndex: currentIndex,
                    actionIcon: Icons.note_add_outlined,
                    actionLabel: context.l10n.readActionNotes,
                    actionColor: actionIconColor,
                    onActionTap: () async {
                      await VerseActionLogic.handleNote(context, ref, theme,
                          bookName, chapterNum, targetVerses);
                      ref.read(readSelectionProvider.notifier).clear();
                    },
                  ),
                  _buildMorphingSlot(context, ref,
                      isAction: isMinimalAction,
                      navIcon: Icons.school_outlined,
                      navActiveIcon: Icons.school,
                      navLabel: context.l10n.navStudy,
                      navIndex: 3,
                      currentIndex: currentIndex,
                      actionIcon: Icons.highlight_rounded,
                      actionLabel: context.l10n.readActionHighlight,
                      actionColor: actionIconColor, onActionTap: () {
                    VerseActionLogic.handleHighlightInteraction(
                      context: context,
                      ref: ref,
                      theme: theme,
                      bookAbbrev: readLoc.bookAbbrev,
                      chapterNum: chapterNum,
                      targetVerses: targetVerses,
                      isLongPress: false,
                      onClearSelection: () =>
                          ref.read(readSelectionProvider.notifier).clear(),
                    );
                  }, onActionLongPress: () {
                    VerseActionLogic.handleHighlightInteraction(
                      context: context,
                      ref: ref,
                      theme: theme,
                      bookAbbrev: readLoc.bookAbbrev,
                      chapterNum: chapterNum,
                      targetVerses: targetVerses,
                      isLongPress: true,
                      onClearSelection: () =>
                          ref.read(readSelectionProvider.notifier).clear(),
                    );
                  }),
                  _buildMorphingSlot(
                    context,
                    ref,
                    isAction: isMinimalAction,
                    navIcon: Icons.search,
                    navActiveIcon: Icons.search,
                    navLabel: context.l10n.navSearch,
                    navIndex: 2,
                    currentIndex: currentIndex,
                    actionIcon: Icons.ios_share_rounded,
                    actionLabel: context.l10n.commonShare,
                    actionColor: actionIconColor,
                    onActionTap: () async {
                      await VerseActionLogic.handleShare(
                          context, ref, bookName, chapterNum, targetVerses);
                      ref.read(readSelectionProvider.notifier).clear();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGlassWrapper(
      {required Key key, required double dockMaxWidth, required Widget child}) {
    return TweenAnimationBuilder<BorderRadius?>(
      key: key,
      duration: Motion.slow, // begin == end: never animates
      curve: Curves.easeOutCubic,
      tween: BorderRadiusTween(
        begin: BorderRadius.circular(kBottomDockHeight / 2),
        end: BorderRadius.circular(kBottomDockHeight / 2),
      ),
      builder: (context, radius, childWidget) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
                child: GestureDetector(
                    behavior: HitTestBehavior.opaque, onTap: () {})),
            TexturedGlassContainer(
              borderRadius:
                  radius ?? BorderRadius.circular(kBottomDockHeight / 2),
              padding: EdgeInsets.zero,
              child: childWidget!,
            ),
          ],
        );
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: kBottomDockHeight),
        width: dockMaxWidth,
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: dockMaxWidth,
          child: child,
        ),
      ),
    );
  }

  Widget _buildColorDotRow(BuildContext context, WidgetRef ref,
      {List<int>? displayOrder}) {
    final theme = Theme.of(context);
    final readLoc = ref.watch(readLocationProvider);
    final selectedVerses = ref.watch(readSelectionProvider);
    final highlights = ref.watch(highlightsProvider);
    final order =
        displayOrder ?? List.generate(highlightPalette.length, (i) => i);

    return Padding(
      padding: const EdgeInsets.only(left: 16.0, right: 64.0),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(order.length, (i) {
          final paletteIndex = order[i];
          final allHaveThisColor = selectedVerses.isNotEmpty &&
              selectedVerses.every((v) {
                final refStr =
                    generateVerseKey(readLoc.bookName, readLoc.chapter, v);
                return highlights.containsKey(refStr) &&
                    highlights[refStr] == paletteIndex;
              });

          return _buildColorDot(
            context,
            AppColors.getRenderedHighlightColor(
                highlightPaletteSwatches[paletteIndex],
                theme.brightness,
                theme.scaffoldBackgroundColor),
            label: highlightPaletteName(paletteIndex, context.l10n),
            isSelected: allHaveThisColor,
            onTap: () {
              Future(() {
                if (!context.mounted) return;
                ref
                    .read(readSettingsProvider.notifier)
                    .setActiveHighlightColorIndex(paletteIndex);

                final targetVerses = ref.read(readSelectionProvider).toList();
                VerseActionLogic.handleHighlight(
                    context,
                    theme,
                    ref,
                    readLoc.bookName,
                    readLoc.chapter,
                    targetVerses,
                    paletteIndex);
                ref.read(readSelectionProvider.notifier).clear();
              });
            },
          );
        }),
      ),
    );
  }

  Widget _buildRaindropColorRow(
      BuildContext context, WidgetRef ref, ThemeData theme) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kBottomDockHeight),
      child: Center(
        child: _buildColorDotRow(context, ref),
      ),
    );
  }
}

class CastingLotsDialog extends StatefulWidget {
  const CastingLotsDialog({super.key});

  @override
  State<CastingLotsDialog> createState() => _CastingLotsDialogState();
}

class _CastingLotsDialogState extends State<CastingLotsDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _rotation;
  late final Animation<double> _scale;
  late final Animation<double> _ring;
  late final Animation<double> _labelFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Motion.slow * 2,
    );

    _rotation = Tween<double>(begin: 0, end: 4 * math.pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    _scale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.65, end: 1.2)
              .chain(CurveTween(curve: Curves.easeOutBack)),
          weight: 35),
      TweenSequenceItem(
          tween: Tween(begin: 1.2, end: 1.0)
              .chain(CurveTween(curve: Curves.bounceOut)),
          weight: 65),
    ]).animate(_controller);

    _ring = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.75, curve: Curves.easeOutCubic),
    );

    _labelFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.6, curve: Curves.easeOut),
    );

    _controller.forward().then((_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final palette = context.palette;
    // Reduced motion: the dialog still shows for its time, but the die
    // stays still and the label appears at once.
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final badgeSize = Space.huge * 1.5;

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.xxxl,
          vertical: Space.xxl,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: Radii.all(Radii.xxl),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: Space.xxl,
              offset: const Offset(0, Space.sm),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: Space.huge * 2,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  if (reduceMotion) return Center(child: child);
                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: 0.85 + _ring.value * 0.85,
                        child: Opacity(
                          opacity: (1 - _ring.value) * 0.45,
                          child: Container(
                            width: badgeSize,
                            height: badgeSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: accent),
                            ),
                          ),
                        ),
                      ),
                      Transform.scale(
                        scale: _scale.value,
                        child: Transform.rotate(
                          angle: _rotation.value,
                          child: child,
                        ),
                      ),
                    ],
                  );
                },
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.12),
                  ),
                  child: Icon(
                    Icons.casino_rounded,
                    size: Space.huge,
                    color: accent,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.lg),
            FadeTransition(
              opacity: reduceMotion
                  ? const AlwaysStoppedAnimation<double>(1)
                  : _labelFade,
              child: Text(
                context.l10n.navCastingLots,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
