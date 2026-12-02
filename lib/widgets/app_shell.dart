import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_theme.dart';
import 'app_lock.dart';
import 'offline_banner.dart';

/// MaterialApp.builder: tüm ekranların ortak kabuğu.
///
/// - Saat seçiciler her zaman 24 saat biçiminde.
/// - Android 15+ uygulamayı kenardan kenara çizer; alttaki sistem
///   navigasyon çubuğu (3 düğmeli ya da hareket çubuğu) içeriğin üstüne
///   biner. Alt SafeArea burada bir kez uygulanır, böylece hiçbir ekranın
///   son satırı ya da alt düğmesi çubuğun altında kalmaz.
/// - Biyometrik kilit ve çevrimdışı bandı tüm ekranların üzerinde.
Widget buildAppShell(BuildContext context, Widget? child) {
  final mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(alwaysUse24HourFormat: true),
    child: ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: AppLock(
          child: Column(children: [
            Expanded(child: child ?? const SizedBox.shrink()),
            const OfflineBanner(),
          ]),
        ),
      ),
    ),
  );
}

/// Durum ve navigasyon çubuğu simge renklerini temaya göre ayarlar.
void applySystemBars() {
  final dark = AppColors.isDark;
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // turuncu AppBar üzerinde
    statusBarBrightness: Brightness.dark, // iOS
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
  ));
}
