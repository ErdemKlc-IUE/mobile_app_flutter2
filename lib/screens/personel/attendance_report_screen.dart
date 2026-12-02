import 'package:flutter/material.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../models/attendance_record.dart';
import '../../services/pdf_export.dart';
import '../../utils/date_utils.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';

/// activity_attendance_report.xml + item_attendance.xml birebir karşılığı
class AttendanceReportScreen extends StatefulWidget {
  /// Patron başka bir personelin raporuna bakarken verilir; null ise oturumdaki personel
  final int? personnelId;
  final String? personName;
  const AttendanceReportScreen({super.key, this.personnelId, this.personName});
  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<AttendanceRecord> _records = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (!_tab.indexIsChanging) _load();
    });
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final id = widget.personnelId ?? sessionManager.personnelId;
      _records = _tab.index == 0
          ? await apiService.getDailyReport(id)
          : await apiService.getWeeklyReport(id);
    } catch (e) {
      _records = [];
      _error = apiErrorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text(widget.personName ?? AppStrings.titleAttendanceReport),
        actions: [
          IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: AppStrings.exportPdf,
              onPressed: _records.isEmpty ? null : _export),
        ],
        bottom: TabBar(
            controller: _tab,
            labelColor: AppColors.white,
            unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
            indicatorColor: AppColors.white,
            tabs: [
              Tab(text: AppStrings.tabDaily),
              Tab(text: AppStrings.tabWeekly)
            ]),
      ),
      body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _load,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary))
              : _error != null
                  ? ErrorState(message: _error!, onRetry: _load)
                  : _records.isEmpty
                      ? EmptyState(message: AppStrings.noRecords)
                      : ListView.builder(
                          padding: const EdgeInsets.all(AppDimens.spacingSm),
                          itemCount: _records.length + (_showChart ? 1 : 0),
                          itemBuilder: (_, i) {
                            if (_showChart) {
                              if (i == 0) return _weekChart();
                              return _AttItem(r: _records[i - 1]);
                            }
                            return _AttItem(r: _records[i]);
                          })),
    );
  }

  /// Haftalık sekmede günlük çalışma saatleri grafiği
  bool get _showChart =>
      _tab.index == 1 &&
      _records.any((r) => (PdksDate.parseHours(r.workHours) ?? 0) > 0);

  Widget _weekChart() {
    final recs = _records.reversed.toList(); // eskiden yeniye
    return PdksCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(AppStrings.chartWeekHours,
            style: TextStyle(
                fontSize: AppDimens.textSubtitle,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        const SizedBox(height: AppDimens.spacingMd),
        PdksBarChart(
          height: 170,
          labels: recs.map((r) {
            final d = PdksDate.parseDay(r.date);
            if ((r.dayName ?? '').length >= 3) {
              return r.dayName!.substring(0, 3);
            }
            return d == null ? '' : '${d.day}';
          }).toList(),
          primary:
              recs.map((r) => PdksDate.parseHours(r.workHours) ?? 0).toList(),
          secondary: recs
              .map((r) => PdksDate.parseHours(r.overtimeHours) ?? 0)
              .toList(),
        ),
        const SizedBox(height: AppDimens.spacingSm),
        ChartLegend(items: [
          (AppColors.primary, AppStrings.pdfWork),
          (AppColors.statusInfo, AppStrings.pdfOvertime),
        ]),
      ]),
    );
  }

  Future<void> _export() async {
    try {
      await PdfExport.attendance(
          personName: widget.personName ?? sessionManager.personnelName,
          period: _tab.index == 0 ? AppStrings.tabDaily : AppStrings.tabWeekly,
          records: _records);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AppStrings.pdfFailed)));
      }
    }
  }
}

/// item_attendance.xml karşılığı
class _AttItem extends StatelessWidget {
  final AttendanceRecord r;
  const _AttItem({required this.r});

  @override
  Widget build(BuildContext context) {
    // Tarihten gün numarasını çıkar
    String dayNum = '';
    if (r.date != null && r.date!.contains('.')) dayNum = r.date!.split('.')[0];

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1))
          ]),
      padding: const EdgeInsets.all(AppDimens.spacingMd),
      child: Row(children: [
        // Tarih / gün
        SizedBox(
            width: 60,
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(dayNum,
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
              Text(r.dayName ?? '',
                  style:
                      TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ])),
        Container(
            width: 1,
            height: 40,
            color: AppColors.divider,
            margin:
                const EdgeInsets.symmetric(horizontal: AppDimens.spacingSm)),
        // Giriş-çıkış
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(crossAxisAlignment: WrapCrossAlignment.end, children: [
            Text(AppStrings.reportIn,
                style: TextStyle(
                    fontSize: AppDimens.textCaption,
                    color: AppColors.textHint)),
            Text(r.checkIn ?? '--:--',
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
            Text(AppStrings.reportOut,
                style: TextStyle(
                    fontSize: AppDimens.textCaption,
                    color: AppColors.textHint)),
            Text(r.checkOut ?? '--:--',
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
          ]),
          const SizedBox(height: 2),
          Text(
              r.overtimeHours != null && r.overtimeHours!.isNotEmpty
                  ? AppStrings.workOvertimeSummary(
                      r.workHours ?? '-', r.overtimeHours!)
                  : AppStrings.workSummary(r.workHours ?? '-'),
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ])),
        StatusBadge(status: r.status),
      ]),
    );
  }
}
