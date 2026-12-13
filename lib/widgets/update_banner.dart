import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/app_config.dart';
import '../services/update_service.dart';

/// Sunucu daha yeni bir sürüm bildirdiğinde ana ekranda görünen kart.
/// Kapatılabilir (aynı sürüm için 24 saat gizlenir); hiçbir ekranı engellemez.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key});

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  bool _busy = false;

  Future<void> _update(UpdateNotice notice) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await UpdateService.startUpdate(context, notice);
    if (!ok) {
      messenger
          .showSnackBar(SnackBar(content: Text(AppStrings.updateOpenFailed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _dismiss(UpdateNotice notice) async {
    await UpdateService.dismiss(notice, appSettings.prefs);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppConfig>(
      valueListenable: appConfig.current,
      builder: (context, config, _) {
        final notice = config.update;
        if (!UpdateService.shouldShowNow(notice, appBuild, appSettings.prefs)) {
          return const SizedBox.shrink();
        }
        final canUpdate = UpdateService.canUpdate(notice!);
        return Container(
          margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
          padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd,
              AppDimens.spacingSm, AppDimens.spacingXs, AppDimens.spacingSm),
          decoration: BoxDecoration(
            color: AppColors.statusBg(AppColors.statusInfo),
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            border:
                Border.all(color: AppColors.statusInfo.withValues(alpha: 0.4)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.system_update,
                  color: AppColors.statusInfo, size: 24),
            ),
            const SizedBox(width: AppDimens.spacingSm),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.updateAvailableTitle,
                        style: TextStyle(
                            fontSize: AppDimens.textBody,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(notice.message ?? AppStrings.updateAvailableBody,
                        style: TextStyle(
                            fontSize: AppDimens.textCaption,
                            color: AppColors.textSecondary)),
                    if (canUpdate)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                          onPressed: _busy ? null : () => _update(notice),
                          child: Text(AppStrings.updateNow),
                        ),
                      ),
                  ]),
            ),
            IconButton(
              tooltip: AppStrings.btnClose,
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close, size: 20, color: AppColors.textSecondary),
              onPressed: () => _dismiss(notice),
            ),
          ]),
        );
      },
    );
  }
}
