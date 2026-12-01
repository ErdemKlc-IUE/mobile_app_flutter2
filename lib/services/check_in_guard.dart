import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Giriş-çıkış öncesi mükerrer kayıt kontrolünün sonucu
enum GuardDecision {
  /// İşleme devam edilebilir
  allow,

  /// Son başarılı kayıttan sonra kesin bekleme süresi dolmadı
  blocked,

  /// Aynı QR kısa süre önce başarıyla okutuldu
  duplicateQr,

  /// Kayıt yakın zamanda yapıldı; kullanıcıdan onay alınmalı
  confirm,
}

class GuardCheck {
  final GuardDecision decision;

  /// [GuardDecision.blocked] / [GuardDecision.duplicateQr] için kalan süre
  final Duration remaining;
  final DateTime? lastAt;
  final String? lastAction;

  /// true: önceki deneme zaman aşımına uğradı, sunucuya ulaşıp ulaşmadığı bilinmiyor
  final bool ambiguous;

  const GuardCheck(this.decision,
      {this.remaining = Duration.zero,
      this.lastAt,
      this.lastAction,
      this.ambiguous = false});
}

/// Kazara art arda okutmaları ve çift dokunmaları engelleyen istemci tarafı koruma.
///
/// Sunucu tarafında tekrar kontrolü olmadığı için yalnızca kaza sonucu oluşan
/// mükerrer kayıtlara karşıdır; cihaz saatini değiştirmek veya uygulama verisini
/// silmek bu korumayı aşar.
class CheckInGuard {
  static const _kLastAt = 'guard_last_at';
  static const _kLastAction = 'guard_last_action';
  static const _kLastQr = 'guard_last_qr';
  static const _kLastQrAt = 'guard_last_qr_at';
  static const _kAmbiguousAt = 'guard_ambiguous_at';

  final SharedPreferences _prefs;
  final DateTime Function() _now;

  CheckInGuard(this._prefs, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  String _k(String base, int personnelId) => '${base}_$personnelId';

  static String hashQr(String qr) =>
      sha256.convert(utf8.encode(qr)).toString().substring(0, 32);

  DateTime? lastSuccessAt(int personnelId) {
    final ms = _prefs.getInt(_k(_kLastAt, personnelId));
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// 'in' / 'out' / null
  String? lastAction(int personnelId) =>
      _prefs.getString(_k(_kLastAction, personnelId));

  GuardCheck check(int personnelId, {String? qr}) {
    final now = _now();
    final lastAt = lastSuccessAt(personnelId);
    final action = lastAction(personnelId);

    // Sonucu belirsiz kalmış (zaman aşımı) bir deneme varsa önce onu sor
    final ambMs = _prefs.getInt(_k(_kAmbiguousAt, personnelId));
    if (ambMs != null) {
      final ambAt = DateTime.fromMillisecondsSinceEpoch(ambMs);
      final ambElapsed = now.difference(ambAt);
      if (!ambElapsed.isNegative &&
          ambElapsed < CheckInGuardConfig.confirmWindow &&
          (lastAt == null || ambAt.isAfter(lastAt))) {
        return GuardCheck(GuardDecision.confirm,
            lastAt: ambAt, lastAction: null, ambiguous: true);
      }
    }

    if (lastAt == null) return const GuardCheck(GuardDecision.allow);

    final elapsed = now.difference(lastAt);
    // Cihaz saati geri alındıysa (negatif fark) korumayı uygulama
    if (elapsed.isNegative) return const GuardCheck(GuardDecision.allow);

    if (elapsed < CheckInGuardConfig.hardCooldown) {
      return GuardCheck(GuardDecision.blocked,
          remaining: CheckInGuardConfig.hardCooldown - elapsed,
          lastAt: lastAt,
          lastAction: action);
    }

    if (qr != null) {
      final lastQr = _prefs.getString(_k(_kLastQr, personnelId));
      final lastQrMs = _prefs.getInt(_k(_kLastQrAt, personnelId));
      if (lastQr != null && lastQrMs != null && lastQr == hashQr(qr)) {
        final qrElapsed =
            now.difference(DateTime.fromMillisecondsSinceEpoch(lastQrMs));
        if (!qrElapsed.isNegative &&
            qrElapsed < CheckInGuardConfig.sameQrWindow) {
          return GuardCheck(GuardDecision.duplicateQr,
              remaining: CheckInGuardConfig.sameQrWindow - qrElapsed,
              lastAt: lastAt,
              lastAction: action);
        }
      }
    }

    if (elapsed < CheckInGuardConfig.confirmWindow) {
      return GuardCheck(GuardDecision.confirm,
          lastAt: lastAt, lastAction: action);
    }
    return GuardCheck(GuardDecision.allow, lastAt: lastAt, lastAction: action);
  }

  Future<void> recordSuccess(int personnelId,
      {String? action, DateTime? at, String? qr}) async {
    final when = at ?? _now();
    await _prefs.setInt(_k(_kLastAt, personnelId), when.millisecondsSinceEpoch);
    if (action != null) {
      await _prefs.setString(_k(_kLastAction, personnelId), action);
    } else {
      await _prefs.remove(_k(_kLastAction, personnelId));
    }
    await _prefs.remove(_k(_kAmbiguousAt, personnelId));
    if (qr != null) {
      await _prefs.setString(_k(_kLastQr, personnelId), hashQr(qr));
      await _prefs.setInt(
          _k(_kLastQrAt, personnelId), _now().millisecondsSinceEpoch);
    }
  }

  /// İstek gönderildi ama yanıt alınamadı (zaman aşımı / bağlantı koptu)
  Future<void> recordAmbiguous(int personnelId) => _prefs.setInt(
      _k(_kAmbiguousAt, personnelId), _now().millisecondsSinceEpoch);

  Future<void> clear(int personnelId) async {
    for (final b in [
      _kLastAt,
      _kLastAction,
      _kLastQr,
      _kLastQrAt,
      _kAmbiguousAt
    ]) {
      await _prefs.remove(_k(b, personnelId));
    }
  }
}
