import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/personnel_info.dart';
import '../models/reset_device_request.dart';

/// Personelin cihaz kaydını sıfırlama onayı ve isteği
Future<void> confirmDeviceReset(BuildContext context, PersonnelInfo p) async {
  final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
            title: const Text(AppStrings.deviceResetOption),
            content: Text(AppStrings.deviceResetMessage(p.name)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(AppStrings.btnCancel)),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(AppStrings.btnReset,
                      style: TextStyle(color: AppColors.statusDanger))),
            ],
          ));
  if (ok != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final r = await apiService.resetDevice(ResetDeviceRequest(
        personnelId: p.id, resetBy: sessionManager.personnelId));
    messenger.showSnackBar(SnackBar(
        content: Text(r.success
            ? AppStrings.deviceResetSuccess(p.name)
            : (r.message ?? AppStrings.deviceResetFailed))));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
  }
}
