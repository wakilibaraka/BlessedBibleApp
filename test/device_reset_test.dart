import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/data/local_storage/preferences_service.dart';
import 'package:the_blessed_bible/services/device_reset.dart';

void main() {
  test('deleting cloud data removes only this app\'s collections', () async {
    final db = FakeFirebaseFirestore();
    final user = db.collection('users').doc('u1');
    await user.set({'displayName': 'Ruth'});
    for (final c in ['bookmarks', 'highlights', 'notes', 'plans']) {
      await user.collection(c).doc('a').set({'x': 1});
      await user.collection(c).doc('b').set({'x': 2});
    }
    await user.collection('arcade').doc('progress').set({'level': 3});
    await db.collection('users').doc('u2').collection('notes').doc('n').set({});

    await deleteBibleCloudData(db, 'u1', pageSize: 1);

    for (final c in ['bookmarks', 'highlights', 'notes', 'plans']) {
      expect((await user.collection(c).get()).docs, isEmpty, reason: c);
    }
    // The shared profile, Blessed Arcade and other users stay.
    expect((await user.get()).exists, isTrue);
    expect((await user.collection('arcade').get()).docs, hasLength(1));
    expect(
        (await db.collection('users').doc('u2').collection('notes').get()).docs,
        hasLength(1));
  });

  test('clearAllUserData removes plans, streaks, story marks and sync ledgers',
      () async {
    SharedPreferences.setMockInitialValues({
      'app_usage_dates': ['2026-11-27'],
      'custom_plan_ids': ['c1'],
      'custom_plan_c1': '{"id":"c1"}',
      'reading_plan_state_c1': '{"completedReadings":[1]}',
      'active_plan_ids': ['c1'],
      'verse_visits': '{"JHN_3:16":2}',
      'chapter_positions': '{"JHN_3":{"verseIndex":1,"timestamp":1}}',
      'story_marks': '{"s1":[]}',
      'devotional_favorites': ['s1'],
      'devotional_read': ['s1'],
      'bookmarked_dictionary_words': ['grace'],
      'daily_cache_votd': '{"_dateKey":"2026-11-27"}',
      'sync_last_uid': 'u1',
      'sync_ledger.u1.notes': '{}',
      'sync_device_id': 'dev-123',
      'app_theme': 'light',
    });
    final sp = await SharedPreferences.getInstance();
    await PreferencesService(sp).clearAllUserData();

    for (final key in [
      'app_usage_dates',
      'custom_plan_ids',
      'custom_plan_c1',
      'reading_plan_state_c1',
      'active_plan_ids',
      'verse_visits',
      'chapter_positions',
      'story_marks',
      'devotional_favorites',
      'devotional_read',
      'bookmarked_dictionary_words',
      'daily_cache_votd',
      'sync_last_uid',
      'sync_ledger.u1.notes',
    ]) {
      expect(sp.containsKey(key), isFalse, reason: '$key should be removed');
    }
    expect(sp.getString('sync_device_id'), 'dev-123');
    expect(sp.getString('app_theme'), 'light');
  });
}
