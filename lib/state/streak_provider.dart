import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local_storage/preferences_service.dart';

/// Consecutive-day counters for the Home card.
///
/// These count *app-use* days (the day the app was opened), not completed
/// readings; plan-level reading streaks live on `ReadingPlanState`.
class StreakState {
  final int consecutiveDays;
  final int distinctDaysThisYear;

  /// Whether the app has been opened today.
  final bool openedToday;

  int get count => consecutiveDays;
  bool get readToday => openedToday;

  const StreakState({
    required this.consecutiveDays,
    required this.distinctDaysThisYear,
    this.openedToday = false,
  });
}

class StreakNotifier extends Notifier<StreakState> {
  @override
  StreakState build() {
    final prefs = ref.watch(preferencesProvider);
    return calculateStreak(prefs.getAppUsageDates());
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Zero-padded ISO calendar date (`YYYY-MM-DD`), matching Firestore rules.
  static String formatDateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Parses `YYYY-MM-DD` and legacy unpadded `YYYY-M-D` strings.
  static DateTime? parseDateKey(String raw) {
    final trimmed = raw.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return _dateOnly(iso);
    final parts = trimmed.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    return dt;
  }

  /// Normalizes a date string to `YYYY-MM-DD`, or null if unparseable.
  static String? normalizeDateKey(String raw) {
    final parsed = parseDateKey(raw);
    return parsed == null ? null : formatDateKey(parsed);
  }

  /// Counts the streak from [rawDates] (`yyyy-MM-dd`), optionally at a fixed
  /// [now] for tests.
  ///
  /// Dates are walked by calendar day (`day - 1`) rather than by subtracting
  /// a 24-hour duration: across a DST shift the latter lands at 23:00 the
  /// previous day and the streak read as broken. Duplicates, out-of-order
  /// entries and unparseable strings are tolerated.
  static StreakState calculateStreak(List<String> rawDates, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final byDay = <String, DateTime>{};
    for (final raw in rawDates) {
      final parsed = parseDateKey(raw);
      if (parsed == null) continue;
      byDay[formatDateKey(parsed)] = parsed;
    }

    final daysThisYear = byDay.values.where((d) => d.year == today.year).length;
    if (byDay.isEmpty) {
      return StreakState(consecutiveDays: 0, distinctDaysThisYear: 0);
    }

    final openedToday = byDay.containsKey(formatDateKey(today));
    // Yesterday still counts: the streak only breaks once a whole day passes
    // with no activity.
    var cursor =
        openedToday ? today : DateTime(today.year, today.month, today.day - 1);
    if (!byDay.containsKey(formatDateKey(cursor))) {
      return StreakState(
        consecutiveDays: 0,
        distinctDaysThisYear: daysThisYear,
        openedToday: openedToday,
      );
    }

    var consecutive = 0;
    while (byDay.containsKey(formatDateKey(cursor))) {
      consecutive++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    return StreakState(
      consecutiveDays: consecutive,
      distinctDaysThisYear: daysThisYear,
      openedToday: openedToday,
    );
  }

  void markAppOpenedToday({DateTime? now}) {
    final prefs = ref.read(preferencesProvider);
    final usageDates = prefs.getAppUsageDates();
    final today = formatDateKey(_dateOnly(now ?? DateTime.now()));
    final normalized = <String>{
      for (final raw in usageDates)
        if (normalizeDateKey(raw) case final key?) key,
    };
    final needsNormalization = usageDates.length != normalized.length ||
        !usageDates.every(normalized.contains);

    if (normalized.add(today) || needsNormalization) {
      final updatedDates = normalized.toList()..sort();
      prefs.saveAppUsageDates(updatedDates);
      state = calculateStreak(updatedDates, now: now);
    }
  }

  // Kept for call sites that mark a completed reading as activity; recorded
  // days stay app-use days, which is what the Home streak displays.
  void markReadToday() {
    markAppOpenedToday();
  }
}

final streakProvider = NotifierProvider<StreakNotifier, StreakState>(() {
  return StreakNotifier();
});
