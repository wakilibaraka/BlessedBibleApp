import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/translation_pack_store.dart';
import '../../state/search_engine.dart';

class PreferencesService {
  final SharedPreferences prefs;

  PreferencesService(this.prefs) {
    // KJV with Strong's is now the one KJV translation plus the Strong's
    // display option. Migrate old selections once so users keep their view.
    var usedKjvStrongs = false;
    if (prefs.getString(_activeTranslationKey) == 'kjv_strongs') {
      prefs.setString(_activeTranslationKey, 'kjv');
      usedKjvStrongs = true;
    }
    if (prefs.getString(_secondaryTranslationKey) == 'kjv_strongs') {
      prefs.setString(_secondaryTranslationKey, 'kjv');
      usedKjvStrongs = true;
    }
    if (usedKjvStrongs && !prefs.containsKey('show_strongs_numbers')) {
      prefs.setBool('show_strongs_numbers', true);
    }
  }

  static const String _searchHistoryKey = 'search_history';
  static const String _searchQueriesKey = 'recent_search_queries';
  static const String _bookmarksKey = 'bookmarks';
  static const String _bookmarksV2Key = 'bookmarks_v2';
  static const String _commentaryBookmarksKey = 'commentary_bookmarks';
  static const String _favoritesKey = 'favorites';
  static const String _highlightsKey = 'highlights';
  static const String _lastTabKey = 'last_tab';
  static const String _lastReadLocKey = 'last_read_loc';
  static const String _studyLayoutKey = 'study_layout';
  static const String _readingPlanStateKey = 'reading_plan_state';
  static const String _bentoPresetKey = 'bento_preset';

  void saveBentoPreset(String preset) {
    prefs.setString(_bentoPresetKey, preset);
  }

  String getBentoPreset() {
    return prefs.getString(_bentoPresetKey) ?? 'halfAndHalf';
  }

  /// Key for the user's chosen rest day in the reading plan.
  /// Sunday-first convention: 1=Sunday … 7=Saturday (default).
  static const String _readingPlanRestDayKey = 'reading_plan_rest_day';
  static const String _votdViewedDaysKey = 'votd_viewed_days';
  static const String _streakCountKey = 'streak_count';
  static const String _lastReadDateKey = 'last_read_date';
  static const String _redLetterEnabledKey = 'red_letter_enabled';
  static const String _defaultStartTabKey = 'default_start_tab';
  static const String _activeTranslationKey = 'active_translation';
  static const String _secondaryTranslationKey = 'secondary_translation';

  // Saved items display
  static const String _syncSavedItemsLanguageKey = 'sync_saved_items_language';
  static const String _showChipsOnSavedItemsKey = 'show_chips_on_saved_items';

  // Reading tips
  static const String _showReadingTipsKey = 'show_reading_tips';
  static const String _crashReportsEnabledKey = 'crash_reports_enabled';

  // Reminder settings
  static const String _sabbathReminderEnabledKey = 'sabbath_reminder_enabled';
  static const String _sabbathLocationLatKey = 'sabbath_location_lat';
  static const String _sabbathLocationLngKey = 'sabbath_location_lng';
  static const String _sabbathLocationNameKey = 'sabbath_location_name';

  static const String _dailyReminderEnabledKey = 'daily_reminder_enabled';
  static const String _dailyReminderHourKey = 'daily_reminder_hour';
  static const String _dailyReminderMinuteKey = 'daily_reminder_minute';

  static const String _customWeeklyEnabledKey = 'custom_weekly_enabled';
  static const String _customWeeklyDayKey = 'custom_weekly_day';
  static const String _customWeeklyHourKey = 'custom_weekly_hour';
  static const String _customWeeklyMinuteKey = 'custom_weekly_minute';

  static const String _verseVisitsKey = 'verse_visits';
  static const String _guestDisplayNameKey = 'guest_display_name';

  String? getGuestDisplayName() => prefs.getString(_guestDisplayNameKey);

  Future<void> setGuestDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      await prefs.remove(_guestDisplayNameKey);
    } else {
      await prefs.setString(_guestDisplayNameKey, trimmed);
    }
  }

  void saveSearchHistory(List<SearchResult> history) {
    final jsonList = history.map((e) => e.toJson()).toList();
    prefs.setString(_searchHistoryKey, jsonEncode(jsonList));
  }

  String getActiveTranslation() {
    final id = prefs.getString(_activeTranslationKey);
    if (id == null || TranslationPackStore.retiredPackIds.contains(id)) {
      return 'kjv';
    }
    return id;
  }

  Future<void> setActiveTranslation(String translationId) async {
    await prefs.setString(_activeTranslationKey, translationId);
  }

  String? getSecondaryTranslation() {
    final id = prefs.getString(_secondaryTranslationKey) ?? 'swh_ulb';
    return TranslationPackStore.retiredPackIds.contains(id) ? null : id;
  }

  Future<void> setSecondaryTranslation(String? translationId) async {
    if (translationId == null) {
      await prefs.remove(_secondaryTranslationKey);
    } else {
      await prefs.setString(_secondaryTranslationKey, translationId);
    }
  }

  List<SearchResult> getSearchHistory() {
    final jsonString = prefs.getString(_searchHistoryKey);
    if (jsonString != null) {
      try {
        final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
        return jsonList
            .map((e) => SearchResult.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  List<String> getRecentSearchQueries() {
    return prefs.getStringList(_searchQueriesKey) ?? [];
  }

  Future<void> saveRecentSearchQueries(List<String> queries) async {
    await prefs.setStringList(_searchQueriesKey, queries);
  }

  /// Share-card typography/alignment overrides (JSON string).
  String? getShareCardStyleJson() => prefs.getString('share_card_style');

  Future<void> saveShareCardStyleJson(String json) async {
    await prefs.setString('share_card_style', json);
  }

  static const String _shareFlavorKey = 'share_flavor';

  /// Last chosen share-text flavor: `plain` or `whatsapp`.
  String? getShareFlavor() => prefs.getString(_shareFlavorKey);

  Future<void> saveShareFlavor(String flavor) async {
    await prefs.setString(_shareFlavorKey, flavor);
  }

  void saveBookmarks(List<String> bookmarks) {
    prefs.setStringList(_bookmarksKey, bookmarks);
  }

  List<String> getBookmarks() {
    return prefs.getStringList(_bookmarksKey) ?? [];
  }

  void saveBookmarksV2(String json) {
    prefs.setString(_bookmarksV2Key, json);
  }

  String? getBookmarksV2() {
    return prefs.getString(_bookmarksV2Key);
  }

  void removeBookmarksV2() {
    prefs.remove(_bookmarksV2Key);
  }

  void saveCommentaryBookmarks(List<String> bookmarks) {
    prefs.setStringList(_commentaryBookmarksKey, bookmarks);
  }

  List<String> getCommentaryBookmarks() {
    return prefs.getStringList(_commentaryBookmarksKey) ?? [];
  }

  void saveFavorites(List<String> favorites) {
    prefs.setStringList(_favoritesKey, favorites);
  }

  List<String> getFavorites() {
    return prefs.getStringList(_favoritesKey) ?? [];
  }

  void saveHighlights(Map<String, int> highlights) {
    prefs.setString(_highlightsKey, jsonEncode(highlights));
  }

  Map<String, int> getHighlights() {
    final jsonString = prefs.getString(_highlightsKey);
    if (jsonString != null) {
      try {
        final Map<String, dynamic> jsonMap =
            jsonDecode(jsonString) as Map<String, dynamic>;
        return jsonMap.map((key, value) => MapEntry(key, value as int));
      } catch (e) {
        return {};
      }
    }
    return {};
  }

  void saveLastTab(int index) {
    prefs.setInt(_lastTabKey, index);
  }

  int? getLastTab() {
    return prefs.getInt(_lastTabKey);
  }

  void saveDefaultStartTab(int index) {
    prefs.setInt(_defaultStartTabKey, index);
  }

  bool getSyncSavedItemsLanguage() {
    return prefs.getBool(_syncSavedItemsLanguageKey) ?? true;
  }

  Future<void> setSyncSavedItemsLanguage(bool value) async {
    await prefs.setBool(_syncSavedItemsLanguageKey, value);
  }

  bool getShowChipsOnSavedItems() {
    return prefs.getBool(_showChipsOnSavedItemsKey) ?? false;
  }

  Future<void> setShowChipsOnSavedItems(bool value) async {
    await prefs.setBool(_showChipsOnSavedItemsKey, value);
  }

  int getDefaultStartTab() {
    return prefs.getInt(_defaultStartTabKey) ?? 0;
  }

  void saveLastReadLocation({
    required String bookAbbrev,
    required String bookName,
    required int chapter,
    required int verseIndex,
  }) {
    final data = {
      'bookAbbrev': bookAbbrev,
      'bookName': bookName,
      'chapter': chapter,
      'verseIndex': verseIndex,
    };
    prefs.setString(_lastReadLocKey, jsonEncode(data));
  }

  Map<String, dynamic>? getLastReadLocation() {
    final jsonString = prefs.getString(_lastReadLocKey);
    if (jsonString != null) {
      try {
        return jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  void saveStudyLayout(String jsonString) {
    prefs.setString(_studyLayoutKey, jsonString);
  }

  String? getStudyLayout() {
    return prefs.getString(_studyLayoutKey);
  }

  static const String _activePlanIdsKey = 'active_plan_ids';

  void saveActivePlanIds(List<String> planIds) {
    prefs.setStringList(_activePlanIdsKey, planIds);
  }

  List<String> getActivePlanIds() {
    return prefs.getStringList(_activePlanIdsKey) ?? [];
  }

  void saveHiddenPlanIds(List<String> planIds) {
    prefs.setStringList('hidden_plan_ids', planIds);
  }

  List<String> getHiddenPlanIds() {
    return prefs.getStringList('hidden_plan_ids') ?? [];
  }

  void saveReadingPlanState(String planId, Map<String, dynamic> state) {
    prefs.setString('${_readingPlanStateKey}_$planId', jsonEncode(state));
  }

  void deleteReadingPlanState(String planId) {
    prefs.remove('${_readingPlanStateKey}_$planId');
  }

  Map<String, dynamic>? getReadingPlanState(String planId) {
    final jsonString = prefs.getString('${_readingPlanStateKey}_$planId');
    if (jsonString != null) {
      try {
        return jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (e) {
        // ignore
      }
    }
    // Fallback to legacy single-plan state for migration
    if (planId == 'chronological_1yr') {
      final legacyString = prefs.getString(_readingPlanStateKey);
      if (legacyString != null) {
        try {
          return jsonDecode(legacyString) as Map<String, dynamic>;
        } catch (e) {
          // ignore
        }
      }
    }
    return null;
  }

  // --- Custom Reading Plans ---
  static const String _customPlansKeyPrefix = 'custom_plan_';
  static const String _customPlanIdsKey = 'custom_plan_ids';

  void saveCustomPlan(String id, Map<String, dynamic> data) {
    // Save the plan data
    prefs.setString('$_customPlansKeyPrefix$id', jsonEncode(data));

    // Add to the list of IDs if not present
    final List<String> ids = getCustomPlanIds();
    if (!ids.contains(id)) {
      ids.add(id);
      prefs.setStringList(_customPlanIdsKey, ids);
    }
  }

  Map<String, dynamic>? getCustomPlan(String id) {
    final jsonString = prefs.getString('$_customPlansKeyPrefix$id');
    if (jsonString != null) {
      try {
        return jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  List<String> getCustomPlanIds() {
    return prefs.getStringList(_customPlanIdsKey) ?? [];
  }

  void deleteCustomPlan(String id) {
    prefs.remove('$_customPlansKeyPrefix$id');
    final List<String> ids = getCustomPlanIds();
    if (ids.contains(id)) {
      ids.remove(id);
      prefs.setStringList(_customPlanIdsKey, ids);
    }
  }

  /// Returns the persisted rest-day preference (Sunday-first, 1=Sun … 7=Sat).
  /// Default is null (No Rest Day).
  int? getReadingPlanRestDay() => prefs.getInt(_readingPlanRestDayKey);

  /// Persists the rest-day preference. [value] must be 1–7 (Sunday-first) or null.
  void setReadingPlanRestDay(int? value) {
    if (value == null) {
      prefs.remove(_readingPlanRestDayKey);
    } else {
      prefs.setInt(_readingPlanRestDayKey, value);
    }
  }

  void saveVotdViewedDays(List<String> days) {
    prefs.setStringList(_votdViewedDaysKey, days);
  }

  List<String> getVotdViewedDays() {
    return prefs.getStringList(_votdViewedDaysKey) ?? [];
  }

  static const String _chapterPositionsKey = 'chapter_positions';
  static const int _expiryMillis = 7 * 24 * 60 * 60 * 1000; // 7 days

  void saveChapterScrollPosition(
      String bookAbbrev, int chapter, int verseIndex) {
    final jsonString = prefs.getString(_chapterPositionsKey);
    Map<String, dynamic> map = {};
    if (jsonString != null) {
      try {
        map = jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (_) {}
    }

    final key = '${bookAbbrev}_$chapter';
    map[key] = {
      'verseIndex': verseIndex,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    prefs.setString(_chapterPositionsKey, jsonEncode(map));
  }

  int? getChapterScrollPosition(String bookAbbrev, int chapter) {
    final jsonString = prefs.getString(_chapterPositionsKey);
    if (jsonString == null) return null;

    try {
      final map = jsonDecode(jsonString) as Map<String, dynamic>;
      final key = '${bookAbbrev}_$chapter';
      if (!map.containsKey(key)) return null;

      final data = map[key] as Map<String, dynamic>;
      final timestamp = data['timestamp'] as int;
      final verseIndex = data['verseIndex'] as int;

      if (DateTime.now().millisecondsSinceEpoch - timestamp < _expiryMillis) {
        return verseIndex;
      } else {
        // Expired, clean it up
        map.remove(key);
        prefs.setString(_chapterPositionsKey, jsonEncode(map));
        return null;
      }
    } catch (_) {
      return null;
    }
  }

  // --- Reminders Getters & Setters ---

  bool getSabbathReminderEnabled() =>
      prefs.getBool(_sabbathReminderEnabledKey) ?? false;
  void setSabbathReminderEnabled(bool val) =>
      prefs.setBool(_sabbathReminderEnabledKey, val);

  double? getSabbathLocationLat() => prefs.getDouble(_sabbathLocationLatKey);
  void setSabbathLocationLat(double val) =>
      prefs.setDouble(_sabbathLocationLatKey, val);

  double? getSabbathLocationLng() => prefs.getDouble(_sabbathLocationLngKey);
  void setSabbathLocationLng(double val) =>
      prefs.setDouble(_sabbathLocationLngKey, val);

  String? getSabbathLocationName() => prefs.getString(_sabbathLocationNameKey);
  void setSabbathLocationName(String val) =>
      prefs.setString(_sabbathLocationNameKey, val);

  // Prayer
  static const _prayerReminderEnabledKey = "prayer_reminder_enabled";
  static const _prayerReminderHourKey = "prayer_reminder_hour";
  static const _prayerReminderMinuteKey = "prayer_reminder_minute";

  bool getPrayerReminderEnabled() =>
      prefs.getBool(_prayerReminderEnabledKey) ?? false;
  void setPrayerReminderEnabled(bool val) =>
      prefs.setBool(_prayerReminderEnabledKey, val);

  int getPrayerReminderHour() => prefs.getInt(_prayerReminderHourKey) ?? 7;
  void setPrayerReminderHour(int val) =>
      prefs.setInt(_prayerReminderHourKey, val);

  int getPrayerReminderMinute() => prefs.getInt(_prayerReminderMinuteKey) ?? 40;
  void setPrayerReminderMinute(int val) =>
      prefs.setInt(_prayerReminderMinuteKey, val);

  bool getDailyReminderEnabled() =>
      prefs.getBool(_dailyReminderEnabledKey) ?? false;
  void setDailyReminderEnabled(bool val) =>
      prefs.setBool(_dailyReminderEnabledKey, val);

  int getDailyReminderHour() => prefs.getInt(_dailyReminderHourKey) ?? 18;
  void setDailyReminderHour(int val) =>
      prefs.setInt(_dailyReminderHourKey, val);

  int getDailyReminderMinute() => prefs.getInt(_dailyReminderMinuteKey) ?? 0;
  void setDailyReminderMinute(int val) =>
      prefs.setInt(_dailyReminderMinuteKey, val);

  bool getCustomWeeklyEnabled() =>
      prefs.getBool(_customWeeklyEnabledKey) ?? false;
  void setCustomWeeklyEnabled(bool val) =>
      prefs.setBool(_customWeeklyEnabledKey, val);

  int getCustomWeeklyDay() =>
      prefs.getInt(_customWeeklyDayKey) ?? 1; // 1 = Monday, 7 = Sunday
  void setCustomWeeklyDay(int val) => prefs.setInt(_customWeeklyDayKey, val);

  int getCustomWeeklyHour() => prefs.getInt(_customWeeklyHourKey) ?? 8;
  void setCustomWeeklyHour(int val) => prefs.setInt(_customWeeklyHourKey, val);

  int getCustomWeeklyMinute() => prefs.getInt(_customWeeklyMinuteKey) ?? 0;
  void setCustomWeeklyMinute(int val) =>
      prefs.setInt(_customWeeklyMinuteKey, val);

  // --- Verse Visits ---

  Map<String, int> getVerseVisits() {
    final jsonString = prefs.getString(_verseVisitsKey);
    if (jsonString != null) {
      try {
        final Map<String, dynamic> jsonMap =
            jsonDecode(jsonString) as Map<String, dynamic>;
        return jsonMap.map((key, value) => MapEntry(key, value as int));
      } catch (e) {
        return {};
      }
    }
    return {};
  }

  void saveVerseVisits(Map<String, int> visits) {
    prefs.setString(_verseVisitsKey, jsonEncode(visits));
  }

  // --- Streak Tracking ---

  static const String _appUsageDatesKey = 'app_usage_dates';

  void saveAppUsageDates(List<String> dates) {
    prefs.setStringList(_appUsageDatesKey, dates);
  }

  List<String> getAppUsageDates() {
    return prefs.getStringList(_appUsageDatesKey) ?? [];
  }

  void saveStreakCount(int count) {
    prefs.setInt(_streakCountKey, count);
  }

  int getStreakCount() {
    return prefs.getInt(_streakCountKey) ?? 0;
  }

  void saveLastReadDate(String date) {
    prefs.setString(_lastReadDateKey, date);
  }

  String? getLastReadDate() {
    return prefs.getString(_lastReadDateKey);
  }

  // --- Read Settings ---

  bool getRedLetterEnabled() {
    return prefs.getBool(_redLetterEnabledKey) ?? true;
  }

  void saveRedLetterEnabled(bool enabled) {
    prefs.setBool(_redLetterEnabledKey, enabled);
  }

  // --- Hints ---
  static const String _seenHintsKey = 'seen_hints';

  List<String> getSeenHints() {
    return prefs.getStringList(_seenHintsKey) ?? [];
  }

  void saveSeenHints(List<String> hints) {
    prefs.setStringList(_seenHintsKey, hints);
  }

  bool get showReadingTips => prefs.getBool(_showReadingTipsKey) ?? true;
  void setShowReadingTips(bool value) =>
      prefs.setBool(_showReadingTipsKey, value);

  /// User opt-out for Crashlytics. On by default.
  bool get crashReportsEnabled =>
      prefs.getBool(_crashReportsEnabledKey) ?? true;
  Future<void> setCrashReportsEnabled(bool value) =>
      prefs.setBool(_crashReportsEnabledKey, value);

  // --- Onboarding ---
  static const String _onboardingCompleteKey = 'onboarding_complete';

  bool hasCompletedOnboarding() {
    return prefs.getBool(_onboardingCompleteKey) ?? false;
  }

  void setOnboardingComplete(bool value) {
    prefs.setBool(_onboardingCompleteKey, value);
  }

  // --- Daily Home Content Cache (VOTD / WOTD / SOTD) ---
  Map<String, dynamic>? getDailyCacheJson(String cacheKey, String dateKey) {
    final raw = prefs.getString('daily_cache_$cacheKey');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['_dateKey'] != dateKey) return null;
      return decoded;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDailyCacheJson(
      String cacheKey, String dateKey, Map<String, dynamic> data) async {
    final payload = <String, dynamic>{
      ...data,
      '_dateKey': dateKey,
    };
    await prefs.setString('daily_cache_$cacheKey', jsonEncode(payload));
  }

  /// Clears all study and progress data associated with a user account.
  Future<void> clearAllUserData() async {
    final keys = [
      _bookmarksKey,
      _bookmarksV2Key,
      _commentaryBookmarksKey,
      _favoritesKey,
      _highlightsKey,
      _readingPlanStateKey,
      _readingPlanRestDayKey,
      _activePlanIdsKey,
      'hidden_plan_ids',
      _customPlanIdsKey,
      _streakCountKey,
      _lastReadDateKey,
      _appUsageDatesKey,
      _votdViewedDaysKey,
      _verseVisitsKey,
      _chapterPositionsKey,
      _searchHistoryKey,
      _searchQueriesKey,
      _lastReadLocKey,
      'user_notes',
      'user_journal_entries',
      'story_marks',
      'devotional_favorites',
      'devotional_read',
      'bookmarked_dictionary_words',
      'sotd_day',
      'sotd_id',
      'audio_last_book',
      'audio_last_chapter',
      'audio_last_position_ms',
      'audio_sync_anchors',
    ];
    for (final key in keys) {
      await prefs.remove(key);
    }
    // Dynamic per-plan, daily-cache, and sync bookkeeping keys. Keep
    // sync_device_id so syncEngineProvider stays consistent with disk.
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith(_customPlansKeyPrefix) ||
          key.startsWith('${_readingPlanStateKey}_') ||
          key.startsWith('daily_cache_') ||
          (key.startsWith('sync_') && key != 'sync_device_id')) {
        await prefs.remove(key);
      }
    }
  }
}

final preferencesProvider = Provider<PreferencesService>((ref) {
  throw UnimplementedError();
});
