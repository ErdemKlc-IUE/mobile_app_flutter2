import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../constants/app_theme.dart';

/// Gruplanmış/tekli çubuk grafik: her kategori için bir veya iki değer.
class PdksBarChart extends StatelessWidget {
  final List<String> labels;
  final List<double> primary;
  final List<double>? secondary;
  final Color primaryColor;
  final Color secondaryColor;
  final String unit;
  final double height;

  const PdksBarChart({
    super.key,
    required this.labels,
    required this.primary,
    this.secondary,
    this.primaryColor = AppColors.primary,
    this.secondaryColor = AppColors.statusInfo,
    this.unit = 'sa',
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    final all = [...primary, ...?secondary];
    final maxV = all.isEmpty ? 1.0 : all.reduce(math.max);
    final top = maxV <= 0 ? 1.0 : (maxV * 1.2).ceilToDouble();
    final interval = top <= 5 ? 1.0 : (top / 4).ceilToDouble();
    final barWidth = secondary == null ? 16.0 : 9.0;

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: top,
          minY: 0,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.divider, strokeWidth: 1),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.textPrimary,
              getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                '${rod.toY.toStringAsFixed(1)} $unit',
                const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: interval,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(v.toStringAsFixed(0),
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary)),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= labels.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(labels[i],
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textSecondary)),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(labels.length, (i) {
            return BarChartGroupData(x: i, barsSpace: 3, barRods: [
              BarChartRodData(
                  toY: i < primary.length ? primary[i] : 0,
                  color: primaryColor,
                  width: barWidth,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(4))),
              if (secondary != null)
                BarChartRodData(
                    toY: i < secondary!.length ? secondary![i] : 0,
                    color: secondaryColor,
                    width: barWidth,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(4))),
            ]);
          }),
        ),
      ),
    );
  }
}

/// Grafik altındaki renk açıklaması
class ChartLegend extends StatelessWidget {
  final List<(Color, String)> items;
  const ChartLegend({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppDimens.spacingMd,
      children: [
        for (final (c, t) in items)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                    color: c, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 4),
            Text(t,
                style: const TextStyle(
                    fontSize: AppDimens.textCaption,
                    color: AppColors.textSecondary)),
          ]),
      ],
    );
  }
}
