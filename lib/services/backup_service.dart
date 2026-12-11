import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local_storage/preferences_service.dart';
import '../l10n/l10n.dart';
import '../services/bible_database_service.dart';
import '../services/device_reset.dart';
import '../services/translation_pack_store.dart';
import '../state/auth_provider.dart';
import '../state/locale_provider.dart';
import '../state/reading_plan_provider.dart';
import '../state/reminders_provider.dart';
import '../state/search_settings_provider.dart';
import '../sync/bible_sync.dart';

import '../state/bible_nav_settings_provider.dart';
import '../state/read_settings_provider.dart';
import '../state/study_layout_provider.dart';
import '../state/theme_provider.dart';
import '../state/typography_provider.dart';
import '../state/surface_style_provider.dart';

class BackupService {
  static const int currentVersion = 1;

  static const Set<String> _excludedExactKeys = {
    'sotd_day',
    'sotd_id',
    'account_signed_out_by_user',
    'account_restore_prompt_dismissed',
  };

  /// Keys tied to this device's sync state or ephemeral daily caches must
  /// never be exported to or overwritten from a backup file.
  @visibleForTesting
  static bool isExcludedFromBackup(String key) =>
      key.startsWith('sync_') ||
      key.startsWith('daily_cache_') ||
      _excludedExactKeys.contains(key);

  @visibleForTesting
  static Map<String, dynamic> collectBackupPrefs(SharedPreferences prefs) {
    final data = <String, dynamic>{};
    for (final key in prefs.getKeys()) {
      if (!isExcludedFromBackup(key)) {
        data[key] = prefs.get(key);
      }
    }
    return data;
  }

  /// Replaces non-excluded preferences with [data] while preserving device
  /// sync keys. Returns the number of skipped entries.
  @visibleForTesting
  static Future<int> restoreBackupPrefs(
      SharedPreferences prefs, Map<String, dynamic> data) async {
    for (final key in prefs.getKeys().toList()) {
      if (!isExcludedFromBackup(key)) {
        await prefs.remove(key);
      }
    }

    var skippedKeys = 0;
    for (final entry in data.entries) {
      final key = entry.key;
      if (isExcludedFromBackup(key)) continue;
      final value = entry.value;
      try {
        if (value is String) {
          await prefs.setString(key, value);
        } else if (value is int) {
          await prefs.setInt(key, value);
        } else if (value is double) {
          await prefs.setDouble(key, value);
        } else if (value is bool) {
          await prefs.setBool(key, value);
        } else if (value is List) {
          await prefs.setStringList(key, [for (final e in value) e.toString()]);
        } else if (value == null) {
          await prefs.remove(key);
        } else {
          skippedKeys++;
        }
      } catch (_) {
        skippedKeys++;
      }
    }
    return skippedKeys;
  }

  static Future<void> exportData(BuildContext context, WidgetRef ref) async {
    try {
      final prefs = ref.read(preferencesProvider).prefs;
      final data = collectBackupPrefs(prefs);

      // Installed downloadable packs (ids only — pack files themselves
      // are re-downloaded after restore, not backed up).
      List<String> packIds = [];
      try {
        final installed = await bibleDbService.getTranslations();
        packIds = [
          for (final t in installed)
            if (!TranslationPackStore.isCoreId(t.translationId))
              t.translationId,
        ];
      } catch (_) {}

      final backup = {
        'version': currentVersion,
        'timestamp': DateTime.now().toIso8601String(),
        'packs': packIds,
        'data': data,
      };

      final jsonString = jsonEncode(backup);

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/blessed_bible_backup.json');
      await file.writeAsString(jsonString);

      if (context.mounted) {
        final box = context.findRenderObject() as RenderBox?;
        await SharePlus.instance.share(ShareParams(
          files: [XFile(file.path)],
          subject: context.l10n.backupShareSubject,
          sharePositionOrigin:
              box != null ? box.localToGlobal(Offset.zero) & box.size : null,
        ));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backupExportFailed('$e'))),
        );
      }
    }
  }

  static Future<void> importData(
      BuildContext context, WidgetRef ref, String jsonString) async {
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map ||
          !decoded.containsKey('version') ||
          !decoded.containsKey('data')) {
        throw const FormatException('Invalid backup file format');
      }
      final backupVersion = decoded['version'] as int? ?? 0;
      if (backupVersion > currentVersion) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(context.l10n.backupNewerVersion(backupVersion))));
        }
        return;
      }

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Invalid backup data structure');
      }

      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.l10n.backupConfirmTitle),
          content: Text(ctx.l10n.backupConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(ctx.l10n.commonCancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error),
              child: Text(ctx.l10n.settingsRestore,
                  style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      final prefs = ref.read(preferencesProvider).prefs;
      late int skippedKeys;

      Future<void> applyRestore() async {
        skippedKeys = await restoreBackupPrefs(prefs, data);

        // Invalidate providers to force reload from new SharedPreferences data.
        invalidateUserDataProviders(ref.invalidate);
        ref.invalidate(appLocaleProvider);
        ref.invalidate(currentActivePlanIdProvider);
        ref.invalidate(remindersProvider);
        ref.invalidate(searchSettingsProvider);
        ref.invalidate(bibleNavSettingsProvider);
        ref.invalidate(readSettingsProvider);
        ref.invalidate(studyLayoutProvider);
        ref.invalidate(themeProvider);
        ref.invalidate(typographyProvider);
        ref.invalidate(earthHeavenStyleProvider);
        ref.invalidate(surfaceStyleProvider);
      }

      if (ref.exists(syncControllerProvider)) {
        await ref
            .read(syncControllerProvider.notifier)
            .whilePaused(applyRestore);
        if (ref.read(accountUserProvider).value != null) {
          unawaited(ref.read(syncControllerProvider.notifier).syncNow());
        }
      } else {
        await applyRestore();
      }

      // Downloaded packs are not in the backup: tell the user which
      // ones to re-download from the translation picker.
      Set<String> installedIds = {};
      try {
        final installed = await bibleDbService.getTranslations();
        installedIds = {for (final t in installed) t.translationId};
      } catch (_) {}
      final backedPacks = [
        for (final e in (decoded['packs'] as List? ?? const [])) e.toString()
      ].where((id) => !installedIds.contains(id)).toList();

      if (context.mounted) {
        final l10n = context.l10n;
        final details = [
          if (skippedKeys > 0) l10n.backupSkippedValues(skippedKeys),
          if (backedPacks.isNotEmpty)
            l10n.backupRedownload(backedPacks.length, backedPacks.join(', ')),
        ].join('. ');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(details.isEmpty
                  ? l10n.backupRestored
                  : l10n.backupRestoredWithDetails(details))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backupRestoreFailed('$e'))),
        );
      }
    }
  }
}
