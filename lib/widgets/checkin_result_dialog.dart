import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';

enum CheckinDialogChoice { ok, retry, close, openReport, proceed }

/// Giriş/çıkış sonucu pop-up'ı. Dışına dokunarak veya geri tuşuyla kapanmaz.
Future<CheckinDialogChoice> showCheckinResultDialog(
  BuildContext context, {
  required bool success,
  String? direction,
  String? time,
  String? message,
  String? personName,
  bool verified = false,
  bool canRetry = true,
  bool showReportButton = false,
}) async {
  if (success) {
    HapticFeedback.heavyImpact();
  } else {
    HapticFeedback.vibrate();
  }
  final r = await showDialog<CheckinDialogChoice>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: _CheckinResultDialog(
        success: success,
        direction: direction,
        time: time,
        message: message,
        personName: personName,
        verified: verified,
        canRetry: canRetry,
        showReportButton: showReportButton,
      ),
    ),
  );
  return r ?? CheckinDialogChoice.close;
}

/// Onay soran pop-up (mükerrer kayıt uyarısı). true: devam et
Future<bool> showCheckinConfirmDialog(BuildContext context,
    {required String title, required String message}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded,
          color: AppColors.statusWarning, size: 40),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(AppStrings.btnCancel)),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(AppStrings.checkinConfirmProceed)),
      ],
    ),
  );
  return r ?? false;
}

/// Bilgi pop-up'ı (bekleme süresi, aynı QR vb.)
Future<void> showCheckinInfoDialog(BuildContext context,
    {required String title, required String message, IconData? icon}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(icon ?? Icons.timer_outlined,
          color: AppColors.statusInfo, size: 40),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(AppStrings.btnOk)),
      ],
    ),
  );
}

class _CheckinResultDialog extends StatelessWidget {
  final bool success, verified, canRetry, showReportButton;
  final String? direction, time, message, personName;

  const _CheckinResultDialog({
    required this.success,
    required this.direction,
    required this.time,
    required this.message,
    required this.personName,
    required this.verified,
    required this.canRetry,
    required this.showReportButton,
  });

  @override
  Widget build(BuildContext context) {
    final isIn = direction == 'in';
    final isOut = direction == 'out';
    final Color color = !success
        ? AppColors.statusDanger
        : isOut
            ? AppColors.primaryDark
            : AppColors.statusSuccess;
    final IconData icon = !success
        ? Icons.error_outline
        : isOut
            ? Icons.logout
            : isIn
                ? Icons.login
                : Icons.check_circle_outline;
    final String title = !success
        ? AppStrings.checkinFailedTitle
        : isIn
            ? AppStrings.checkinInRecorded
            : isOut
                ? AppStrings.checkinOutRecorded
                : AppStrings.checkinRecorded;

    final now = DateTime.now();
    final shownTime = (time != null && time!.trim().isNotEmpty)
        ? _shortTime(time!)
        : DateFormat('HH:mm').format(now);
    final date = DateFormat('dd.MM.yyyy').format(now);

    final actions = <Widget>[];
    if (success) {
      actions.add(SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: () => Navigator.pop(context, CheckinDialogChoice.ok),
          child: const Text(AppStrings.btnOk),
        ),
      ));
    } else {
      if (showReportButton) {
        actions.add(TextButton(
            onPressed: () =>
                Navigator.pop(context, CheckinDialogChoice.openReport),
            child: const Text(AppStrings.checkinOpenReport)));
      }
      actions.add(TextButton(
          onPressed: () => Navigator.pop(context, CheckinDialogChoice.close),
          child: const Text(AppStrings.btnClose)));
      if (canRetry) {
        actions.add(FilledButton(
            onPressed: () => Navigator.pop(context, CheckinDialogChoice.retry),
            child: const Text(AppStrings.btnRetry)));
      }
    }

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 48),
        ),
        const SizedBox(height: AppDimens.spacingMd),
        Text(title,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        if (success) ...[
          const SizedBox(height: AppDimens.spacingSm),
          Text(shownTime,
              style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
          Text(date,
              style: const TextStyle(
                  fontSize: AppDimens.textBody,
                  color: AppColors.textSecondary)),
          if (personName != null && personName!.isNotEmpty) ...[
            const SizedBox(height: AppDimens.spacingXs),
            Text(personName!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ],
          if (verified)
            const Padding(
              padding: EdgeInsets.only(top: AppDimens.spacingSm),
              child: Text(AppStrings.checkinVerifiedNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      color: AppColors.textSecondary)),
            ),
        ],
        if (message != null && message!.trim().isNotEmpty) ...[
          const SizedBox(height: AppDimens.spacingSm),
          Text(message!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: AppDimens.textBody,
                  color: AppColors.textSecondary)),
        ],
      ]),
      actionsAlignment:
          success ? MainAxisAlignment.center : MainAxisAlignment.end,
      actions: actions,
    );
  }

  /// "2026-12-01 08:57:13" / "08:57:13" / "08:57" → "08:57"
  static String _shortTime(String t) {
    final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(t);
    if (m == null) return t;
    return '${m.group(1)!.padLeft(2, '0')}:${m.group(2)}';
  }
}
