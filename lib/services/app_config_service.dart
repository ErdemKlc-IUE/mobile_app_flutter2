import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_config.dart';
import 'api_errors.dart';
import 'api_service.dart';
import 'session_manager.dart';

/// Sunucudaki uygulama ayarlarını (ekran yetkileri, dışa aktarma izinleri,
/// tekrar koruması süreleri, güncelleme bilgisi) tutar.
///
/// - Açılışta önbellekteki son ayar yüklenir, sonra sunucudan yenilenir.
/// - Sunucuya ulaşılamazsa son bilinen ayar geçerli kalır.
/// - Uç nokta bu firma için yoksa (404) yerleşik varsayılanlara dönülür;
///   yeni özellikler gizlenir, uygulama eski davranışıyla çalışır.
class AppConfigService {
  AppConfigService(this._prefs, this._session, this._api,
      {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final SharedPreferences _prefs;
  final SessionManager _session;
  final ApiService _api;
  final DateTime Function() _now;

  /// İki otomatik yenileme arasındaki en kısa süre
  static const minInterval = Duration(minutes: 5);

  final ValueNotifier<AppConfig> current = ValueNotifier(AppConfig.defaults);

  AppConfig get value => current.value;

  DateTime? _lastFetch;
  Future<void>? _inFlight;

  /// Son yüklenen/yazılan önbellek anahtarı (çıkıştan sonra silebilmek için)
  String? _activeKey;

  String get _key => 'app_config_${_session.companyCode}_'
      '${_session.isPatron ? 'patron' : 'personel'}_${_session.personnelId}';

  /// Önbellekteki son ayarı yükler (oturum yoksa varsayılan).
  void loadCached() {
    _lastFetch = null;
    if (!_session.isLoggedIn) {
      current.value = AppConfig.defaults;
      return;
    }
    _activeKey = _key;
    final raw = _prefs.getString(_key);
    if (raw == null) {
      current.value = AppConfig.defaults;
      return;
    }
    try {
      current.value =
          AppConfig.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      current.value = AppConfig.defaults;
    }
  }

  /// Sunucudan yeniler. [force] değilse [minInterval] içinde tekrar istemez.
  Future<void> refresh({bool force = false}) {
    if (!_session.isLoggedIn) return Future.value();
    final last = _lastFetch;
    if (!force && last != null && _now().difference(last) < minInterval) {
      return Future.value();
    }
    return _inFlight ??= _fetch().whenComplete(() => _inFlight = null);
  }

  Future<void> _fetch() async {
    final key = _key;
    _activeKey = key;
    try {
      final config = await _api.getAppConfig();
      _lastFetch = _now();
      current.value = config;
      await _prefs.setString(key, jsonEncode(config.toJson()));
    } catch (e) {
      if (isFeatureMissing(e)) {
        _lastFetch = _now();
        current.value = AppConfig.defaults;
        await _prefs.remove(key);
      }
      // Diğer hatalarda (bağlantı, sunucu) son bilinen ayar geçerli kalır.
    }
  }

  /// Çıkışta: önbelleği siler, varsayılana döner.
  Future<void> clear() async {
    final key = _activeKey;
    if (key != null) await _prefs.remove(key);
    _activeKey = null;
    _lastFetch = null;
    current.value = AppConfig.defaults;
  }
}
