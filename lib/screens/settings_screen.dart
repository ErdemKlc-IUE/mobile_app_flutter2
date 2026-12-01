import 'dart:io';

import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../services/app_settings.dart';
import '../services/background_service.dart';
import '../services/notification_service.dart';
import '../widgets/common_widgets.dart';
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

  static const _dayLabels = {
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
          const SnackBar(content: Text(AppStrings.notifPermissionDenied)));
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
      appBar: const PdksToolbar(title: AppStrings.titleSettings),
      body: ListView(children: [
        // ═══ Bildirimler ═══
        _section(AppStrings.settingsNotifications),
        Container(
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
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text(AppStrings.titleNotificationHistory),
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
          Container(
            color: AppColors.cardBackground,
            child: Column(children: [
              SwitchListTile(
                title: const Text(AppStrings.settingsReminderIn),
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
                  title: const Text(AppStrings.settingsReminderTime),
                  trailing: Text(_fmt(_s.reminderInTime),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                  onTap: () => _pickTime(true),
                ),
              SwitchListTile(
                title: const Text(AppStrings.settingsReminderOut),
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
                  title: const Text(AppStrings.settingsReminderTime),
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
              const Padding(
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

        // ═══ Hakkında ═══
        _section(AppStrings.settingsAbout),
        Container(
          color: AppColors.cardBackground,
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text(AppStrings.settingsVersion),
            trailing: Text(appVersion,
                style: const TextStyle(color: AppColors.textSecondary)),
          ),
        ),
        const SizedBox(height: AppDimens.spacingXl),
      ]),
    );
  }
}
