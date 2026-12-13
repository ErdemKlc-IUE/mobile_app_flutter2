import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_errors.dart';
import 'api_service.dart';
import 'device_capabilities.dart';
import 'session_manager.dart';

/// Cihazı sunucuya kaydeder (`device-token`). Anlık bildirim kullanılmadığı
/// için `push_provider: none` gönderilir; kayıt web panelindeki cihaz
/// listesini ve sürüm/uyumluluk bilgisini besler.
class DeviceRegistration {
  static const _kLast = 'device_reg_last';
  static const interval = Duration(hours: 24);

  /// Sunucuya gönderilecek gövde
  static Map<String, dynamic> buildBody({
    required bool patron,
    required String deviceId,
    required int appBuild,
    required DeviceCapabilities device,
    required String platform,
    String? locale,
  }) =>
      {
        if (patron) 'device_id': deviceId,
        'platform': platform,
        'push_provider': 'none',
        'token': '',
        'app_build': appBuild < 0 ? 0 : appBuild,
        if (locale != null && locale.isNotEmpty) 'locale': _cut(locale, 20),
        if (device.gms != null) 'gms': device.gms,
        'installer': _cut(device.installerName, 40),
        if (device.manufacturer.isNotEmpty)
          'manufacturer': _cut(device.manufacturer, 100),
        if (device.model.isNotEmpty) 'model': _cut(device.model, 100),
        if (device.osVersion.isNotEmpty)
          'os_version': _cut(device.osVersion, 60),
      };

  static String _cut(String s, int max) =>
      s.length <= max ? s : s.substring(0, max);

  static String _key(SessionManager s) =>
      '${_kLast}_${s.companyCode}_${s.isPatron ? 'patron' : s.personnelId}';

  /// Girişten sonra ([force]) ve en fazla günde bir kez kayıt gönderir.
  /// Sunucuda özellik yoksa (404) ya da hata olursa sessizce geçer.
  static Future<void> sync(
      SharedPreferences prefs, SessionManager session, ApiService api,
      {required int appBuild, bool force = false, DateTime? now}) async {
    if (!session.isLoggedIn) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final key = _key(session);
    final t = now ?? DateTime.now();
    final last = prefs.getInt(key);
    if (!force &&
        last != null &&
        t.millisecondsSinceEpoch - last < interval.inMilliseconds &&
        t.millisecondsSinceEpoch >= last) {
      return;
    }
    try {
      final locale = WidgetsBinding.instance.platformDispatcher.locale;
      await api.registerDevice(buildBody(
        patron: session.isPatron,
        deviceId: await session.getDeviceId(),
        appBuild: appBuild,
        device: DeviceCapabilities.current,
        platform: Platform.isIOS ? 'ios' : 'android',
        locale: locale.toLanguageTag(),
      ));
      await prefs.setInt(key, t.millisecondsSinceEpoch);
    } catch (e) {
      if (!isFeatureMissing(e)) debugPrint('Cihaz kaydı gönderilemedi: $e');
    }
  }

  /// Çıkıştan önce (oturum hâlâ açıkken) cihaz kaydını siler.
  static Future<void> remove(
      SharedPreferences prefs, SessionManager session, ApiService api) async {
    if (!session.isLoggedIn) return;
    final key = _key(session);
    try {
      await api
          .unregisterDevice(await session.getDeviceId())
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
    await prefs.remove(key);
  }
}
