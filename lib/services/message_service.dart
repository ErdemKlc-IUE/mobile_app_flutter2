import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_strings.dart';
import '../models/app_config.dart';
import '../models/mobile_message.dart';
import 'api_errors.dart';
import 'api_service.dart';
import 'notification_service.dart';
import 'session_manager.dart';

/// Personelin yönetici mesajları: yeni mesaj kontrolü, okunmamış sayısı,
/// okundu bildirimi (çevrimdışıysa kuyruğa alınır).
///
/// Anlık bildirim (FCM) kullanılmaz. Yeni mesajlar uygulama açıldığında /
/// öne geldiğinde ve arka plan kontrolünde (Android'de yaklaşık 15 dakikada
/// bir) sunucudan sorulur; arka planda bulunan yeni mesaj için yerel bildirim
/// gösterilir. Aynı mesaj iki kez bildirilmez (son görülen kimlik saklanır).
class MessageService {
  MessageService(this._prefs, this._session, this._api,
      {this.screenAllowed, this.notifier});

  final SharedPreferences _prefs;
  final SessionManager _session;
  final ApiService _api;

  /// "messages" ekran yetkisi açık mı (null: açık say)
  final bool Function()? screenAllowed;

  /// Yeni mesaj bildirimi (testte değiştirilebilir)
  final Future<void> Function(String title, String body)? notifier;

  /// Okunmamış mesaj sayısı (son 50 mesaj içinde)
  final ValueNotifier<int> unread = ValueNotifier(0);

  /// Okunmamış en yeni "önemli" mesaj; ana ekranda kart olarak gösterilir
  final ValueNotifier<PersonnelMessage?> importantUnread = ValueNotifier(null);

  /// Sunucuda mesaj özelliği var mı (404 ise false)
  bool supported = true;

  Future<void>? _inFlight;

  String get _scope => '${_session.companyCode}_${_session.personnelId}';
  String get _kLastId => 'msg_last_id_$_scope';
  String get _kQueue => 'msg_read_queue_$_scope';

  bool get _enabled =>
      _session.isLoggedIn &&
      !_session.isPatron &&
      (screenAllowed?.call() ?? true);

  int? get lastSeenId => _prefs.getInt(_kLastId);

  List<int> get _queue => [
        for (final s in _prefs.getStringList(_kQueue) ?? const <String>[])
          if (int.tryParse(s) != null) int.parse(s)
      ];

  Future<void> _setQueue(Iterable<int> ids) => ids.isEmpty
      ? _prefs.remove(_kQueue)
      : _prefs.setStringList(_kQueue, [for (final i in ids.toSet()) '$i']);

  /// Sunucudaki son mesajları okur. [notify] true ise (arka plan kontrolü)
  /// daha önce görülmemiş mesajlar için bildirim gösterir. İlk çalışmada
  /// eski mesajlar bildirim üretmez. Dönen liste: yeniden eskiye son mesajlar;
  /// kontrol yapılamadıysa null.
  Future<List<PersonnelMessage>?> sync({bool notify = false}) async {
    if (!_enabled) {
      unread.value = 0;
      importantUnread.value = null;
      return null;
    }
    // Aynı anda iki kontrol aynı mesajı iki kez bildirmesin
    while (_inFlight != null) {
      await _inFlight;
    }
    List<PersonnelMessage>? result;
    final run = () async {
      result = await _sync(notify);
    }();
    _inFlight = run;
    try {
      await run;
    } finally {
      _inFlight = null;
    }
    return result;
  }

  Future<List<PersonnelMessage>?> _sync(bool notify) async {
    await flushReadQueue();
    final List<PersonnelMessage> latest;
    try {
      latest = await _api.getMessages();
      supported = true;
    } catch (e) {
      if (isFeatureMissing(e)) {
        supported = false;
        unread.value = 0;
        importantUnread.value = null;
      }
      return null;
    }
    final queued = _queue.toSet();
    final now = DateTime.now();
    final list = [
      for (final m in latest) queued.contains(m.id) ? m.asRead(now) : m
    ];
    apply(list);

    final last = lastSeenId;
    final maxId = list.fold<int>(last ?? 0, (a, m) => m.id > a ? m.id : a);
    if (last != null && notify) {
      final fresh = list.where((m) => m.id > last && !m.isRead).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      await _notify(fresh);
    }
    if (last == null || maxId > last) await _prefs.setInt(_kLastId, maxId);
    return list;
  }

  Future<void> _notify(List<PersonnelMessage> fresh) async {
    if (fresh.isEmpty) return;
    final show = notifier ??
        (String t, String b) =>
            NotificationService.showMessage(title: t, body: b);
    // Çok sayıda mesaj birikmişse tek özet bildirimi
    if (fresh.length > 3) {
      await show(
          AppStrings.msgNotifTitle, AppStrings.msgNotifMany(fresh.length));
      return;
    }
    for (final m in fresh) {
      await show(
          m.isHigh
              ? AppStrings.msgNotifTitleImportant
              : AppStrings.msgNotifTitle,
          m.title);
    }
  }

  /// Okunmamış sayısını ve önemli mesaj kartını [list]'e göre günceller.
  void apply(List<PersonnelMessage> list) {
    unread.value = list.where((m) => !m.isRead).length;
    PersonnelMessage? important;
    for (final m in list) {
      if (m.isHigh && !m.isRead && (important == null || m.id > important.id)) {
        important = m;
      }
    }
    importantUnread.value = important;
  }

  /// Mesajı okundu işaretler. Sunucuya ulaşılamazsa kuyruğa alınır ve bir
  /// sonraki kontrolde yeniden denenir.
  Future<void> markRead(PersonnelMessage m) async {
    if (m.isRead) return;
    if (unread.value > 0) unread.value = unread.value - 1;
    if (importantUnread.value?.id == m.id) importantUnread.value = null;
    try {
      await _api.markMessageRead(m.id);
    } catch (e) {
      // 404: mesaj silinmiş ya da süresi dolmuş; yeniden denemenin anlamı yok
      if (apiStatusCode(e) == 404) return;
      await _setQueue([..._queue, m.id]);
    }
  }

  Future<void> flushReadQueue() async {
    final ids = _queue;
    if (ids.isEmpty) return;
    final left = <int>[];
    for (final id in ids) {
      try {
        await _api.markMessageRead(id);
      } catch (e) {
        final code = apiStatusCode(e);
        if (code == 404 || code == 403) continue;
        left.add(id);
      }
    }
    await _setQueue(left);
  }

  /// Oturum kapanınca: sayaçlar sıfırlanır. Son görülen kimlik saklanır ki
  /// yeniden girişte eski mesajlar yeniymiş gibi bildirilmesin.
  void reset() {
    unread.value = 0;
    importantUnread.value = null;
  }

  @visibleForTesting
  String debugState() => jsonEncode({'last': lastSeenId, 'queue': _queue});

  static bool allowedBy(AppConfig config) =>
      config.isScreenAllowed(ScreenKey.messages);
}
