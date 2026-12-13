import 'dart:io';

import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../services/app_settings.dart';
import '../services/background_service.dart';
import '../services/notification_service.dart';
import '../widgets/common_widgets.dart';
import '../widgets/app_lock.dart';
import '../models/app_config.dart';
import 'battery_help_screen.dart';
import 'diagnostics_screen.dart';
import 'notification_history_screen.dart';

/// Uygulama ayarları: bildirimler, hatırlatıcılar ve sürüm bilgisi
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings get _s => appSettings;
  bool get _isPatron => sessionManager.isPatron;

  static Map<int, String> get _dayLabels => {
        1: AppStrings.dayMon,
        2: AppStrings.dayTue,
        3: AppStrings.dayWed,
        4: AppStrings.dayThu,
        5: AppStrings.dayFri,
        6: AppStrings.daySat,
        7: AppStrings.daySun,
      };

  Future<void> _applyReminders() async {
    if (_isPatron) return;
    await NotificationService.scheduleReminders(
        settings: _s, personnelId: sessionManager.personnelId);
  }

  Future<bool> _ensurePermission() async {
    final ok = await NotificationService.requestPermission();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.notifPermissionDenied)));
    }
    return ok;
  }

  Future<void> _pickTime(bool isIn) async {
    final t = await showTimePicker(
        context: context,
        initialTime: isIn ? _s.reminderInTime : _s.reminderOutTime);
    if (t == null) return;
    setState(() {
      if (isIn) {
        _s.reminderInTime = t;
      } else {
        _s.reminderOutTime = t;
      }
    });
    await _applyReminders();
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd,
            AppDimens.spacingLg, AppDimens.spacingMd, AppDimens.spacingXs),
        child: Text(title,
            style: const TextStyle(
                fontSize: AppDimens.textCaption,
                fontWeight: FontWeight.bold,
                color: AppColors.primary)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleSettings),
      body: ListView(children: [
        // ═══ Bildirimler ═══
        _section(AppStrings.settingsNotifications),
        Material(
          color: AppColors.cardBackground,
          child: Column(children: [
            SwitchListTile(
              title: Text(_isPatron
                  ? AppStrings.settingsNewRequests
                  : AppStrings.settingsRequestResults),
              subtitle: Text(Platform.isAndroid
                  ? AppStrings.settingsRequestNotifNote
                  : AppStrings.settingsRequestNotifNoteIos),
              value: _s.requestNotifications,
              onChanged: (v) async {
                if (v && !await _ensurePermission()) return;
                setState(() => _s.requestNotifications = v);
                if (v) await BackgroundService.register();
              },
            ),
            if (!_isPatron &&
                appConfig.value.fromServer &&
                appConfig.value.isScreenAllowed(ScreenKey.messages))
              SwitchListTile(
                title: Text(AppStrings.settingsMessageNotif),
                subtitle: Text(Platform.isAndroid
                    ? AppStrings.settingsMessageNotifSub
                    : AppStrings.settingsMessageNotifSubIos),
                value: _s.messageNotifications,
                onChanged: (v) => setState(() => _s.messageNotifications = v),
              ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: Text(AppStrings.titleNotificationHistory),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const NotificationHistoryScreen())),
            ),
          ]),
        ),

        // ═══ Hatırlatıcılar (personel) ═══
        if (!_isPatron) ...[
          _section(AppStrings.settingsReminders),
          Material(
            color: AppColors.cardBackground,
            child: Column(children: [
              SwitchListTile(
                title: Text(AppStrings.settingsReminderIn),
                subtitle: Text(_fmt(_s.reminderInTime)),
                value: _s.reminderIn,
                onChanged: (v) async {
                  if (v && !await _ensurePermission()) return;
                  setState(() => _s.reminderIn = v);
                  await _applyReminders();
                },
              ),
              if (_s.reminderIn)
                ListTile(
                  contentPadding: const EdgeInsets.only(
                      left: 32, right: AppDimens.spacingMd),
                  title: Text(AppStrings.settingsReminderTime),
                  trailing: Text(_fmt(_s.reminderInTime),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                  onTap: () => _pickTime(true),
                ),
              SwitchListTile(
                title: Text(AppStrings.settingsReminderOut),
                subtitle: Text(_fmt(_s.reminderOutTime)),
                value: _s.reminderOut,
                onChanged: (v) async {
                  if (v && !await _ensurePermission()) return;
                  setState(() => _s.reminderOut = v);
                  await _applyReminders();
                },
              ),
              if (_s.reminderOut)
                ListTile(
                  contentPadding: const EdgeInsets.only(
                      left: 32, right: AppDimens.spacingMd),
                  title: Text(AppStrings.settingsReminderTime),
                  trailing: Text(_fmt(_s.reminderOutTime),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                  onTap: () => _pickTime(false),
                ),
              if (_s.reminderIn || _s.reminderOut)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd, 0,
                      AppDimens.spacingMd, AppDimens.spacingMd),
                  child: Wrap(
                    spacing: 6,
                    children: _dayLabels.entries.map((e) {
                      final on = _s.reminderDays.contains(e.key);
                      return FilterChip(
                        label: Text(e.value),
                        selected: on,
                        onSelected: (v) async {
                          final d = {..._s.reminderDays};
                          v ? d.add(e.key) : d.remove(e.key);
                          setState(() => _s.reminderDays = d);
                          await _applyReminders();
                        },
                      );
                    }).toList(),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(AppDimens.spacingMd, 0,
                    AppDimens.spacingMd, AppDimens.spacingMd),
                child: Text(AppStrings.settingsReminderNote,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        color: AppColors.textSecondary)),
              ),
            ]),
          ),
        ],

        // ═══ Güvenlik ═══
        _section(AppStrings.settingsSecurity),
        Material(
          color: AppColors.cardBackground,
          child: SwitchListTile(
            secondary: const Icon(Icons.fingerprint),
            title: Text(AppStrings.settingsBiometric),
            subtitle: Text(AppStrings.settingsBiometricSub),
            value: _s.biometricLock,
            onChanged: (v) async {
              if (v) {
                final ok = await AppLock.verifyNow();
                if (!ok) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(AppStrings.biometricUnavailable)));
                  }
                  return;
                }
              }
              setState(() => _s.biometricLock = v);
            },
          ),
        ),

        // ═══ Görünüm ═══
        _section(AppStrings.settingsAppearance),
        Material(
          color: AppColors.cardBackground,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.dark_mode_outlined),
              title: Text(AppStrings.settingsTheme),
              trailing: DropdownButton<ThemeMode>(
                value: _s.themeMode,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text(AppStrings.themeSystem)),
                  DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text(AppStrings.themeLight)),
                  DropdownMenuItem(
                      value: ThemeMode.dark, child: Text(AppStrings.themeDark)),
                ],
                onChanged: (m) {
                  if (m == null) return;
                  setState(() => _s.themeMode = m);
                  appRootKey.currentState?.applyAppearance();
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(AppStrings.settingsLanguage),
              trailing: DropdownButton<String>(
                value: _s.language,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(
                      value: 'system', child: Text(AppStrings.langSystem)),
                  DropdownMenuItem(value: 'tr', child: Text(AppStrings.langTr)),
                  DropdownMenuItem(value: 'en', child: Text(AppStrings.langEn)),
                ],
                onChanged: (l) {
                  if (l == null) return;
                  setState(() => _s.language = l);
                  appRootKey.currentState?.applyAppearance();
                  // Hatırlatıcı metinleri yeni dilde kurulsun
                  _applyReminders();
                },
              ),
            ),
          ]),
        ),

        // ═══ Cihaz ═══
        _section(AppStrings.settingsDevice),
        Material(
          color: AppColors.cardBackground,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.battery_alert_outlined),
              title: Text(AppStrings.titleBatteryHelp),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BatteryHelpScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.phonelink_setup_outlined),
              title: Text(AppStrings.titleDiagnostics),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const DiagnosticsScreen())),
            ),
          ]),
        ),

        // ═══ Hakkında ═══
        _section(AppStrings.settingsAbout),
        Material(
          color: AppColors.cardBackground,
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(AppStrings.settingsVersion),
            trailing: Text(appVersion,
                style: TextStyle(color: AppColors.textSecondary)),
          ),
        ),
        const SizedBox(height: AppDimens.spacingXl),
      ]),
    );
  }
}
