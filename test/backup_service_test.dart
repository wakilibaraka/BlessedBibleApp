import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/services/backup_service.dart';

void main() {
  test('collectBackupPrefs omits device sync and ephemeral cache keys',
      () async {
    SharedPreferences.setMockInitialValues({
      'highlights': '{"JHN_3:16":1}',
      'app_usage_dates': ['2026-11-27'],
      'sync_device_id': 'dev-a',
      'sync_last_uid': 'u1',
      'sync_ledger.u1.notes': '{}',
      'daily_cache_votd': '{"text":"hi"}',
      'sotd_day': '2026-11-27',
      'account_signed_out_by_user': true,
    });
    final sp = await SharedPreferences.getInstance();
    final exported = BackupService.collectBackupPrefs(sp);

    expect(exported.keys, {'highlights', 'app_usage_dates'});
  });

  test('restoreBackupPrefs preserves local sync keys and counts skipped values',
      () async {
    SharedPreferences.setMockInitialValues({
      'highlights': '{"OLD":1}',
      'stale_pref': 'old',
      'sync_device_id': 'dev-local',
      'sync_last_uid': 'u-local',
    });
    final sp = await SharedPreferences.getInstance();

    final skipped = await BackupService.restoreBackupPrefs(sp, {
      'highlights': '{"GEN_1:1":2}',
      'app_usage_dates': ['2026-11-27'],
      'sync_device_id': 'dev-foreign',
      'bad_map': {'nested': true},
    });

    expect(skipped, 1);
    expect(sp.getString('highlights'), '{"GEN_1:1":2}');
    expect(sp.getStringList('app_usage_dates'), ['2026-11-27']);
    expect(sp.containsKey('stale_pref'), isFalse);
    expect(sp.getString('sync_device_id'), 'dev-local');
    expect(sp.getString('sync_last_uid'), 'u-local');
  });
}
