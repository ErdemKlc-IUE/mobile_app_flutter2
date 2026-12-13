import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../services/background_service.dart';
import '../services/device_capabilities.dart';
import '../widgets/common_widgets.dart';

/// "Cihaz uyumluluğu" — destek için cihazın durumunu tek ekranda gösterir:
/// Google Play Hizmetleri, kurulum kaynağı, sürüm, son arka plan kontrolü.
class DiagnosticsScreen extends StatefulWidget {
  /// Test için sabit cihaz bilgisi
  final DeviceCapabilities? capabilities;
  const DiagnosticsScreen({super.key, this.capabilities});

  /// Paylaşılacak düz metin: her satır "ad: değer"
  static String report(List<(String, String)> rows) =>
      ['OnlinePDKS', for (final r in rows) '${r.$1}: ${r.$2}'].join('\n');

  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  DateTime? _lastRun;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = appSettings.prefs;
    // Arka plan görevi ayrı bir izolede yazar
    await prefs.reload();
    if (mounted) setState(() => _lastRun = BackgroundService.lastRun(prefs));
  }

  String _installer(InstallSource s) => switch (s) {
        InstallSource.play => AppStrings.diagInstallerPlay,
        InstallSource.appGallery => AppStrings.diagInstallerGallery,
        InstallSource.appStore => AppStrings.diagInstallerStore,
        InstallSource.manual => AppStrings.diagInstallerManual,
      };

  @override
  Widget build(BuildContext context) {
    final d = widget.capabilities ?? DeviceCapabilities.current;
    final device =
        [d.manufacturer, d.model].where((e) => e.trim().isNotEmpty).join(' ');
    final rows = <(String, String)>[
      if (d.gms != null)
        (
          AppStrings.diagGms,
          d.gms! ? AppStrings.diagGmsYes : AppStrings.diagGmsNo
        ),
      (AppStrings.diagInstaller, _installer(d.installer)),
      (AppStrings.diagDevice, device.isEmpty ? AppStrings.diagUnknown : device),
      (
        AppStrings.diagOs,
        d.osVersion.isEmpty ? AppStrings.diagUnknown : d.osVersion
      ),
      (
        AppStrings.diagAppVersion,
        appBuild > 0 ? '$appVersion ($appBuild)' : appVersion
      ),
      (
        AppStrings.diagServerConfig,
        appConfig.value.fromServer
            ? AppStrings.diagServerConfigYes
            : AppStrings.diagServerConfigNo
      ),
      (
        AppStrings.diagLastBackground,
        _lastRun == null
            ? AppStrings.diagNever
            : DateFormat('dd.MM.yyyy HH:mm').format(_lastRun!)
      ),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleDiagnostics, actions: [
        IconButton(
          icon: const Icon(Icons.ios_share),
          tooltip: AppStrings.diagShare,
          // Yalnız ekrandaki satırlar paylaşılır; kişisel veri içermez
          onPressed: () => SharePlus.instance.share(ShareParams(
              text: DiagnosticsScreen.report(rows),
              subject: AppStrings.titleDiagnostics)),
        ),
      ]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.spacingMd),
          children: [
            Container(
              decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
              child: Column(children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: AppColors.divider),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.spacingMd,
                        vertical: AppDimens.spacingSm + 2),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Text(rows[i].$1,
                                style: TextStyle(
                                    fontSize: AppDimens.textBody,
                                    color: AppColors.textSecondary)),
                          ),
                          const SizedBox(width: AppDimens.spacingSm),
                          Expanded(
                            flex: 6,
                            child: Text(rows[i].$2,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                    fontSize: AppDimens.textBody,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary)),
                          ),
                        ]),
                  ),
                ],
              ]),
            ),
            if (d.gms == false) ...[
              const SizedBox(height: AppDimens.spacingMd),
              Container(
                padding: const EdgeInsets.all(AppDimens.spacingMd),
                decoration: BoxDecoration(
                    color: AppColors.statusBg(AppColors.statusInfo),
                    borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
                child: Text(AppStrings.diagGmsNoNote,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        height: 1.4,
                        color: AppColors.textPrimary)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
