import 'dart:async';
import 'dart:ui';

import 'package:blessed_account/blessed_account.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/local_storage/preferences_service.dart';
import '../data/models/bookmark_model.dart';
import '../data/models/home_data.dart';
import '../services/firebase_setup.dart';
import '../state/notes_provider.dart';
import '../state/reading_plan_provider.dart';
import '../state/streak_provider.dart';
import '../state/user_data_provider.dart';

// ---------------------------------------------------------------------------
// Collections: the app's data as id → fields, for blessed_account's
// SyncEngine. Firestore layout and rules: users/{uid}/{name}/{id}.
// ---------------------------------------------------------------------------

class BookmarksSync implements SyncCollection {
  final Ref ref;
  BookmarksSync(this.ref);
  @override
  String get name => 'bookmarks';

  @override
  Map<String, Map<String, Object?>> read() => {
        for (final n in ref.read(bookmarkDataProvider).nodes.values)
          n.reference: {
            'createdAt': n.createdAt.millisecondsSinceEpoch,
            'folderId': n.folderId,
          },
      };

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    ref.read(bookmarkDataProvider.notifier).applySyncedNodes({
      for (final MapEntry(key: id, value: d) in items.entries)
        id: BookmarkNode(
          reference: id,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
              (d['createdAt'] as num?)?.toInt() ?? 0),
          folderId: d['folderId'] as String?,
        ),
    });
  }
}

class FoldersSync implements SyncCollection {
  final Ref ref;
  FoldersSync(this.ref);
  @override
  String get name => 'folders';

  @override
  Map<String, Map<String, Object?>> read() => {
        for (final f in ref.read(bookmarkDataProvider).folders)
          f.id: {'name': f.name},
      };

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    ref.read(bookmarkDataProvider.notifier).applySyncedFolders({
      for (final MapEntry(key: id, value: d) in items.entries)
        id: d['name'] as String? ?? '',
    });
  }
}

class HighlightsSync implements SyncCollection {
  final Ref ref;
  HighlightsSync(this.ref);
  @override
  String get name => 'highlights';

  @override
  Map<String, Map<String, Object?>> read() => {
        for (final MapEntry(key: id, value: color)
            in ref.read(highlightsProvider).entries)
          id: {'color': color},
      };

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    ref.read(highlightsProvider.notifier).applySynced({
      for (final MapEntry(key: id, value: d) in items.entries)
        id: (d['color'] as num?)?.toInt() ?? 0,
    });
  }
}

class NotesSync implements SyncCollection {
  final Ref ref;
  NotesSync(this.ref);
  @override
  String get name => 'notes';

  @override
  Map<String, Map<String, Object?>> read() => {
        for (final n in ref.read(notesProvider))
          n.id: Map<String, Object?>.from(n.toJson())..remove('id'),
      };

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    ref.read(notesProvider.notifier).applySynced({
      for (final MapEntry(key: id, value: d) in items.entries)
        id: PersonalNote.fromJson({...d, 'id': id}),
    });
  }
}

/// Custom reading plans (`custom_plan_<id>` JSON + `custom_plan_ids`).
/// Stored as the JSON string so nested arrays survive Firestore.
class CustomPlansSync implements SyncCollection {
  final Ref ref;
  CustomPlansSync(this.ref);
  @override
  String get name => 'custom_plans';
  SharedPreferences get _p => ref.read(preferencesProvider).prefs;

  @override
  Map<String, Map<String, Object?>> read() => {
        for (final id in _p.getStringList('custom_plan_ids') ?? <String>[])
          if (_p.getString('custom_plan_$id') case final json?)
            id: {'json': json},
      };

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    final old = _p.getStringList('custom_plan_ids') ?? <String>[];
    for (final id in old) {
      if (!items.containsKey(id)) await _p.remove('custom_plan_$id');
    }
    for (final MapEntry(key: id, value: d) in items.entries) {
      await _p.setString('custom_plan_$id', d['json'] as String? ?? '{}');
    }
    await _p.setStringList('custom_plan_ids', [
      ...old.where(items.containsKey),
      ...items.keys.where((id) => !old.contains(id)),
    ]);
    ref.invalidate(readingPlanProvider);
  }
}

/// Per-plan progress (`reading_plan_state_<id>` JSON).
class PlanProgressSync implements SyncCollection {
  static const _prefix = 'reading_plan_state_';
  final Ref ref;
  PlanProgressSync(this.ref);
  @override
  String get name => 'plan_progress';
  SharedPreferences get _p => ref.read(preferencesProvider).prefs;

  @override
  Map<String, Map<String, Object?>> read() => {
        for (final key in _p.getKeys())
          if (key.startsWith(_prefix))
            if (_p.getString(key) case final json?)
              key.substring(_prefix.length): {'json': json},
      };

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    for (final key in _p.getKeys().toList()) {
      if (key.startsWith(_prefix) &&
          !items.containsKey(key.substring(_prefix.length))) {
        await _p.remove(key);
      }
    }
    for (final MapEntry(key: id, value: d) in items.entries) {
      await _p.setString('$_prefix$id', d['json'] as String? ?? '{}');
    }
    ref.invalidate(readingPlanProvider);
  }
}

/// The active plans list, as one item in `meta`.
class ActivePlansSync implements SyncCollection {
  static const _id = 'active_plans';
  final Ref ref;
  ActivePlansSync(this.ref);
  @override
  String get name => 'meta';

  @override
  Map<String, Map<String, Object?>> read() {
    // No item while empty, so a fresh install's empty list never competes
    // with the account's real one.
    final ids = ref.read(preferencesProvider).getActivePlanIds();
    return ids.isEmpty
        ? {}
        : {
            _id: {'ids': ids}
          };
  }

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    final ids = (items[_id]?['ids'] as List?)?.whereType<String>().toList();
    ref.read(preferencesProvider).saveActivePlanIds(ids ?? []);
    ref.invalidate(activePlanIdsProvider);
  }
}

/// Days the app was used (streak), one item per `yyyy-mm-dd`, so days
/// from every device add up rather than overwrite each other.
class ReadingDaysSync implements SyncCollection {
  final Ref ref;
  ReadingDaysSync(this.ref);
  @override
  String get name => 'reading_days';

  @override
  Map<String, Map<String, Object?>> read() => {
        for (final d in ref.read(preferencesProvider).getAppUsageDates())
          if (StreakNotifier.normalizeDateKey(d) case final key?)
            key: <String, Object?>{},
      };

  @override
  Future<void> write(Map<String, Map<String, Object?>> items) async {
    ref
        .read(preferencesProvider)
        .saveAppUsageDates(items.keys.toList()..sort());
    ref.invalidate(streakProvider);
  }
}

class PrefsSyncStore implements SyncStore {
  final SharedPreferences prefs;
  PrefsSyncStore(this.prefs);
  @override
  String? read(String key) => prefs.getString(key);
  @override
  Future<void> write(String key, String value) =>
      prefs.setString(key, value).then((_) {});
}

// ---------------------------------------------------------------------------
// Controller: when to sync, and what the account menu shows.
// ---------------------------------------------------------------------------

enum SyncPhase {
  signedOut,
  idle,
  syncing,
  error,

  /// Signed in to a different account than this device's data came from:
  /// waiting for the user to merge or start fresh.
  needsAccountChoice,
}

class SyncStatus {
  final SyncPhase phase;
  final DateTime? lastSyncedAt;
  const SyncStatus(this.phase, {this.lastSyncedAt});
}

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final prefs = ref.watch(preferencesProvider).prefs;
  var deviceId = prefs.getString(SyncController.deviceIdKey);
  if (deviceId == null) {
    deviceId = const Uuid().v4();
    unawaited(prefs.setString(SyncController.deviceIdKey, deviceId));
  }
  return SyncEngine(
      FirestoreSyncRepository(ref.watch(accountFirestoreProvider)),
      PrefsSyncStore(prefs),
      deviceId: deviceId);
});

final syncControllerProvider =
    NotifierProvider<SyncController, SyncStatus>(SyncController.new);

class SyncController extends Notifier<SyncStatus> {
  static const deviceIdKey = 'sync_device_id';
  static const lastUidKey = 'sync_last_uid';
  static const lastSyncedKey = 'sync_last_synced_at';

  /// Local edits are batched: a sync runs this long after the last one.
  static const debounce = Duration(seconds: 10);
  static const timeout = Duration(seconds: 30);

  late List<SyncCollection> _collections;
  String? _uid;
  Timer? _timer;
  bool _applyingRemote = false;
  Future<void>? _running;
  Completer<void>? _userSeen;
  int _paused = 0;

  SharedPreferences get _prefs => ref.read(preferencesProvider).prefs;

  @override
  SyncStatus build() {
    _collections = [
      FoldersSync(ref),
      BookmarksSync(ref),
      HighlightsSync(ref),
      NotesSync(ref),
      CustomPlansSync(ref),
      PlanProgressSync(ref),
      ActivePlansSync(ref),
      ReadingDaysSync(ref),
    ];
    final lifecycle = AppLifecycleListener(
        // Plans, progress and reading days are read from storage at sync
        // time, so also sync when the app goes to the background or exits.
        onPause: () {
      if (state.phase == SyncPhase.idle) unawaited(syncNow());
    }, onHide: () {
      if (state.phase == SyncPhase.idle && (_timer?.isActive ?? false)) {
        unawaited(syncNow());
      }
    }, onExitRequested: () async {
      if (_uid != null &&
          state.phase != SyncPhase.needsAccountChoice &&
          ((_timer?.isActive ?? false) || _running != null)) {
        try {
          await syncNow().timeout(const Duration(seconds: 3));
        } catch (_) {}
      }
      return AppExitResponse.exit;
    }, onResume: () {
      if (state.phase == SyncPhase.idle || state.phase == SyncPhase.error) {
        unawaited(syncNow());
      }
    });
    ref.onDispose(() {
      _timer?.cancel();
      lifecycle.dispose();
    });
    ref.listen(bookmarkDataProvider, (_, __) => _onLocalChange());
    ref.listen(highlightsProvider, (_, __) => _onLocalChange());
    ref.listen(notesProvider, (_, __) => _onLocalChange());
    ref.listen(activePlanIdsProvider, (_, __) => _onLocalChange());
    ref.listen(planSyncRevisionProvider,
        (_, __) => _onLocalChange(delay: const Duration(seconds: 3)));
    ref.listen(streakProvider, (_, __) => _onLocalChange());
    ref.listen(accountUserProvider, (_, next) {
      if (!next.isLoading) _onUser(next.value);
    });
    // A user already signed in at start: handled once build() has returned
    // (state can't be set during build).
    Future.microtask(() {
      if (!ref.mounted) return;
      final user = ref.read(accountUserProvider);
      if (!user.isLoading) _onUser(user.value);
    });
    final last = _prefs.getInt(lastSyncedKey);
    return SyncStatus(SyncPhase.signedOut,
        lastSyncedAt:
            last == null ? null : DateTime.fromMillisecondsSinceEpoch(last));
  }

  bool get _hasLocalData => _collections.any(
      (c) => c is! FoldersSync && c is! ActivePlansSync && c.read().isNotEmpty);

  void _onUser(AccountUser? user) {
    _timer?.cancel();
    if (user == null) {
      _uid = null;
      state = SyncStatus(SyncPhase.signedOut, lastSyncedAt: state.lastSyncedAt);
      return;
    }
    if (user.uid == _uid) return;
    _uid = user.uid;
    _userSeen?.complete();
    _userSeen = null;
    final lastUid = _prefs.getString(lastUidKey);
    if (lastUid != null && lastUid != user.uid && _hasLocalData) {
      state = SyncStatus(SyncPhase.needsAccountChoice,
          lastSyncedAt: state.lastSyncedAt);
      return;
    }
    unawaited(_prefs.setString(lastUidKey, user.uid));
    unawaited(syncNow());
  }

  /// Waits (briefly) until a just-completed sign-in has reached this
  /// controller, then returns the resulting phase; check for
  /// [SyncPhase.needsAccountChoice].
  Future<SyncPhase> afterSignIn() async {
    if (_uid == null) {
      final seen = _userSeen ??= Completer<void>();
      await seen.future.timeout(const Duration(seconds: 5), onTimeout: () {});
    }
    return state.phase;
  }

  /// After signing in to a different account: merge this device's data
  /// into it, or clear this device first ([startFresh]) and download.
  Future<void> resolveAccountChoice({required bool startFresh}) async {
    final uid = _uid;
    if (uid == null || state.phase != SyncPhase.needsAccountChoice) return;
    if (startFresh) await clearLocalData();
    await _prefs.setString(lastUidKey, uid);
    state = SyncStatus(SyncPhase.idle, lastSyncedAt: state.lastSyncedAt);
    await syncNow();
  }

  /// Empties synced data (bookmarks, folders, highlights, notes, plans,
  /// plan progress, reading days) on this device. Call
  /// only while signed out or awaiting the account choice, so the
  /// deletions aren't uploaded.
  Future<void> clearLocalData() async {
    ref.read(bookmarkDataProvider.notifier).clear();
    ref.read(highlightsProvider.notifier).applySynced({});
    ref.read(notesProvider.notifier).applySynced({});
    await CustomPlansSync(ref).write({});
    await PlanProgressSync(ref).write({});
    await ActivePlansSync(ref).write({});
    await ReadingDaysSync(ref).write({});
    // Drop per-account ledgers so a later sign-in treats the wiped device as
    // fresh and pulls from the account instead of uploading tombstones.
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith('sync_ledger.') || key == lastSyncedKey) {
        await _prefs.remove(key);
      }
    }
  }

  /// Called before signing out: uploads pending changes (best effort).
  /// If [forget], the next account to sign in won't be asked to merge.
  Future<void> prepareSignOut({required bool forget}) async {
    _timer?.cancel();
    try {
      await syncNow().timeout(const Duration(seconds: 10));
      await ref
          .read(accountFirestoreProvider)
          .waitForPendingWrites()
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Offline: Firestore keeps the queued writes and sends them later.
    }
    if (forget) await _prefs.remove(lastUidKey);
  }

  /// Runs [task] with sync paused: local changes aren't recorded and
  /// nothing uploads. Used while wiping this device, so a reset can never
  /// delete anything in the account.
  Future<T> whilePaused<T>(Future<T> Function() task) async {
    _timer?.cancel();
    _paused++;
    try {
      await _running; // Let a sync already in flight finish first.
      return await task();
    } finally {
      // Providers invalidated by [task] notify their listeners on a later
      // microtask; keep sync paused until they have.
      await Future<void>.delayed(Duration.zero);
      _paused--;
    }
  }

  void _onLocalChange({Duration? delay}) {
    final uid = _uid;
    if (uid == null ||
        _paused > 0 ||
        state.phase == SyncPhase.needsAccountChoice) {
      return;
    }
    // Timestamp the change now (the next sync would otherwise date it),
    // upload a little later (batched). Changes made while a sync is
    // applying remote data are dated by the follow-up sync.
    if (!_applyingRemote) {
      final engine = ref.read(syncEngineProvider);
      for (final c in _collections) {
        unawaited(engine.recordLocalChanges(uid, c));
      }
    }
    _timer?.cancel();
    _timer = Timer(delay ?? debounce, () => unawaited(syncNow()));
  }

  /// Syncs now (also the "Sync now" button). Concurrent calls share one run.
  Future<void> syncNow() => _running ??= _sync().whenComplete(() {
        _running = null;
      });

  Future<void> _sync() async {
    final uid = _uid;
    if (uid == null ||
        _paused > 0 ||
        state.phase == SyncPhase.needsAccountChoice) {
      return;
    }
    _timer?.cancel();
    state = SyncStatus(SyncPhase.syncing, lastSyncedAt: state.lastSyncedAt);
    try {
      _applyingRemote = true;
      await ref
          .read(syncEngineProvider)
          .sync(uid, _collections)
          .timeout(timeout);
      if (_uid != uid) return; // Signed out meanwhile.
      final now = DateTime.now();
      await _prefs.setInt(lastSyncedKey, now.millisecondsSinceEpoch);
      state = SyncStatus(SyncPhase.idle, lastSyncedAt: now);
    } catch (e) {
      reportNonFatal('Sync failed', code: e.runtimeType.toString());
      if (_uid == uid) {
        state = SyncStatus(SyncPhase.error, lastSyncedAt: state.lastSyncedAt);
      }
    } finally {
      _applyingRemote = false;
    }
  }
}
