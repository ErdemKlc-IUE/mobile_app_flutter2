import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../models/app_config.dart';
import 'device_capabilities.dart';

/// Uygulama güncellemeleri. Zorunlu güncelleme yoktur.
///
/// - Play Store'dan kurulan sürümde Google Play uygulama içi (esnek)
///   güncelleme kullanılır. Play dışından (APK, AppGallery) kurulan sürümde
///   Play Core çağrılmaz; çağrılırsa "uygulamayı Play'den edinin" ekranı açılır.
/// - Diğer kurulumlarda mağaza sayfası ya da sunucunun verdiği APK adresi
///   tarayıcıda açılır.
class UpdateService {
  static const _kLastCheck = 'update_last_check';
  static const _kDismissedBuild = 'update_dismissed_build';
  static const _kDismissedAt = 'update_dismissed_at';
  static bool _running = false;

  /// Güncelleme kartı kapatıldıktan sonra yeniden gösterilmeden önceki süre
  static const dismissFor = Duration(hours: 24);

  static bool get _fromPlay =>
      DeviceCapabilities.current.installer == InstallSource.play;

  /// Günde en fazla bir kez, yalnız Play kurulumunda otomatik kontrol.
  static Future<void> checkAndPrompt(BuildContext context) async {
    if (!Platform.isAndroid || kDebugMode || _running || !_fromPlay) return;
    _running = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_kLastCheck) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - last < const Duration(hours: 20).inMilliseconds) return;
      await prefs.setInt(_kLastCheck, now);
      if (!context.mounted) return;
      await _playFlexibleUpdate(context);
    } catch (e) {
      debugPrint('Güncelleme kontrolü yapılamadı: $e');
    } finally {
      _running = false;
    }
  }

  /// Play esnek güncellemesi. Başlatılabildiyse true.
  static Future<bool> _playFlexibleUpdate(BuildContext context) async {
    final info = await InAppUpdate.checkForUpdate();
    if (info.updateAvailability != UpdateAvailability.updateAvailable ||
        !info.flexibleUpdateAllowed) {
      return false;
    }
    final r = await InAppUpdate.startFlexibleUpdate();
    if (r != AppUpdateResult.success || !context.mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(days: 1),
      content: Text(AppStrings.updateDownloaded),
      action: SnackBarAction(
          label: AppStrings.updateRestart,
          onPressed: () => InAppUpdate.completeFlexibleUpdate()),
    ));
    return true;
  }

  // ── Sunucunun bildirdiği yeni sürüm (güncelleme kartı) ──

  /// Kart gösterilmeli mi? [dismissedBuild]/[dismissedAt]: kullanıcının en son
  /// kapattığı sürüm ve zamanı.
  static bool shouldShow(UpdateNotice? notice, int currentBuild,
      {int? dismissedBuild, DateTime? dismissedAt, DateTime? now}) {
    if (notice == null || currentBuild <= 0) return false;
    if (notice.latestBuild <= currentBuild) return false;
    if (dismissedBuild == notice.latestBuild && dismissedAt != null) {
      final since = (now ?? DateTime.now()).difference(dismissedAt);
      if (!since.isNegative && since < dismissFor) return false;
    }
    return true;
  }

  static bool shouldShowNow(
          UpdateNotice? notice, int currentBuild, SharedPreferences prefs) =>
      shouldShow(notice, currentBuild,
          dismissedBuild: prefs.getInt(_kDismissedBuild),
          dismissedAt: prefs.getInt(_kDismissedAt) == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(
                  prefs.getInt(_kDismissedAt)!));

  static Future<void> dismiss(
      UpdateNotice notice, SharedPreferences prefs) async {
    await prefs.setInt(_kDismissedBuild, notice.latestBuild);
    await prefs.setInt(_kDismissedAt, DateTime.now().millisecondsSinceEpoch);
  }

  /// Bu kurulumda "Güncelle" düğmesinin gideceği bir yer var mı?
  static bool canUpdate(UpdateNotice notice) {
    switch (DeviceCapabilities.current.installer) {
      case InstallSource.play:
      case InstallSource.appGallery:
      case InstallSource.appStore:
        return true;
      case InstallSource.manual:
        return notice.apkUrl != null;
    }
  }

  /// "Güncelle": kurulum kaynağına göre doğru yere götürür. Başarısızsa false.
  static Future<bool> startUpdate(
      BuildContext context, UpdateNotice notice) async {
    const pkg = AppReviewConfig.androidPackageName;
    try {
      switch (DeviceCapabilities.current.installer) {
        case InstallSource.play:
          try {
            if (await _playFlexibleUpdate(context)) return true;
          } catch (_) {}
          return await _launch('market://details?id=$pkg') ||
              await _launch(
                  'https://play.google.com/store/apps/details?id=$pkg');
        case InstallSource.appGallery:
          return await _launch('appmarket://details?id=$pkg');
        case InstallSource.appStore:
          return await _launch(
              'https://apps.apple.com/app/id${AppReviewConfig.iosAppStoreId}');
        case InstallSource.manual:
          final url = notice.apkUrl;
          return url != null && await _launch(url);
      }
    } catch (e) {
      debugPrint('Güncelleme başlatılamadı: $e');
      return false;
    }
  }

  static Future<bool> _launch(String url) async {
    try {
      return await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
