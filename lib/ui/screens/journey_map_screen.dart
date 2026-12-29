import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/localized_book_names.dart';
import '../../l10n/l10n.dart';
import '../../state/reading_plan_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/design_tokens.dart';
import '../widgets/plan_flow.dart';
import '../widgets/state_views.dart';

class JourneyMapScreen extends ConsumerStatefulWidget {
  final String planId;
  const JourneyMapScreen({super.key, required this.planId});

  @override
  ConsumerState<JourneyMapScreen> createState() => _JourneyMapScreenState();
}

class _JourneyMapScreenState extends ConsumerState<JourneyMapScreen> {
  PageController? _pageController;
  int _currentWeek = 1;
  bool _initialized = false;

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _goToWeek(int page) {
    final ctrl = _pageController;
    if (ctrl == null || !ctrl.hasClients) return;
    ctrl.animateToPage(
      page,
      duration: Motion.of(context, Motion.normal),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final planState = ref.watch(readingPlanProvider(widget.planId));
    final theme = Theme.of(context);

    if (planState.isLoading) {
      return const Scaffold(body: LoadingView());
    }

    final totalDays = planState.planData.length;
    final totalWeeks = (totalDays / 7).ceil();
    if (totalWeeks == 0) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        ),
        body: Center(child: Text(context.l10n.plansNoReadingsYet)),
      );
    }

    final currentDay = planState.currentDay > 0 ? planState.currentDay : 1;
    final initialWeek = ((currentDay - 1) / 7).floor().clamp(0, totalWeeks - 1);

    if (!_initialized) {
      _initialized = true;
      _pageController = PageController(initialPage: initialWeek);
      _currentWeek = initialWeek + 1;
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          context.l10n.studyWeekN(_currentWeek),
          style: theme.textTheme.titleMedium?.copyWith(
            fontFamily: 'EB Garamond',
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          IconButton(
            tooltip: context.l10n.plansPreviousWeek,
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed:
                _currentWeek > 1 ? () => _goToWeek(_currentWeek - 2) : null,
          ),
          IconButton(
            tooltip: context.l10n.plansNextWeek,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: _currentWeek < totalWeeks
                ? () => _goToWeek(_currentWeek)
                : null,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentWeek = index + 1;
              });
            },
            itemCount: totalWeeks,
            itemBuilder: (context, weekIndex) {
              final startDay = weekIndex * 7;
              final daysInWeek =
                  (startDay + 7 <= totalDays) ? 7 : totalDays - startDay;
              final weekDays =
                  planState.planData.sublist(startDay, startDay + daysInWeek);

              return _WeeklyJourneyPath(
                weekDays: weekDays,
                planState: planState,
                theme: theme,
                planId: widget.planId,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WeeklyJourneyPath extends StatelessWidget {
  final List<PlanDayData> weekDays;
  final ReadingPlanState planState;
  final ThemeData theme;
  final String planId;

  const _WeeklyJourneyPath({
    required this.weekDays,
    required this.planState,
    required this.theme,
    required this.planId,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      children: [
        CustomPaint(
          painter: _JourneyPathPainter(
            weekDays: weekDays,
            planState: planState,
            theme: theme,
          ),
          child: Column(
            children: [
              for (var index = 0; index < weekDays.length; index++)
                Builder(builder: (context) {
                  final dayData = weekDays[index];
                  final isLeft = index % 2 == 0;
                  final isCompleted = planState.isDayComplete(dayData.day);
                  final isToday = planState.currentDay == dayData.day;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 64),
                    child: Row(
                      mainAxisAlignment: isLeft
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.end,
                      children: [
                        if (!isLeft) const Spacer(),
                        _buildNode(context, dayData, isCompleted, isToday),
                        if (isLeft) const Spacer(),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNode(BuildContext context, PlanDayData dayData, bool isCompleted,
      bool isToday) {
    final bool isMilestone = dayData.day % 7 == 0;
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final displayTitle = dayData.title == 'Day ${dayData.day}'
        ? l10n.plansDayN(dayData.day)
        : localizedReference(dayData.title, lang);
    var semanticLabel = displayTitle;
    if (isCompleted) {
      semanticLabel = l10n.plansCalendarDayComplete(semanticLabel);
    }
    if (isToday) semanticLabel = l10n.plansCalendarDayToday(semanticLabel);

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => openPlanDay(context, planId, dayData.day),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: 80,
                height: 80, // fixed height helps path calculation
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.goldAccent
                      : (isToday
                          ? AppColors.goldAccent.withValues(alpha: 0.15)
                          : theme.colorScheme.surface),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: isCompleted
                          ? AppColors.goldAccent.withValues(alpha: 0.4)
                          : (isToday
                              ? AppColors.goldAccent.withValues(alpha: 0.4)
                              : theme.shadowColor.withValues(alpha: 0.05)),
                      blurRadius: isToday ? 20 : 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                  border: Border.all(
                    color: isCompleted
                        ? AppColors.goldAccent
                        : (isToday
                            ? AppColors.goldAccent
                            : theme.dividerColor.withValues(alpha: 0.15)),
                    width: isCompleted ? 0 : 4,
                  ),
                ),
                child: Center(
                  child: isCompleted
                      ? Icon(
                          isMilestone
                              ? Icons.emoji_events_rounded
                              : Icons.check_rounded,
                          // Fixed: icon on the fixed gold completed-day badge.
                          color: Colors.white,
                          size: 40)
                      : (isMilestone
                          ? Icon(Icons.emoji_events_rounded,
                              color: isToday
                                  ? AppColors.goldAccent
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.3),
                              size: 36)
                          : Text(
                              '${dayData.day}',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: isToday
                                    ? AppColors.goldAccent
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.4),
                                fontWeight: FontWeight.bold,
                              ),
                            )),
                ),
              ),
              // Labels used to be squeezed into the 80dp circle's width, so a
              // real day title ("Song of Solomon 1:1-4:15, 2 Corinthians
              // 8:16-24 (+2 more)") wrapped into a tall block that painted
              // over the node and its neighbours. Give the label the width the
              // path actually leaves (120dp, centred on the node, on screen at
              // both edges), sit it under the circle, and clamp to two lines.
              Positioned(
                left: -20,
                top: 84,
                width: 120,
                child: Text(
                  displayTitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: (isToday || isCompleted)
                        ? AppColors.goldAccent
                        : theme.colorScheme.onSurface.withValues(alpha: 0.5),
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

class _JourneyPathPainter extends CustomPainter {
  final List<PlanDayData> weekDays;
  final ReadingPlanState planState;
  final ThemeData theme;

  _JourneyPathPainter({
    required this.weekDays,
    required this.planState,
    required this.theme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double nodeHeight = 80.0;
    const double nodeMargin = 64.0;
    const double totalHeightPerItem = nodeHeight + nodeMargin;

    const double leftX = 40.0; // half node width (padded by parent scroll view)
    final double rightX = size.width - leftX;

    if (weekDays.length <= 1) return;

    for (int i = 0; i < weekDays.length - 1; i++) {
      final isLeft = i % 2 == 0;
      final startY = (i * totalHeightPerItem) + (nodeHeight / 2);
      final endY = ((i + 1) * totalHeightPerItem) + (nodeHeight / 2);

      final currentX = isLeft ? leftX : rightX;
      final nextX = isLeft ? rightX : leftX;

      final path = Path();
      path.moveTo(currentX, startY);

      // Control points for a smooth S-curve
      path.cubicTo(
        currentX,
        startY + (nodeMargin / 2),
        nextX,
        endY - (nodeMargin / 2),
        nextX,
        endY,
      );

      // A segment is completed if the origin node is completed
      final isSegmentCompleted = planState.isDayComplete(weekDays[i].day);

      final paint = Paint()
        ..color = isSegmentCompleted
            ? AppColors.goldAccent
            : theme.dividerColor.withValues(alpha: 0.1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _JourneyPathPainter oldDelegate) =>
      oldDelegate.weekDays != weekDays || oldDelegate.planState != planState;
}
