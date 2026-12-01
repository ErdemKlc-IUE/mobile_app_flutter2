import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class NotificationEntry {
  final DateTime time;
  final String title;
  final String body;
  final String? payload;
  final bool read;

  NotificationEntry(
      {required this.time,
      required this.title,
      required this.body,
      this.payload,
      this.read = false});

  Map<String, dynamic> toJson() => {
        't': time.millisecondsSinceEpoch,
        'ti': title,
        'b': body,
        'p': payload,
        'r': read,
      };

  factory NotificationEntry.fromJson(Map<String, dynamic> j) =>
      NotificationEntry(
        time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int? ?? 0),
        title: j['ti'] as String? ?? '',
        body: j['b'] as String? ?? '',
        payload: j['p'] as String?,
        read: j['r'] as bool? ?? false,
      );

  NotificationEntry asRead() => NotificationEntry(
      time: time, title: title, body: body, payload: payload, read: true);
}

/// Gösterilen bildirimlerin yerel geçmişi (en fazla [maxEntries] kayıt).
/// Arka plan görevi ve uygulama farklı isolate'lerde yazdığı için her okumadan
/// önce SharedPreferences yeniden yüklenir.
class NotificationHistory {
  static const _key = 'notif_history';
  static const maxEntries = 50;

  static Future<List<NotificationEntry>> all() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final l = jsonDecode(raw) as List;
      return l
          .whereType<Map>()
          .map((e) => NotificationEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(List<NotificationEntry> l) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(l.take(maxEntries).map((e) => e.toJson()).toList()));
  }

  static Future<void> add(NotificationEntry e) async {
    final l = await all();
    l.insert(0, e);
    await _save(l);
  }

  static Future<int> unreadCount() async =>
      (await all()).where((e) => !e.read).length;

  static Future<void> markAllRead() async {
    final l = await all();
    await _save(l.map((e) => e.asRead()).toList());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
