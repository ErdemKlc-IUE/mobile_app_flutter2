import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../constants/app_strings.dart';
import 'app_settings.dart';
import 'check_in_guard.dart';
import 'notification_history.dart';

/// Bildirime dokununca açılacak yer
class NotifPayload {
  static const approvals = 'approvals';
  static const leave = 'leave';
  static const advance = 'advance';
  static const checkin = 'checkin';
  static const messages = 'messages';

  /// Anket bildirimi: `poll:ID`; eylem düğmesiyle `poll:ID#yes` / `poll:ID#no`
  static const pollPrefix = 'poll:';
  static String poll(int id) => '$pollPrefix$id';

  /// (anket kimliği, düğme cevabı) — anket bildirimi değilse null
  static (int, String?)? parsePoll(String? payload) {
    if (payload == null || !payload.startsWith(pollPrefix)) return null;
    final parts = payload.substring(pollPrefix.length).split('#');
    final id = int.tryParse(parts.first);
    if (id == null || id <= 0) return null;
    final answer = parts.length > 1 ? parts[1] : null;
    return (id, answer == 'yes' || answer == 'no' ? answer : null);
  }
}

/// Yerel bildirimler: giriş/çıkış hatırlatıcıları ve talep bildirimleri.
/// Sunucu push göndermediği için bildirimler cihazda üretilir.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Bildirime dokunulduğunda çağrılır (uygulama açıkken veya arka plandayken)
  static void Function(String? payload)? onTap;

  static const _chReminders = 'pdks_reminders';
  static const _chRequests = 'pdks_requests';
  static const _chMessages = 'pdks_messages';
  static const _chPolls = 'pdks_overtime_polls';

  /// Hatırlatıcı kimlikleri: 1000 + gün*2 + (0 giriş / 1 çıkış), 7 günlük pencere
  static const _reminderBase = 1000;
  static const _reminderWindowDays = 7;

  static int _nextId() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000;

  static Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (r) => onTap?.call(_payloadOf(r)),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Bildirim servisi başlatılamadı: $e');
    }
  }

  /// Eylem düğmesine basıldıysa düğme kimliği payload'a eklenir
  static String? _payloadOf(NotificationResponse r) {
    final action = r.actionId;
    return action == null || action.isEmpty || r.payload == null
        ? r.payload
        : '${r.payload}#$action';
  }

  /// Uygulama bir bildirime dokunularak açıldıysa payload'ı döndürür
  static Future<String?> launchPayload() async {
    try {
      final d = await _plugin.getNotificationAppLaunchDetails();
      if (d?.didNotificationLaunchApp ?? false) {
        final r = d!.notificationResponse;
        return r == null ? null : _payloadOf(r);
      }
    } catch (_) {}
    return null;
  }

  /// Android 13+ ve iOS'ta bildirim izni ister. true: izin var
  static Future<bool> requestPermission() async {
    await init();
    try {
      if (Platform.isAndroid) {
        final a = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await a?.requestNotificationsPermission() ?? true;
      }
      if (Platform.isIOS) {
        final i = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await i?.requestPermissions(
                alert: true, badge: true, sound: true) ??
            false;
      }
    } catch (_) {}
    return false;
  }

  static NotificationDetails _details(String channel) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel,
        switch (channel) {
          _chReminders => AppStrings.notifChannelReminders,
          _chMessages => AppStrings.notifChannelMessages,
          _ => AppStrings.notifChannelRequests,
        },
        channelDescription: switch (channel) {
          _chReminders => AppStrings.notifChannelRemindersDesc,
          _chMessages => AppStrings.notifChannelMessagesDesc,
          _ => AppStrings.notifChannelRequestsDesc,
        },
        importance: Importance.high,
        priority: Priority.high,
        color: const Color(0xFFFF6D00),
        icon: '@drawable/ic_stat_notify',
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  /// Yönetici mesajı bildirimi. Mesajın kendisi Mesajlar ekranında durduğu
  /// için yerel bildirim geçmişine eklenmez.
  static Future<void> showMessage(
      {required String title, required String body}) async {
    await init();
    try {
      await _plugin.show(
          id: _nextId(),
          title: title,
          body: body,
          notificationDetails: _details(_chMessages),
          payload: NotifPayload.messages);
    } catch (e) {
      debugPrint('Bildirim gösterilemedi: $e');
    }
  }

  /// Fazla mesai anketi bildirimi. Android'de "Katılacağım / Katılamayacağım"
  /// düğmeleri vardır; düğme uygulamayı açar ve cevabı gönderir.
  static Future<void> showPoll(
      {required int pollId,
      required String title,
      required String body,
      bool withActions = true}) async {
    await init();
    try {
      await _plugin.show(
          // Aynı anketin bildirimi (ilk bildirim / hatırlatma) üst üste binsin
          id: 200000 + pollId % 100000,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _chPolls,
              AppStrings.notifChannelPolls,
              channelDescription: AppStrings.notifChannelPollsDesc,
              importance: Importance.high,
              priority: Priority.high,
              color: const Color(0xFFFF6D00),
              icon: '@drawable/ic_stat_notify',
              actions: withActions
                  ? [
                      AndroidNotificationAction('yes', AppStrings.pollYes,
                          showsUserInterface: true, cancelNotification: true),
                      AndroidNotificationAction('no', AppStrings.pollNo,
                          showsUserInterface: true, cancelNotification: true),
                    ]
                  : null,
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          payload: NotifPayload.poll(pollId));
    } catch (e) {
      debugPrint('Bildirim gösterilemedi: $e');
    }
  }

  /// Talep bildirimi göster ve geçmişe ekle
  static Future<void> showRequest(
      {required String title, required String body, String? payload}) async {
    await init();
    try {
      await _plugin.show(
          id: _nextId(),
          title: title,
          body: body,
          notificationDetails: _details(_chRequests),
          payload: payload);
    } catch (e) {
      debugPrint('Bildirim gösterilemedi: $e');
    }
    await NotificationHistory.add(NotificationEntry(
        time: DateTime.now(), title: title, body: body, payload: payload));
  }

  static int _reminderId(int dayOffset, bool isIn) =>
      _reminderBase + dayOffset * 2 + (isIn ? 0 : 1);

  static Future<void> cancelAllReminders() async {
    await init();
    for (var d = 0; d <= _reminderWindowDays; d++) {
      for (final isIn in [true, false]) {
        try {
          await _plugin.cancel(id: _reminderId(d, isIn));
        } catch (_) {}
      }
    }
  }

  /// Önümüzdeki 7 gün için hatırlatıcıları yeniden kurar. Uygulama açılışında,
  /// ayar değişince, giriş-çıkıştan sonra ve arka plan görevinde çağrılır.
  /// Bugün zaten giriş (veya çıkış) yapıldıysa bugünkü hatırlatma kurulmaz.
  static Future<void> scheduleReminders(
      {required AppSettings settings, required int personnelId}) async {
    await init();
    if (!_ready) return;
    await cancelAllReminders();
    if (!settings.reminderIn && !settings.reminderOut) return;

    final guard = CheckInGuard(settings.prefs);
    final last = guard.lastSuccessAt(personnelId);
    final lastAction = guard.lastAction(personnelId);
    final now = tz.TZDateTime.now(tz.local);
    final lastToday = last != null &&
        last.year == now.year &&
        last.month == now.month &&
        last.day == now.day;
    // Bugün herhangi bir başarılı işlem varsa giriş yapılmış sayılır
    final checkedInToday = lastToday;
    final checkedOutToday = lastToday && lastAction == 'out';
    final days = settings.reminderDays;

    for (var d = 0; d < _reminderWindowDays; d++) {
      final day = tz.TZDateTime(tz.local, now.year, now.month, now.day + d);
      if (!days.contains(day.weekday)) continue;
      for (final isIn in [true, false]) {
        if (isIn && !settings.reminderIn) continue;
        if (!isIn && !settings.reminderOut) continue;
        if (d == 0 && isIn && checkedInToday) continue;
        if (d == 0 && !isIn && checkedOutToday) continue;
        final t = isIn ? settings.reminderInTime : settings.reminderOutTime;
        final at = tz.TZDateTime(
            tz.local, day.year, day.month, day.day, t.hour, t.minute);
        if (!at.isAfter(now)) continue;
        try {
          await _plugin.zonedSchedule(
            id: _reminderId(d, isIn),
            scheduledDate: at,
            notificationDetails: _details(_chReminders),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title:
                isIn ? AppStrings.reminderInTitle : AppStrings.reminderOutTitle,
            body: isIn ? AppStrings.reminderInBody : AppStrings.reminderOutBody,
            payload: NotifPayload.checkin,
          );
        } catch (e) {
          debugPrint('Hatırlatıcı kurulamadı: $e');
        }
      }
    }
  }

  /// Bugünkü giriş/çıkış hatırlatıcısını iptal eder (işlem yapıldıktan sonra)
  static Future<void> cancelTodayReminder(String? direction) async {
    await init();
    try {
      if (direction == 'out') {
        await _plugin.cancel(id: _reminderId(0, false));
      }
      await _plugin.cancel(id: _reminderId(0, true));
    } catch (_) {}
  }

  /// Arka plan isolate'i için: SharedPreferences tabanlı ayarlarla hatırlatıcı tazele
  static Future<void> refreshRemindersFromPrefs(int personnelId) async {
    final s = AppSettings(await SharedPreferences.getInstance());
    await scheduleReminders(settings: s, personnelId: personnelId);
  }
}
