import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local_storage/preferences_service.dart';

/// Whether the home page spreads across the whole window or keeps a readable
/// column in the middle of a wide display.
///
/// A Mac driving a projector-sized screen stretches every card edge to edge,
/// which reads badly at a glance; the column is the default and the stretched
/// layout is the user's choice. Phones never see a difference — the column is
/// already the full width there.
class HomeStretchedNotifier extends Notifier<bool> {
  static const String key = 'home_stretched_layout';

  @override
  bool build() {
    try {
      return ref.read(preferencesProvider).prefs.getBool(key) ?? false;
    } catch (_) {
      // Preferences are not loaded yet (tests, or a cold start): the readable
      // column is the safe default.
      return false;
    }
  }

  Future<void> setStretched(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }
}

final homeStretchedProvider =
    NotifierProvider<HomeStretchedNotifier, bool>(HomeStretchedNotifier.new);
