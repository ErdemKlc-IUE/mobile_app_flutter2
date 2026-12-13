import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../models/app_config.dart';
import 'api_service.dart';
import 'app_config_service.dart';
import 'app_settings.dart';
import 'message_service.dart';
import 'poll_service.dart';
import 'notification_service.dart';
import 'session_manager.dart';

const _periodicTask = 'pdks_periodic_check';

/// iOS arka plan yenileme görevinin kimliği (Info.plist ve AppDelegate'te de geçer)
const iosPeriodicTask = 'tr.com.onlinepdks.mobile.refresh';

/// WorkManager giriş noktası (ayrı isolate'te çalışır)
@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    try {
      await BackgroundService.runOnce();
    } catch (e) {
      debugPrint('Arka plan görevi hatası: $e');
    }
    return true;
  });
}

/// Yaklaşık 15 dakikada bir çalışan arka plan kontrolü (yalnızca Android):
/// - Patron: yeni bekleyen izin/avans talebi varsa bildirim
/// - Personel: talebinin durumu değiştiyse bildirim, hatırlatıcıları tazele
/// Android pil optimizasyonu çalışmayı geciktirebilir; anlık değildir.
class BackgroundService {
  static const _kSeenPending = 'bg_seen_pending_ids';
  static const _kReqStatus = 'bg_request_status';

  /// Ana ekran widget'ını güncellemek için (v1.5'te bağlanır)
  static Future<void> Function(SessionManager s, ApiService api,
      {bool attendanceAllowed})? widgetUpdater;

  /// Son başarılı arka plan turunun zamanı (tanılama ekranı için)
  static const kLastRun = 'bg_last_run_ms';

  static DateTime? lastRun(SharedPreferences prefs) {
    final ms = prefs.getInt(kLastRun);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  static Future<void> register() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await Workmanager().initialize(backgroundDispatcher);
      if (Platform.isIOS) {
        // iOS: BGAppRefreshTask. Zamanı sistem belirler; 15 dakika yalnız alt
        // sınırdır ve çalışma garanti değildir. Kimlik Info.plist'teki
        // BGTaskSchedulerPermittedIdentifiers ve AppDelegate ile aynı olmalı.
        await Workmanager().registerPeriodicTask(
          iosPeriodicTask,
          iosPeriodicTask,
          initialDelay: const Duration(minutes: 15),
          constraints: Constraints(networkType: NetworkType.connected),
        );
        return;
      }
      await Workmanager().registerPeriodicTask(
        _periodicTask,
        _periodicTask,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (e) {
      debugPrint('Arka plan görevi kaydedilemedi: $e');
    }
  }

  static Future<void> cancel() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await Workmanager()
          .cancelByUniqueName(Platform.isIOS ? iosPeriodicTask : _periodicTask);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSeenPending);
    await prefs.remove(_kReqStatus);
  }

  /// Tek kontrol turu. Uygulama içinden de çağrılabilir.
  static Future<void> runOnce() async {
    WidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('tr_TR', null);
    final session = SessionManager();
    await session.init();
    if (!session.isLoggedIn) return;
    final api = ApiService(session);
    final settings = await AppSettings.load();
    // Bildirim metinleri kullanıcının seçtiği dilde olsun
    final lang = settings.language;
    AppStrings.isEnglish = lang == 'en' ||
        (lang == 'system' &&
            WidgetsBinding.instance.platformDispatcher.locale.languageCode !=
                'tr');

    // Sunucu ayarları: kapalı ekranların verisi istenmez (403 dönerdi)
    final config = AppConfigService(settings.prefs, session, api);
    config.loadCached();
    await config.refresh(force: true);
    bool on(ScreenKey k) => config.value.isScreenAllowed(k);

    if (session.isPatron) {
      if (settings.requestNotifications) {
        await _checkPending(api, settings.prefs);
      }
    } else {
      if (settings.requestNotifications) {
        await _checkMyRequests(api, session, settings.prefs,
            leave: on(ScreenKey.leaveRequest),
            advance: on(ScreenKey.advanceRequest));
      }
      await NotificationService.scheduleReminders(
          settings: settings, personnelId: session.personnelId);
      // Yeni yönetici mesajları (yetki kapalıysa sorulmaz)
      if (on(ScreenKey.messages)) {
        await MessageService(settings.prefs, session, api)
            .sync(notify: settings.messageNotifications);
      }
      // Yeni fazla mesai anketleri ve son saat hatırlatması
      if (on(ScreenKey.overtimePolls)) {
        await PollService(settings.prefs, session, api)
            .sync(notify: settings.messageNotifications);
      }
    }
    final w = widgetUpdater;
    if (w != null) {
      try {
        await w(session, api,
            attendanceAllowed: on(ScreenKey.attendanceReport));
      } catch (_) {}
    }
    await settings.prefs
        .setInt(kLastRun, DateTime.now().millisecondsSinceEpoch);
  }

  /// Patron: daha önce görülmemiş bekleyen talepler
  static Future<void> _checkPending(
      ApiService api, SharedPreferences prefs) async {
    final ids = await pendingIds(api);
    if (ids == null) return;
    final seenRaw = prefs.getStringList(_kSeenPending);
    await prefs.setStringList(_kSeenPending, ids.toList());
    if (seenRaw == null) return; // ilk çalışma: yalnızca kaydet
    final fresh = ids.difference(seenRaw.toSet());
    if (fresh.isEmpty) return;
    await NotificationService.showRequest(
      title: AppStrings.notifNewRequestsTitle,
      body: AppStrings.notifNewRequestsBody(fresh.length, ids.length),
      payload: NotifPayload.approvals,
    );
  }

  /// Bekleyen tüm taleplerin "tür:id" kümesi; hata olursa null
  static Future<Set<String>?> pendingIds(ApiService api) async {
    try {
      final res = await Future.wait([
        for (final t in LeaveType.values)
          api
              .getPendingLeaveRequests(type: t, status: RequestStatus.pending)
              .then((l) => l.map((e) => '$t:${e.id}').toList()),
        api
            .getPendingAdvanceRequests(status: RequestStatus.pending)
            .then((l) => l.map((e) => 'avans:${e.id}').toList()),
      ]);
      return res.expand((e) => e).toSet();
    } catch (_) {
      return null;
    }
  }

  /// Uygulamada görülen bekleyen talepler için tekrar bildirim üretme
  static Future<void> markPendingSeen(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_kSeenPending)?.toSet() ?? <String>{};
    await prefs.setStringList(_kSeenPending, seen.union(ids).toList());
  }

  /// Personel: kendi izin/avans taleplerinin durum değişimi
  static Future<void> _checkMyRequests(
      ApiService api, SessionManager s, SharedPreferences prefs,
      {bool leave = true, bool advance = true}) async {
    final Map<String, String> now = {};
    final Map<String, String> labels = {};
    try {
      if (leave) {
        final leaves = await api.getLeaveHistory(s.personnelId);
        for (final l in leaves) {
          final k = 'izin:${l.id}';
          now[k] = l.status ?? '';
          labels[k] = '${l.leaveTypeDisplay} (${l.startDate ?? ''})';
        }
      }
      if (advance) {
        final advances = await api.getAdvanceHistory(s.personnelId);
        for (final a in advances) {
          final k = 'avans:${a.id}';
          now[k] = a.status;
          labels[k] =
              '${AppStrings.kindAdvance} ₺${a.amount.toStringAsFixed(0)}';
        }
      }
    } catch (_) {
      return;
    }
    if (!leave || !advance) {
      // Kapalı türün eski kayıtları korunur; açılınca yanlış bildirim olmasın
      try {
        final old = Map<String, dynamic>.from(
            jsonDecode(prefs.getString(_kReqStatus) ?? '{}') as Map);
        old.forEach((k, v) {
          final closed = k.startsWith('izin:') ? !leave : !advance;
          if (closed) now.putIfAbsent(k, () => v.toString());
        });
      } catch (_) {}
    }
    final raw = prefs.getString(_kReqStatus);
    await prefs.setString(_kReqStatus, jsonEncode(now));
    if (raw == null) return; // ilk çalışma
    Map<String, dynamic> before;
    try {
      before = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return;
    }
    for (final e in now.entries) {
      final old = before[e.key];
      if (old == null || old == e.value) continue;
      if (e.value != RequestStatus.approved &&
          e.value != RequestStatus.rejected) {
        continue;
      }
      final approved = e.value == RequestStatus.approved;
      await NotificationService.showRequest(
        title: approved
            ? AppStrings.notifRequestApproved
            : AppStrings.notifRequestRejected,
        body: labels[e.key] ?? '',
        payload: e.key.startsWith('avans')
            ? NotifPayload.advance
            : NotifPayload.leave,
      );
    }
  }
}
