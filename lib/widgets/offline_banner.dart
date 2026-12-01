import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../services/api_cache.dart';

/// Bağlantı yokken önbellekten veri gösterildiğinde ekranın altında çıkan bant
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DateTime?>(
      valueListenable: ApiCache.offlineDataTime,
      builder: (context, t, _) {
        if (t == null) return const SizedBox.shrink();
        final now = DateTime.now();
        final sameDay =
            t.year == now.year && t.month == now.month && t.day == now.day;
        final label = DateFormat(sameDay ? 'HH:mm' : 'dd.MM HH:mm').format(t);
        return Material(
          color: AppColors.textPrimary,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.spacingMd, vertical: 6),
              child: Row(children: [
                Icon(Icons.cloud_off, size: 16, color: AppColors.background),
                const SizedBox(width: AppDimens.spacingSm),
                Expanded(
                  child: Text(AppStrings.offlineBanner(label),
                      style: TextStyle(
                          fontSize: AppDimens.textCaption,
                          color: AppColors.background)),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
