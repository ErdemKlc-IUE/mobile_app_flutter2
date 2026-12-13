import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/check_in_out_response.dart';
import '../screens/personel/attendance_report_screen.dart';
import '../utils/date_utils.dart';
import '../widgets/checkin_result_dialog.dart';
import 'api_errors.dart';
import 'check_in_guard.dart';

enum CheckInOutcome { success, failed, cancelled, blocked }

/// İsteği gönderen işlev. [confirmedLastAt] doluysa isteğe eklenmelidir.
typedef CheckInSender = Future<CheckInOutResponse> Function(
    String deviceId, String? confirmedLastAt);

/// Yanıt alınamadığında kaydın sunucuya ulaşıp ulaşmadığının kontrol sonucu
class VerifyResult {
  final bool? recorded; // null: kontrol edilemedi
  final String? direction;
  final String? time;
  const VerifyResult(this.recorded, {this.direction, this.time});
}

/// QR ve konum ekranlarının ortak giriş-çıkış akışı:
/// mükerrer kontrolü → istek → sonuç pop-up'ı → belirsiz sonuçta doğrulama.
class CheckInFlow {
  static Future<CheckInOutcome> run(
    BuildContext context, {
    required CheckInSender send,
    String? qr,
  }) async {
    final pid = sessionManager.personnelId;
    var userConfirmed = false;

    // ── 1. Mükerrer kayıt ön kontrolü (istek göndermeden) ──
    final g = checkInGuard.check(pid, qr: qr);
    switch (g.decision) {
      case GuardDecision.blocked:
        await showCheckinInfoDialog(context,
            title: AppStrings.checkinWaitTitle,
            message: AppStrings.checkinWaitMessage(
                PdksDate.hm(g.lastAt!), g.remaining.inSeconds + 1));
        return CheckInOutcome.blocked;
      case GuardDecision.duplicateQr:
        await showCheckinInfoDialog(context,
            title: AppStrings.checkinDuplicateQrTitle,
            message: AppStrings.checkinDuplicateQrMessage(
                PdksDate.hm(g.lastAt!), g.remaining.inSeconds + 1),
            icon: Icons.qr_code_2);
        return CheckInOutcome.blocked;
      case GuardDecision.confirm:
        if (!context.mounted) return CheckInOutcome.cancelled;
        final ok = await showCheckinConfirmDialog(context,
            title: AppStrings.checkinConfirmTitle,
            message: g.ambiguous
                ? AppStrings.checkinConfirmAmbiguous(PdksDate.hm(g.lastAt!))
                : AppStrings.checkinConfirmRecent(
                    PdksDate.hm(g.lastAt!), g.lastAction));
        if (!ok) return CheckInOutcome.cancelled;
        userConfirmed = true;
      case GuardDecision.allow:
        break;
    }
    if (!context.mounted) return CheckInOutcome.cancelled;
    return _submit(context, send: send, qr: qr, userConfirmed: userConfirmed);
  }

  /// İsteği gönderir ve sonucu gösterir. [confirmedLastAt]: sunucunun onay
  /// istediği son kayıt zamanı (kullanıcı onayladıktan sonra aynen gönderilir).
  static Future<CheckInOutcome> _submit(
    BuildContext context, {
    required CheckInSender send,
    String? qr,
    required bool userConfirmed,
    String? confirmedLastAt,
    int attempt = 0,
  }) async {
    final pid = sessionManager.personnelId;
    final startedAt = DateTime.now();
    CheckInOutResponse resp;
    try {
      final devId = await sessionManager.getDeviceId();
      resp = await send(devId, confirmedLastAt);
    } catch (e) {
      if (!context.mounted) return CheckInOutcome.failed;
      if (apiErrorCode(e) == ApiErrorCode.duplicateCheckin) {
        return _handleDuplicate(context, e,
            send: send, qr: qr, userConfirmed: userConfirmed, attempt: attempt);
      }
      if (isScreenDisabled(e)) {
        await showCheckinInfoDialog(context,
            title: AppStrings.screenDisabledTitle,
            message: AppStrings.screenDisabledMessage,
            icon: Icons.block);
        return CheckInOutcome.blocked;
      }
      return _handleError(context, e, startedAt, send: send, qr: qr);
    }

    if (!context.mounted) return CheckInOutcome.failed;

    // ── Sonuç ──
    if (resp.success) {
      await checkInGuard.recordSuccess(pid, action: resp.direction, qr: qr);
      if (!context.mounted) return CheckInOutcome.success;
      await showCheckinResultDialog(context,
          success: true,
          direction: resp.direction,
          time: resp.time,
          message: _extraMessage(resp.message),
          personName: sessionManager.personnelName);
      onCheckInSuccess?.call(resp.direction);
      return CheckInOutcome.success;
    }

    final choice = await showCheckinResultDialog(context,
        success: false,
        message: resp.message ?? AppStrings.checkinFailedGeneric);
    if (choice == CheckinDialogChoice.retry && context.mounted) {
      return run(context, send: send, qr: qr);
    }
    return CheckInOutcome.failed;
  }

  /// Sunucu tekrar korumasına takıldı (409 DUPLICATE_CHECKIN).
  /// - requires_confirmation: false → bekleme süresi dolmadı.
  /// - requires_confirmation: true → kullanıcı onaylarsa `last_at` değeri
  ///   `confirmed_last_at` olarak geri gönderilir.
  static Future<CheckInOutcome> _handleDuplicate(
    BuildContext context,
    Object e, {
    required CheckInSender send,
    String? qr,
    required bool userConfirmed,
    required int attempt,
  }) async {
    final pid = sessionManager.personnelId;
    final body = apiErrorBody(e) ?? const {};
    final lastRaw = body['last_at']?.toString();
    final lastAt =
        lastRaw == null ? null : DateTime.tryParse(lastRaw)?.toLocal();
    final retryRaw = body['retry_after_sec'];
    final retry = retryRaw is num
        ? retryRaw.toInt()
        : int.tryParse(retryRaw?.toString() ?? '') ?? 0;
    final needsConfirm = body['requires_confirmation'] == true;
    if (lastAt != null) await checkInGuard.noteServerLast(pid, lastAt);
    if (!context.mounted) return CheckInOutcome.blocked;

    if (!needsConfirm) {
      await showCheckinInfoDialog(context,
          title: AppStrings.checkinWaitTitle,
          message: lastAt != null && retry > 0
              ? AppStrings.checkinWaitMessage(PdksDate.hm(lastAt), retry)
              : apiErrorMessage(e));
      return CheckInOutcome.blocked;
    }

    // Onay isteniyor ama gönderilecek değer yoksa ya da onaya rağmen yine
    // reddedildiyse döngüye girme
    if (lastRaw == null || lastAt == null || attempt >= 2) {
      await showCheckinResultDialog(context,
          success: false, message: apiErrorMessage(e));
      return CheckInOutcome.failed;
    }
    if (!userConfirmed) {
      final ok = await showCheckinConfirmDialog(context,
          title: AppStrings.checkinConfirmTitle,
          message: AppStrings.checkinConfirmRecent(
              PdksDate.hm(lastAt), checkInGuard.lastAction(pid)));
      if (!ok) return CheckInOutcome.cancelled;
      if (!context.mounted) return CheckInOutcome.cancelled;
    }
    return _submit(context,
        send: send,
        qr: qr,
        userConfirmed: true,
        confirmedLastAt: lastRaw,
        attempt: attempt + 1);
  }

  /// Başarılı kayıttan sonra (bildirim iptali vb.) çağrılır
  static void Function(String? direction)? onCheckInSuccess;

  /// Sunucu mesajı genel bir "başarılı" ifadesiyse tekrar göstermeye gerek yok
  static String? _extraMessage(String? m) {
    if (m == null) return null;
    final l = m.toLowerCase();
    if (l.contains('başarı') || l.contains('basari') || l.contains('success')) {
      return null;
    }
    return m;
  }

  static Future<CheckInOutcome> _handleError(
    BuildContext context,
    Object e,
    DateTime startedAt, {
    required CheckInSender send,
    String? qr,
  }) async {
    final pid = sessionManager.personnelId;
    final notSent = e is DioException &&
        (e.requestOptions.extra['offline'] == true ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.cancel);

    if (notSent || e is! DioException || e.response != null) {
      // İstek sunucuya hiç ulaşmadı ya da sunucu hata döndü → kayıt yok
      final choice = await showCheckinResultDialog(context,
          success: false, message: apiErrorMessage(e));
      if (choice == CheckinDialogChoice.retry && context.mounted) {
        return run(context, send: send, qr: qr);
      }
      return CheckInOutcome.failed;
    }

    // İstek gönderildi ama yanıt gelmedi → kayıt oluşmuş olabilir, doğrula
    await checkInGuard.recordAmbiguous(pid);
    if (!context.mounted) return CheckInOutcome.failed;
    final v = await _verifyWithProgress(context, startedAt);
    if (!context.mounted) return CheckInOutcome.failed;

    if (v.recorded == true) {
      await checkInGuard.recordSuccess(pid, action: v.direction, qr: qr);
      if (!context.mounted) return CheckInOutcome.success;
      await showCheckinResultDialog(context,
          success: true,
          direction: v.direction,
          time: v.time,
          personName: sessionManager.personnelName,
          verified: true);
      onCheckInSuccess?.call(v.direction);
      return CheckInOutcome.success;
    }

    final choice = await showCheckinResultDialog(context,
        success: false,
        message: v.recorded == false
            ? AppStrings.checkinNotVerified
            : AppStrings.checkinVerifyFailed,
        showReportButton: true);
    if (!context.mounted) return CheckInOutcome.failed;
    if (choice == CheckinDialogChoice.retry) {
      return run(context, send: send, qr: qr);
    }
    if (choice == CheckinDialogChoice.openReport) {
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => const AttendanceReportScreen()));
    }
    return CheckInOutcome.failed;
  }

  static Future<VerifyResult> _verifyWithProgress(
      BuildContext context, DateTime startedAt) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(children: [
            SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(color: AppColors.primary)),
            SizedBox(width: AppDimens.spacingMd),
            Expanded(child: Text(AppStrings.checkinVerifying)),
          ]),
        ),
      ),
    );
    final r = await verifyRecorded(startedAt);
    if (context.mounted) Navigator.of(context).pop();
    return r;
  }

  /// Günlük rapordan [since] sonrasında bir giriş/çıkış kaydı var mı bakar.
  static Future<VerifyResult> verifyRecorded(DateTime since) async {
    // Sunucuya işlenmesi için kısa bir süre tanı
    await Future.delayed(const Duration(seconds: 2));
    try {
      final records = await apiService
          .getDailyReport(sessionManager.personnelId, allowCache: false);
      final today = PdksDate.today();
      final rec =
          records.where((r) => PdksDate.parseDay(r.date) == today).firstOrNull;
      if (rec == null) return const VerifyResult(false);
      final sinceMin = since.hour * 60 + since.minute - 1;
      final outMin = PdksDate.parseMinutes(rec.checkOut);
      if (outMin != null && outMin >= sinceMin) {
        return VerifyResult(true, direction: 'out', time: rec.checkOut);
      }
      final inMin = PdksDate.parseMinutes(rec.checkIn);
      if (inMin != null && inMin >= sinceMin) {
        return VerifyResult(true, direction: 'in', time: rec.checkIn);
      }
      return const VerifyResult(false);
    } catch (_) {
      return const VerifyResult(null);
    }
  }
}
