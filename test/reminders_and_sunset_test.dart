import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/services/notification_service.dart';
import 'package:the_blessed_bible/state/reminders_provider.dart';
import 'package:the_blessed_bible/utils/sunset_calculator.dart';
import 'package:timezone/data/latest_all.dart' as tz;

void main() {
  test('Western Hemisphere post-midnight UTC sunset stays on Friday evening',
      () {
    // New York (EDT, UTC-4) in June: sunset is ~20:30 EDT = 00:30 UTC next day.
    final friday = DateTime(2026, 6, 19);
    final sunset = SunsetCalculator.getSunset(40.7128, -74.0060, friday);
    expect(sunset, isNotNull);
    final utc = sunset!.toUtc();
    expect(utc.year, 2026);
    expect(utc.month, 6);
    expect(utc.day, 20);
    expect(utc.hour, inInclusiveRange(0, 1));
  });

  test('Eastern Hemisphere sunsets resolve on the same UTC calendar day', () {
    final friday = DateTime(2026, 6, 19);

    // Tokyo (JST, UTC+9): sunset ~19:00 JST = ~10:00 UTC on June 19.
    final tokyo = SunsetCalculator.getSunset(35.6762, 139.6503, friday);
    expect(tokyo, isNotNull);
    final tokyoUtc = tokyo!.toUtc();
    expect(tokyoUtc.year, 2026);
    expect(tokyoUtc.month, 6);
    expect(tokyoUtc.day, 19);
    expect(tokyoUtc.hour, inInclusiveRange(9, 11));

    // Nairobi (EAT, UTC+3): sunset ~18:35 EAT = ~15:35 UTC on June 19.
    final nairobi = SunsetCalculator.getSunset(-1.2921, 36.8219, friday);
    expect(nairobi, isNotNull);
    final nairobiUtc = nairobi!.toUtc();
    expect(nairobiUtc.year, 2026);
    expect(nairobiUtc.month, 6);
    expect(nairobiUtc.day, 19);
    expect(nairobiUtc.hour, inInclusiveRange(15, 16));
  });

  test('resolveLocalLocation matches current system offset', () {
    tz.initializeTimeZones();
    final now = DateTime.now();
    final location = NotificationService.resolveLocalLocation(now);
    final zone = location.timeZone(now.toUtc().millisecondsSinceEpoch);
    expect(zone.offset, now.timeZoneOffset);
  });

  test(
      'RemindersNotifier does not schedule Sabbath on startup if disabled before init completes',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final prefsSvc = PreferencesService(prefs)
      ..setSabbathReminderEnabled(true)
      ..setSabbathLocationLat(40.7128)
      ..setSabbathLocationLng(-74.0060);

    final initCompleter = Completer<void>();
    final fakeNs = _FakeSabbathNotifications(initCompleter);
    final container = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(prefsSvc),
      notificationServiceProvider.overrideWithValue(fakeNs),
    ]);
    addTearDown(container.dispose);

    // Trigger build(); startup initialize() is now pending.
    expect(container.read(remindersProvider).sabbathEnabled, isTrue);

    // User toggles Sabbath off before NotificationService.initialize() finishes.
    container.read(remindersProvider.notifier).toggleSabbath(false);
    expect(fakeNs.cancelCount, 1);

    initCompleter.complete();
    await pumpEventQueue();

    expect(fakeNs.scheduleCount, 0);
  });
}

class _FakeSabbathNotifications extends NotificationService {
  _FakeSabbathNotifications(this._initCompleter);

  final Completer<void> _initCompleter;
  int scheduleCount = 0;
  int cancelCount = 0;

  @override
  Future<void> initialize() => _initCompleter.future;

  @override
  Future<void> scheduleSabbathReminder(double lat, double lng,
      {bool askPermission = true}) async {
    scheduleCount++;
  }

  @override
  Future<void> cancelSabbathReminders() async {
    cancelCount++;
  }
}
