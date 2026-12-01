import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_strings.dart';

/// Google Play uygulama içi güncelleme (esnek). Günde en fazla bir kez kontrol eder.
/// Yalnızca Play Store'dan yüklenmiş sürümlerde çalışır.
class UpdateService {
  static const _kLastCheck = 'update_last_check';
  static bool _running = false;

  static Future<void> checkAndPrompt(BuildContext context) async {
    if (!Platform.isAndroid || kDebugMode || _running) return;
    _running = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_kLastCheck) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - last < const Duration(hours: 20).inMilliseconds) return;
      await prefs.setInt(_kLastCheck, now);

      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable ||
          !info.flexibleUpdateAllowed) {
        return;
      }
      final r = await InAppUpdate.startFlexibleUpdate();
      if (r != AppUpdateResult.success || !context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        duration: const Duration(days: 1),
        content: Text(AppStrings.updateDownloaded),
        action: SnackBarAction(
            label: AppStrings.updateRestart,
            onPressed: () => InAppUpdate.completeFlexibleUpdate()),
      ));
    } catch (e) {
      debugPrint('Güncelleme kontrolü yapılamadı: $e');
    } finally {
      _running = false;
    }
  }
}
