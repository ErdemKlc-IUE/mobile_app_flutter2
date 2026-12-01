import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// GET yanıtlarının cihazdaki kopyası. Bağlantı yokken son veriyi göstermek için.
/// Dosyalar uygulamanın özel klasöründe tutulur ve oturum kapanınca silinir.
class ApiCache {
  /// Bağlantı yokken önbellekten veri gösterildiyse o verinin zamanı; aksi halde null
  static final ValueNotifier<DateTime?> offlineDataTime = ValueNotifier(null);

  static Directory? _dir;

  static Future<Directory?> _folder() async {
    if (_dir != null) return _dir;
    try {
      final base = await getApplicationSupportDirectory();
      final d = Directory('${base.path}/api_cache');
      if (!await d.exists()) await d.create(recursive: true);
      _dir = d;
    } catch (_) {
      _dir = null;
    }
    return _dir;
  }

  static String _name(String key) => sha1.convert(utf8.encode(key)).toString();

  static Future<void> put(String key, Object? data) async {
    final d = await _folder();
    if (d == null) return;
    try {
      await File('${d.path}/${_name(key)}.json').writeAsString(jsonEncode({
        't': DateTime.now().millisecondsSinceEpoch,
        'd': data,
      }));
    } catch (_) {}
  }

  /// (veri, kaydedilme zamanı) ya da null
  static Future<(Object?, DateTime)?> get(String key) async {
    final d = await _folder();
    if (d == null) return null;
    try {
      final f = File('${d.path}/${_name(key)}.json');
      if (!await f.exists()) return null;
      final j = jsonDecode(await f.readAsString()) as Map;
      return (j['d'], DateTime.fromMillisecondsSinceEpoch(j['t'] as int));
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    offlineDataTime.value = null;
    final d = await _folder();
    if (d == null) return;
    try {
      await d.delete(recursive: true);
    } catch (_) {}
    _dir = null;
  }
}
