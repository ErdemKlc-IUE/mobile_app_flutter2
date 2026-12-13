import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_strings.dart';
import '../models/app_config.dart';
import '../models/overtime_poll.dart';
import 'api_errors.dart';
import 'api_service.dart';
import 'notification_service.dart';
import 'session_manager.dart';

typedef PollNotifier = Future<void> Function(
    OvertimePoll poll, String title, String body);

/// Personelin açık fazla mesai anketleri: ana ekran kartı, yeni anket
/// bildirimi ve son cevap saatine yaklaşınca hatırlatma.
///
/// Anlık bildirim yoktur; anketler uygulama açıldığında / öne geldiğinde ve
/// arka plan kontrolünde sorulur. Arka planda görülen yeni, cevaplanmamış
/// anket bir kez bildirilir; son cevap saatine [remindBefore] kala hâlâ
/// cevaplanmamışsa bir kez hatırlatılır.
class PollService {
  PollService(this._prefs, this._session, this._api,
      {this.screenAllowed, this.notifier, this.now});

  final SharedPreferences _prefs;
  final SessionManager _session;
  final ApiService _api;
  final bool Function()? screenAllowed;
  final PollNotifier? notifier;
  final DateTime Function()? now;

  static const remindBefore = Duration(hours: 1);

  /// Cevaplanabilir anketler (son cevap saati en yakın olan önce)
  final ValueNotifier<List<OvertimePoll>> open = ValueNotifier(const []);

  bool supported = true;
  Future<void>? _inFlight;

  String get _scope => '${_session.companyCode}_${_session.personnelId}';
  String get _kSeen => 'poll_seen_$_scope';
  String get _kReminded => 'poll_reminded_$_scope';

  DateTime _now() => (now ?? DateTime.now)();

  bool get _enabled =>
      _session.isLoggedIn &&
      !_session.isPatron &&
      (screenAllowed?.call() ?? true);

  Set<int> _ids(String key) => {
        for (final s in _prefs.getStringList(key) ?? const <String>[])
          if (int.tryParse(s) != null) int.parse(s)
      };

  /// Yalnız hâlâ açık olan anketlerin kimlikleri saklanır (liste büyümesin)
  Future<void> _save(String key, Set<int> ids, Set<int> openIds) => _prefs
      .setStringList(key, [for (final i in ids.intersection(openIds)) '$i']);

  /// Açık anketleri okur. [notify] true ise (arka plan kontrolü) yeni ve
  /// hatırlatma zamanı gelmiş anketler için bildirim gösterir.
  Future<List<OvertimePoll>?> sync({bool notify = false}) async {
    if (!_enabled) {
      open.value = const [];
      return null;
    }
    while (_inFlight != null) {
      await _inFlight;
    }
    List<OvertimePoll>? result;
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

  Future<List<OvertimePoll>?> _sync(bool notify) async {
    final List<OvertimePoll> list;
    try {
      list = await _api.getMyPolls();
      supported = true;
    } catch (e) {
      if (isFeatureMissing(e)) {
        supported = false;
        open.value = const [];
      }
      return null;
    }
    final t = _now();
    final active = list.where((p) => p.isOpenAt(t)).toList()
      ..sort((a, b) => (a.deadlineAt ?? t).compareTo(b.deadlineAt ?? t));
    open.value = active;

    final openIds = {for (final p in active) p.id};
    final seen = _ids(_kSeen);
    final reminded = _ids(_kReminded);
    for (final p in active) {
      final isNew = !seen.contains(p.id);
      final due = !p.isAnswered &&
          p.deadlineAt != null &&
          p.deadlineAt!.difference(t) <= remindBefore;
      if (notify && !p.isAnswered) {
        if (isNew) {
          await _show(p, AppStrings.pollNotifTitle, describe(p));
          // Yeni anket zaten son saatindeyse ayrıca hatırlatma gönderilmez
          if (due) reminded.add(p.id);
        } else if (due && !reminded.contains(p.id)) {
          await _show(
              p,
              AppStrings.pollReminderTitle,
              AppStrings.pollReminderBody(
                  p.title, DateFormat('HH:mm').format(p.deadlineAt!)));
          reminded.add(p.id);
        }
      }
      seen.add(p.id);
    }
    await _save(_kSeen, seen, openIds);
    await _save(_kReminded, reminded, openIds);
    return active;
  }

  Future<void> _show(OvertimePoll p, String title, String body) => (notifier ??
          (OvertimePoll p, String t, String b) =>
              NotificationService.showPoll(pollId: p.id, title: t, body: b))(
      p, title, body);

  /// Bildirim metni: "Başlık · 14.12.2026 18:00–21:00"
  static String describe(OvertimePoll p) => [
        p.title,
        [
          if (p.date != null) DateFormat('dd.MM.yyyy').format(p.date!),
          if (p.timeRange.isNotEmpty) p.timeRange,
        ].join(' '),
      ].where((s) => s.trim().isNotEmpty).join(' · ');

  /// Cevabı sunucuya gönderir ve açık anket listesini günceller.
  /// Hata olursa fırlatır (çağıran gösterir).
  Future<void> answer(OvertimePoll poll, String answer,
      {String note = ''}) async {
    await _api.answerPoll(poll.id, answer, note: note);
    final at = _now();
    open.value = [
      for (final p in open.value)
        p.id == poll.id ? p.answered(answer, note.trim(), at) : p
    ];
  }

  /// Açık anketler içinde [id]; listede yoksa sunucudan yeniden okunur.
  Future<OvertimePoll?> find(int id) async {
    OvertimePoll? pick() {
      for (final p in open.value) {
        if (p.id == id) return p;
      }
      return null;
    }

    return pick() ?? (await sync() == null ? null : pick());
  }

  void reset() => open.value = const [];

  static bool allowedBy(AppConfig config) =>
      config.isScreenAllowed(ScreenKey.overtimePolls);
}
