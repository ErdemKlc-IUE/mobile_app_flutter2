import 'dart:io';

import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../services/device_capabilities.dart';
import '../widgets/common_widgets.dart';

/// "Bildirimler gecikiyor mu?" — arka plan kontrolünün pil yöneticisi
/// tarafından durdurulmasına karşı adım adım yardım.
class BatteryHelpScreen extends StatelessWidget {
  /// Test için: platform Android gibi davransın mı
  final bool? androidOverride;
  const BatteryHelpScreen({super.key, this.androidOverride});

  Future<void> _open(BuildContext context, Future<bool> Function() fn) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await fn()) {
      messenger.showSnackBar(
          SnackBar(content: Text(AppStrings.batterySettingsFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final android = androidOverride ?? Platform.isAndroid;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleBatteryHelp),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.spacingMd),
          children: [
            Text(AppStrings.batteryHelpIntro,
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    height: 1.4,
                    color: AppColors.textPrimary)),
            const SizedBox(height: AppDimens.spacingMd),
            if (android) ...[
              _step(1, AppStrings.batteryStep1),
              _step(2, AppStrings.batteryStep2),
              _step(3, AppStrings.batteryStep3),
              const SizedBox(height: AppDimens.spacingMd),
              ElevatedButton.icon(
                icon: const Icon(Icons.battery_saver_outlined),
                label: Text(AppStrings.batteryOpenSettings),
                onPressed: () =>
                    _open(context, DeviceCapabilities.openBatterySettings),
              ),
              const SizedBox(height: AppDimens.spacingSm),
              OutlinedButton.icon(
                icon: const Icon(Icons.settings_outlined),
                label: Text(AppStrings.batteryOpenAppSettings),
                onPressed: () =>
                    _open(context, DeviceCapabilities.openAppSettings),
              ),
            ] else
              _note(AppStrings.batteryIosNote),
          ],
        ),
      ),
    );
  }

  Widget _step(int n, String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.spacingSm),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: AppColors.primary, shape: BoxShape.circle),
            child: Text('$n',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
          ),
          const SizedBox(width: AppDimens.spacingSm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(text,
                  style: TextStyle(
                      fontSize: AppDimens.textBody,
                      height: 1.35,
                      color: AppColors.textPrimary)),
            ),
          ),
        ]),
      );

  Widget _note(String text) => Container(
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
        child: Text(text,
            style: TextStyle(
                fontSize: AppDimens.textBody,
                height: 1.4,
                color: AppColors.textPrimary)),
      );
}
