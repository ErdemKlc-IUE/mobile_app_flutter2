import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../models/monthly_overtime.dart';
import '../../services/pdf_export.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';

/// activity_monthly_overtime.xml birebir karşılığı
class MonthlyOvertimeScreen extends StatefulWidget {
  /// Patron başka bir personelin mesaisine bakarken verilir
  final int? personnelId;
  final String? personName;
  const MonthlyOvertimeScreen({super.key, this.personnelId, this.personName});
  @override
  State<MonthlyOvertimeScreen> createState() => _MonthlyOvertimeScreenState();
}

class _MonthlyOvertimeScreenState extends State<MonthlyOvertimeScreen> {
  MonthlyOvertime? _data;
  bool _loading = false;
  String? _error;
  late List<String> _labels, _values;
  int _selIdx = 0;

  /// Grafik için son 6 ayın verisi (eskiden yeniye)
  List<MonthlyOvertime?> _trend = [];
  bool _trendLoading = true;

  int get _pid => widget.personnelId ?? sessionManager.personnelId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _labels = List.generate(6, (i) {
      final d = DateTime(now.year, now.month - i);
      return DateFormat('MMMM yyyy', AppStrings.dateLocale).format(d);
    });
    _values = List.generate(6, (i) {
      final d = DateTime(now.year, now.month - i);
      return DateFormat('yyyy-MM').format(d);
    });
    _load();
    _loadTrend();
  }

  Future<void> _loadTrend() async {
    setState(() => _trendLoading = true);
    final res = await Future.wait(_values.reversed.map((m) async {
      try {
        return await apiService.getMonthlyOvertime(_pid, m);
      } catch (_) {
        return null;
      }
    }));
    if (!mounted) return;
    setState(() {
      _trend = res;
      _trendLoading = false;
    });
  }

  Future<void> _export() async {
    final d = _data;
    if (d == null) return;
    try {
      await PdfExport.monthlySummary(
          personName: widget.personName ?? sessionManager.personnelName,
          monthLabel: _labels[_selIdx],
          data: d);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AppStrings.pdfFailed)));
      }
    }
  }

  Widget _trendCard() {
    if (_trendLoading) {
      return const Padding(
        padding: EdgeInsets.all(AppDimens.spacingLg),
        child:
            Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    if (_trend.every((e) => e == null)) return const SizedBox.shrink();
    final now = DateTime.now();
    final labels = List.generate(6, (i) {
      final d = DateTime(now.year, now.month - 5 + i);
      return DateFormat('MMM', AppStrings.dateLocale).format(d);
    });
    return PdksCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(AppStrings.chartSixMonths,
            style: TextStyle(
                fontSize: AppDimens.textSubtitle,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        const SizedBox(height: AppDimens.spacingMd),
        PdksBarChart(
          labels: labels,
          primary: _trend.map((e) => e?.totalWorkHours ?? 0).toList(),
          secondary: _trend.map((e) => e?.totalOvertimeHours ?? 0).toList(),
          primaryColor: AppColors.primary,
          secondaryColor: AppColors.statusInfo,
        ),
        const SizedBox(height: AppDimens.spacingSm),
        ChartLegend(items: [
          (AppColors.primary, AppStrings.statTotalHours),
          (AppColors.statusInfo, AppStrings.statOvertimeHours),
        ]),
      ]),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _data = await apiService.getMonthlyOvertime(_pid, _values[_selIdx]);
    } catch (e) {
      _data = null;
      _error = apiErrorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(
          title: widget.personName ?? AppStrings.titleMonthlyOvertime,
          actions: [
            IconButton(
                icon: const Icon(Icons.picture_as_pdf_outlined),
                tooltip: AppStrings.exportPdf,
                onPressed: _data == null ? null : _export),
          ]),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimens.spacingMd),
          child: Column(children: [
            // Ay seçici — bg_edit_text.xml stili
            Container(
              height: AppDimens.buttonHeight,
              padding:
                  const EdgeInsets.symmetric(horizontal: AppDimens.spacingSm),
              margin: const EdgeInsets.only(bottom: AppDimens.spacingMd),
              decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
                  border: Border.all(color: AppColors.divider)),
              child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                      isExpanded: true,
                      value: _selIdx,
                      items: List.generate(
                          _labels.length,
                          (i) => DropdownMenuItem(
                              value: i, child: Text(_labels[i]))),
                      onChanged: (v) {
                        _selIdx = v ?? 0;
                        _load();
                      })),
            ),

            if (_loading)
              const CircularProgressIndicator(color: AppColors.primary)
            else if (_error != null)
              InlineError(message: _error!, onRetry: _load)
            else if (_data != null)
              PdksCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(AppStrings.monthlySummary,
                        style: TextStyle(
                            fontSize: AppDimens.textSubtitle,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: AppDimens.spacingMd),
                    // 2x3 GridLayout karşılığı
                    GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1.5,
                        children: [
                          _StatBox(
                              label: AppStrings.statTotalHours,
                              value: _data!.totalWorkHours.toStringAsFixed(1),
                              color: AppColors.primary),
                          _StatBox(
                              label: AppStrings.statOvertimeHours,
                              value:
                                  _data!.totalOvertimeHours.toStringAsFixed(1),
                              color: AppColors.accent),
                          _StatBox(
                              label: AppStrings.statWorkDays,
                              value: '${_data!.totalWorkDays}',
                              color: AppColors.statusSuccess),
                          _StatBox(
                              label: AppStrings.statAbsent,
                              value: '${_data!.absentDays}',
                              color: AppColors.statusDanger),
                          _StatBox(
                              label: AppStrings.statLate,
                              value: '${_data!.lateCount}',
                              color: AppColors.statusWarning),
                          _StatBox(
                              label: AppStrings.statEarly,
                              value: '${_data!.earlyLeaveCount}',
                              color: AppColors.statusEarly),
                        ]),
                  ])),
            const SizedBox(height: AppDimens.spacingSm),
            _trendCard(),
          ])),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatBox(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.spacingMd),
      decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(value,
            style: TextStyle(
                fontSize: AppDimens.textLargeNumber,
                fontWeight: FontWeight.bold,
                color: color)),
        Text(label,
            style: TextStyle(
                fontSize: AppDimens.textCaption,
                color: AppColors.textSecondary)),
      ]),
    );
  }
}
