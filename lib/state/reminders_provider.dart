import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/local_storage/preferences_service.dart';
import '../services/notification_service.dart';
import '../utils/log.dart';

class RemindersState {
  final bool sabbathEnabled;
  final double? sabbathLat;
  final double? sabbathLng;
  final String? sabbathLocationName;

  final bool dailyEnabled;
  final int dailyHour;
  final int dailyMinute;

  final bool customWeeklyEnabled;
  final int customWeeklyDay;
  final int customWeeklyHour;
  final int customWeeklyMinute;

  final bool prayerEnabled;
  final int prayerHour;
  final int prayerMinute;

  RemindersState({
    required this.sabbathEnabled,
    this.sabbathLat,
    this.sabbathLng,
    this.sabbathLocationName,
    required this.dailyEnabled,
    required this.dailyHour,
    required this.dailyMinute,
    required this.customWeeklyEnabled,
    required this.customWeeklyDay,
    required this.customWeeklyHour,
    required this.customWeeklyMinute,
    required this.prayerEnabled,
    required this.prayerHour,
    required this.prayerMinute,
  });

  RemindersState copyWith({
    bool? sabbathEnabled,
    double? sabbathLat,
    double? sabbathLng,
    String? sabbathLocationName,
    bool? dailyEnabled,
    int? dailyHour,
    int? dailyMinute,
    bool? customWeeklyEnabled,
    int? customWeeklyDay,
    int? customWeeklyHour,
    int? customWeeklyMinute,
    bool? prayerEnabled,
    int? prayerHour,
    int? prayerMinute,
  }) {
    return RemindersState(
      sabbathEnabled: sabbathEnabled ?? this.sabbathEnabled,
      sabbathLat: sabbathLat ?? this.sabbathLat,
      sabbathLng: sabbathLng ?? this.sabbathLng,
      sabbathLocationName: sabbathLocationName ?? this.sabbathLocationName,
      dailyEnabled: dailyEnabled ?? this.dailyEnabled,
      dailyHour: dailyHour ?? this.dailyHour,
      dailyMinute: dailyMinute ?? this.dailyMinute,
      customWeeklyEnabled: customWeeklyEnabled ?? this.customWeeklyEnabled,
      customWeeklyDay: customWeeklyDay ?? this.customWeeklyDay,
      customWeeklyHour: customWeeklyHour ?? this.customWeeklyHour,
      customWeeklyMinute: customWeeklyMinute ?? this.customWeeklyMinute,
      prayerEnabled: prayerEnabled ?? this.prayerEnabled,
      prayerHour: prayerHour ?? this.prayerHour,
      prayerMinute: prayerMinute ?? this.prayerMinute,
    );
  }
}

class RemindersNotifier extends Notifier<RemindersState> {
  @override
  RemindersState build() {
    final prefs = ref.watch(preferencesProvider);

    final initial = RemindersState(
      sabbathEnabled: prefs.getSabbathReminderEnabled(),
      sabbathLat: prefs.getSabbathLocationLat(),
      sabbathLng: prefs.getSabbathLocationLng(),
      sabbathLocationName: prefs.getSabbathLocationName(),
      dailyEnabled: prefs.getDailyReminderEnabled(),
      dailyHour: prefs.getDailyReminderHour(),
      dailyMinute: prefs.getDailyReminderMinute(),
      customWeeklyEnabled: prefs.getCustomWeeklyEnabled(),
      customWeeklyDay: prefs.getCustomWeeklyDay(),
      customWeeklyHour: prefs.getCustomWeeklyHour(),
      customWeeklyMinute: prefs.getCustomWeeklyMinute(),
      // Use fallback defaults for prayer if missing in prefs
      prayerEnabled: prefs.getPrayerReminderEnabled(),
      prayerHour: prefs.getPrayerReminderHour(),
      prayerMinute: prefs.getPrayerReminderMinute(),
    );

    // Only initialize NotificationService (and parse the IANA timezone DB)
    // during build when at least one reminder is already active. Otherwise,
    // initialization happens lazily when a reminder is enabled.
    if (initial.dailyEnabled ||
        initial.prayerEnabled ||
        initial.customWeeklyEnabled ||
        initial.sabbathEnabled) {
      final ns = ref.read(notificationServiceProvider);
      unawaited(ns.initialize().then((_) async {
        if (!ref.mounted) return;
        // Read current state instead of initial, in case the user toggled
        // Sabbath off before NotificationService finished initializing.
        final current = state;
        // Refresh the rolling 4-week Sabbath sunset window on startup.
        if (current.sabbathEnabled &&
            current.sabbathLat != null &&
            current.sabbathLng != null) {
          await ns.scheduleSabbathReminder(
            current.sabbathLat!,
            current.sabbathLng!,
            askPermission: false,
          );
        }
      }).catchError((Object e) {
        logDebug('notification init failed (non-fatal): $e');
      }));
    }

    return initial;
  }

  void toggleSabbath(bool value) {
    state = state.copyWith(sabbathEnabled: value);
    ref.read(preferencesProvider).setSabbathReminderEnabled(value);
    _syncSabbathSchedule();
  }

  void setSabbathLocation(String name, double lat, double lng) {
    state = state.copyWith(
      sabbathLocationName: name,
      sabbathLat: lat,
      sabbathLng: lng,
    );
    ref.read(preferencesProvider).setSabbathLocationName(name);
    ref.read(preferencesProvider).setSabbathLocationLat(lat);
    ref.read(preferencesProvider).setSabbathLocationLng(lng);
    _syncSabbathSchedule();
  }

  void _syncSabbathSchedule() {
    final ns = ref.read(notificationServiceProvider);
    if (state.sabbathEnabled &&
        state.sabbathLat != null &&
        state.sabbathLng != null) {
      ns.scheduleSabbathReminder(state.sabbathLat!, state.sabbathLng!);
    } else {
      ns.cancelSabbathReminders();
    }
  }

  void toggleDaily(bool value) {
    state = state.copyWith(dailyEnabled: value);
    ref.read(preferencesProvider).setDailyReminderEnabled(value);
    _syncDailySchedule();
  }

  void setDailyTime(int hour, int minute) {
    state = state.copyWith(dailyHour: hour, dailyMinute: minute);
    ref.read(preferencesProvider).setDailyReminderHour(hour);
    ref.read(preferencesProvider).setDailyReminderMinute(minute);
    _syncDailySchedule();
  }

  void _syncDailySchedule() {
    final ns = ref.read(notificationServiceProvider);
    if (state.dailyEnabled) {
      ns.scheduleDailyReminder(state.dailyHour, state.dailyMinute);
    } else {
      ns.cancelDailyReminder();
    }
  }

  void toggleCustomWeekly(bool value) {
    state = state.copyWith(customWeeklyEnabled: value);
    ref.read(preferencesProvider).setCustomWeeklyEnabled(value);
    _syncWeeklySchedule();
  }

  void setCustomWeeklyTime(int day, int hour, int minute) {
    state = state.copyWith(
        customWeeklyDay: day,
        customWeeklyHour: hour,
        customWeeklyMinute: minute);
    ref.read(preferencesProvider).setCustomWeeklyDay(day);
    ref.read(preferencesProvider).setCustomWeeklyHour(hour);
    ref.read(preferencesProvider).setCustomWeeklyMinute(minute);
    _syncWeeklySchedule();
  }

  void _syncWeeklySchedule() {
    final ns = ref.read(notificationServiceProvider);
    if (state.customWeeklyEnabled) {
      ns.scheduleWeeklyReminder(state.customWeeklyDay, state.customWeeklyHour,
          state.customWeeklyMinute);
    } else {
      ns.cancelWeeklyReminder();
    }
  }

  void togglePrayer(bool value) {
    state = state.copyWith(prayerEnabled: value);
    ref.read(preferencesProvider).setPrayerReminderEnabled(value);
    _syncPrayerSchedule();
  }

  void setPrayerTime(int hour, int minute) {
    state = state.copyWith(prayerHour: hour, prayerMinute: minute);
    ref.read(preferencesProvider).setPrayerReminderHour(hour);
    ref.read(preferencesProvider).setPrayerReminderMinute(minute);
    _syncPrayerSchedule();
  }

  void _syncPrayerSchedule() {
    final ns = ref.read(notificationServiceProvider);
    if (state.prayerEnabled) {
      ns.schedulePrayerReminder(state.prayerHour, state.prayerMinute);
    } else {
      ns.cancelPrayerReminder();
    }
  }

  /// Re-schedules every enabled reminder so its text follows the current
  /// interface language. Never asks for permission and never throws: a
  /// reminder that can't be scheduled (no permission, no platform) is
  /// simply left as it was.
  Future<void> rescheduleAll() async {
    final ns = ref.read(notificationServiceProvider);
    final s = state;
    Future<void> attempt(Future<void> Function() run) async {
      try {
        await run();
      } catch (e) {
        logDebug('reminder reschedule failed (non-fatal): $e');
      }
    }

    final anyEnabled = s.dailyEnabled ||
        s.prayerEnabled ||
        s.customWeeklyEnabled ||
        s.sabbathEnabled;
    if (!anyEnabled) return;
    await attempt(ns.initialize);

    if (s.dailyEnabled) {
      await attempt(() => ns.scheduleDailyReminder(s.dailyHour, s.dailyMinute,
          askPermission: false));
    }
    if (s.prayerEnabled) {
      await attempt(() => ns.schedulePrayerReminder(
          s.prayerHour, s.prayerMinute,
          askPermission: false));
    }
    if (s.customWeeklyEnabled) {
      await attempt(() => ns.scheduleWeeklyReminder(
          s.customWeeklyDay, s.customWeeklyHour, s.customWeeklyMinute,
          askPermission: false));
    }
    if (s.sabbathEnabled && s.sabbathLat != null && s.sabbathLng != null) {
      await attempt(() => ns.scheduleSabbathReminder(
          s.sabbathLat!, s.sabbathLng!,
          askPermission: false));
    }
  }
}

final remindersProvider =
    NotifierProvider<RemindersNotifier, RemindersState>(RemindersNotifier.new);
