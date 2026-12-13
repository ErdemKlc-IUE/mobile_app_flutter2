import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Uygulamanın nereden kurulduğu
enum InstallSource { play, appGallery, appStore, manual }

/// Cihazın uyumlulukla ilgili özellikleri: Google Play Hizmetleri var mı,
/// uygulama nereden kuruldu, üretici/model. Açılışta bir kez okunur.
class DeviceCapabilities {
  /// Android'de Google Play Hizmetleri kurulu ve etkin mi (iOS'ta null)
  final bool? gms;
  final InstallSource installer;

  /// Kurulumu yapan paketin adı (ör. com.android.vending); bilinmiyorsa boş
  final String installerPackage;
  final String manufacturer;
  final String model;
  final String osVersion;

  const DeviceCapabilities({
    this.gms,
    this.installer = InstallSource.manual,
    this.installerPackage = '',
    this.manufacturer = '',
    this.model = '',
    this.osVersion = '',
  });

  static DeviceCapabilities current = const DeviceCapabilities();

  static const _channel = MethodChannel('com.pdks.mobile/device');

  static InstallSource sourceOf(String? installerPackage) {
    switch (installerPackage) {
      case 'com.android.vending':
        return InstallSource.play;
      case 'com.huawei.appmarket':
        return InstallSource.appGallery;
      default:
        return InstallSource.manual;
    }
  }

  /// Sunucuya ve tanılama ekranına yazılan kısa ad
  String get installerName => switch (installer) {
        InstallSource.play => 'play',
        InstallSource.appGallery => 'appgallery',
        InstallSource.appStore => 'appstore',
        InstallSource.manual => 'manual',
      };

  static Future<void> init() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        String? installerPkg;
        try {
          installerPkg = (await PackageInfo.fromPlatform()).installerStore;
        } catch (_) {}
        bool? gms;
        try {
          gms = await _channel.invokeMethod<bool>('isGmsAvailable');
        } catch (_) {}
        current = DeviceCapabilities(
          gms: gms,
          installer: sourceOf(installerPkg),
          installerPackage: installerPkg ?? '',
          manufacturer: a.manufacturer,
          model: a.model,
          osVersion: 'Android ${a.version.release} (API ${a.version.sdkInt})',
        );
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        current = DeviceCapabilities(
          installer: InstallSource.appStore,
          manufacturer: 'Apple',
          model: i.utsname.machine,
          osVersion: 'iOS ${i.systemVersion}',
        );
      }
    } catch (e) {
      debugPrint('Cihaz bilgisi okunamadı: $e');
    }
  }

  /// Android pil optimizasyonu ayarlarını açar. Açılamazsa false.
  static Future<bool> openBatterySettings() => _open('openBatterySettings');

  /// Uygulamanın sistem ayarları sayfasını açar.
  static Future<bool> openAppSettings() => _open('openAppSettings');

  static Future<bool> _open(String method) async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } catch (_) {
      return false;
    }
  }
}
