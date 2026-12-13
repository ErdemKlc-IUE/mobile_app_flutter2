import 'dart:io';

import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../screens/battery_help_screen.dart';
import '../services/background_service.dart';

/// Android'de arka plan kontrolü 24 saatten uzun süredir çalışmadıysa
/// (pil yöneticisi durdurmuş olabilir) ana ekranda görünen uyarı kartı.
/// Dokununca çözüm adımları açılır.
class BackgroundHealthCard extends StatefulWidget {
  const BackgroundHealthCard({super.key});

  /// Uyarı gösterilmeli mi? [firstSeen]: bu kurulumda ilk bakış zamanı
  /// (yeni kurulumda ilk 24 saat uyarı verilmez).
  static bool isStale(
      {required bool enabled,
      required DateTime? lastRun,
      required DateTime? firstSeen,
      required DateTime now}) {
    if (!enabled) return false;
    final ref = lastRun ?? firstSeen;
    if (ref == null) return false;
    return now.difference(ref) > const Duration(hours: 24);
  }

  @override
  State<BackgroundHealthCard> createState() => _BackgroundHealthCardState();
}

class _BackgroundHealthCardState extends State<BackgroundHealthCard> {
  static const _kFirstSeen = 'bg_health_first_seen_ms';
  bool _stale = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (!Platform.isAndroid) return;
    final prefs = appSettings.prefs;
    // Arka plan görevi ayrı bir izolede yazar; güncel değeri görmek için
    await prefs.reload();
    final now = DateTime.now();
    var first = prefs.getInt(_kFirstSeen);
    if (first == null) {
      first = now.millisecondsSinceEpoch;
      await prefs.setInt(_kFirstSeen, first);
    }
    final stale = BackgroundHealthCard.isStale(
        enabled: appSettings.requestNotifications,
        lastRun: BackgroundService.lastRun(prefs),
        firstSeen: DateTime.fromMillisecondsSinceEpoch(first),
        now: now);
    if (mounted && stale != _stale) setState(() => _stale = stale);
  }

  @override
  Widget build(BuildContext context) {
    if (!_stale) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      child: Material(
        color: AppColors.statusBg(AppColors.statusWarning),
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          onTap: () async {
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BatteryHelpScreen()));
            _check();
          },
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: Row(children: [
              const Icon(Icons.battery_alert_outlined,
                  color: AppColors.statusWarning),
              const SizedBox(width: AppDimens.spacingSm),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.bgStaleTitle,
                          style: TextStyle(
                              fontSize: AppDimens.textBody,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Text(AppStrings.bgStaleBody,
                          style: TextStyle(
                              fontSize: AppDimens.textCaption,
                              color: AppColors.textSecondary)),
                    ]),
              ),
              Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ]),
          ),
        ),
      ),
    );
  }
}
