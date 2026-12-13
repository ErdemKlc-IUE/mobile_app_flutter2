import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcı ayarları (cihazda saklanır; sunucuya gönderilmez).
class AppSettings {
  static const _kRequestNotif = 'set_request_notif';
  static const _kMessageNotif = 'set_message_notif';
  static const _kReminderIn = 'set_reminder_in';
  static const _kReminderInTime = 'set_reminder_in_time';
  static const _kReminderOut = 'set_reminder_out';
  static const _kReminderOutTime = 'set_reminder_out_time';
  static const _kReminderDays = 'set_reminder_days';
  static const _kNotifAsked = 'set_notif_permission_asked';
  static const _kBiometric = 'set_biometric_lock';
  static const _kTheme = 'set_theme_mode';
  static const _kLanguage = 'set_language';

  final SharedPreferences prefs;
  AppSettings(this.prefs);

  static Future<AppSettings> load() async =>
      AppSettings(await SharedPreferences.getInstance());

  /// Patron: yeni talep bildirimleri; personel: talep sonucu bildirimleri
  bool get requestNotifications => prefs.getBool(_kRequestNotif) ?? true;
  set requestNotifications(bool v) => prefs.setBool(_kRequestNotif, v);

  /// Yeni yönetici mesajında bildirim gösterilsin mi (personel)
  bool get messageNotifications => prefs.getBool(_kMessageNotif) ?? true;
  set messageNotifications(bool v) => prefs.setBool(_kMessageNotif, v);

  bool get reminderIn => prefs.getBool(_kReminderIn) ?? false;
  set reminderIn(bool v) => prefs.setBool(_kReminderIn, v);

  bool get reminderOut => prefs.getBool(_kReminderOut) ?? false;
  set reminderOut(bool v) => prefs.setBool(_kReminderOut, v);

  TimeOfDay get reminderInTime =>
      _parse(prefs.getString(_kReminderInTime)) ??
      const TimeOfDay(hour: 8, minute: 45);
  set reminderInTime(TimeOfDay t) => prefs.setString(_kReminderInTime, _fmt(t));

  TimeOfDay get reminderOutTime =>
      _parse(prefs.getString(_kReminderOutTime)) ??
      const TimeOfDay(hour: 18, minute: 0);
  set reminderOutTime(TimeOfDay t) =>
      prefs.setString(_kReminderOutTime, _fmt(t));

  /// Hatırlatıcı günleri: DateTime.monday (1) … DateTime.sunday (7)
  Set<int> get reminderDays {
    final l = prefs.getStringList(_kReminderDays);
    if (l == null) return {1, 2, 3, 4, 5};
    return l.map(int.tryParse).whereType<int>().toSet();
  }

  set reminderDays(Set<int> d) => prefs.setStringList(
      _kReminderDays, (d.toList()..sort()).map((e) => '$e').toList());

  /// Bildirim izni bir kez soruldu mu (her açılışta sormamak için)
  bool get notificationPermissionAsked => prefs.getBool(_kNotifAsked) ?? false;
  set notificationPermissionAsked(bool v) => prefs.setBool(_kNotifAsked, v);

  /// Biyometrik uygulama kilidi
  bool get biometricLock => prefs.getBool(_kBiometric) ?? false;
  set biometricLock(bool v) => prefs.setBool(_kBiometric, v);

  /// Tema: system / light / dark. Seçim yapılmamışsa açık tema.
  ThemeMode get themeMode {
    switch (prefs.getString(_kTheme)) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  set themeMode(ThemeMode m) => prefs.setString(
      _kTheme,
      m == ThemeMode.light
          ? 'light'
          : m == ThemeMode.dark
              ? 'dark'
              : 'system');

  /// Dil: 'system', 'tr' veya 'en'
  String get language => prefs.getString(_kLanguage) ?? 'system';
  set language(String v) => prefs.setString(_kLanguage, v);

  static String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static TimeOfDay? _parse(String? s) {
    if (s == null) return null;
    final p = s.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }
}
