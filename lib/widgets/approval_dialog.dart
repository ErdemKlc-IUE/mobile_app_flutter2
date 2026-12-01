import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';

/// Onay/ret diyaloğu, isteğe bağlı not alanıyla.
/// İptal edilirse null, onaylanırsa girilen not (boş olabilir) döner.
Future<String?> showApprovalDialog(BuildContext context,
    {required bool approve, required bool isAdvance}) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(approve
          ? AppStrings.confirmApproveTitle
          : AppStrings.confirmRejectTitle),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(approve
            ? (isAdvance
                ? AppStrings.confirmApproveAdvance
                : AppStrings.confirmApproveLeave)
            : (isAdvance
                ? AppStrings.confirmRejectAdvance
                : AppStrings.confirmRejectLeave)),
        const SizedBox(height: AppDimens.spacingMd),
        TextField(
          controller: ctrl,
          maxLines: 3,
          maxLength: 250,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: approve
                ? AppStrings.approvalNoteHint
                : AppStrings.rejectNoteHint,
          ),
        ),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(AppStrings.btnCancel)),
        FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor:
                    approve ? AppColors.statusSuccess : AppColors.statusDanger),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child:
                Text(approve ? AppStrings.btnApprove : AppStrings.btnReject)),
      ],
    ),
  );
}
