import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../main.dart';
import '../../constants/api_config.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_constants.dart';
import '../../models/late_early_record.dart';
import '../../services/pdf_export.dart';
import '../../widgets/common_widgets.dart';

/// activity_late_early_list.xml + item_late_early.xml
class LateEarlyListScreen extends StatefulWidget {
  const LateEarlyListScreen({super.key});
  @override
  State<LateEarlyListScreen> createState() => _LateEarlyListScreenState();
}

class _LateEarlyListScreenState extends State<LateEarlyListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<LateEarlyRecord> _all = [];
  String _filter = OvertimeType.overtime;
  bool _loading = false;
  String? _error;

  /// null: sunucunun varsayılan günü (dün)
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (!_tab.indexIsChanging) {
        setState(() => _filter =
            _tab.index == 0 ? OvertimeType.overtime : OvertimeType.undertime);
      }
    });
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _all = await apiService.getLateEarlyReport(
          date: _date == null
              ? null
              : DateFormat(ApiConfig.dateParamFormat).format(_date!));
    } catch (e) {
      _all = [];
      _error = apiErrorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  List<LateEarlyRecord> get _filtered =>
      _all.where((r) => r.type == _filter).toList();
  int get _oC => _all.where((r) => r.type == OvertimeType.overtime).length;
  int get _uC => _all.where((r) => r.type == OvertimeType.undertime).length;

  /// Dışa aktarma ve başlıklar için seçili günün metni
  String get dateLabel => _date == null
      ? AppStrings.lateEarlyDefaultDay
      : DateFormat('dd MMMM yyyy, EEEE', 'tr_TR').format(_date!);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? _today.subtract(const Duration(days: 1)),
      firstDate: DateTime(_today.year - 2),
      lastDate: _today,
    );
    if (d == null) return;
    setState(() => _date = d);
    _load();
  }

  void _shift(int days) {
    final base = _date ?? _today.subtract(const Duration(days: 1));
    final next = base.add(Duration(days: days));
    if (next.isAfter(_today)) return;
    setState(() => _date = next);
    _load();
  }

  Widget _dateBar() {
    final canNext = _date != null && _date!.isBefore(_today);
    return Material(
      color: AppColors.cardBackground,
      child: Row(children: [
        IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: AppStrings.previousDay,
            onPressed: () => _shift(-1)),
        Expanded(
          child: InkWell(
            onTap: _pickDate,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.calendar_month,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(dateLabel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: AppDimens.textBody,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary)),
                ),
              ]),
            ),
          ),
        ),
        IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: AppStrings.nextDay,
            onPressed: canNext ? () => _shift(1) : null),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: const Text(AppStrings.titleLateEarly),
        actions: [
          IconButton(
              icon: const Icon(Icons.calendar_month),
              tooltip: AppStrings.pickDate,
              onPressed: _pickDate),
          IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: AppStrings.exportPdf,
              onPressed: _all.isEmpty
                  ? null
                  : () async {
                      try {
                        await PdfExport.lateEarly(
                            dayLabel: dateLabel, records: _all);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(AppStrings.pdfFailed)));
                        }
                      }
                    }),
        ],
        bottom: TabBar(
            controller: _tab,
            labelColor: AppColors.white,
            unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
            indicatorColor: AppColors.white,
            tabs: [
              Tab(text: '${AppStrings.tabOvertime} ($_oC)'),
              Tab(text: '${AppStrings.tabUndertime} ($_uC)')
            ]),
      ),
      body: Column(children: [
        _dateBar(),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _load,
            child: _body(),
          ),
        ),
      ]),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);
    if (_filtered.isEmpty) {
      return EmptyState(
          message: _date != null
              ? (_filter == OvertimeType.overtime
                  ? AppStrings.emptyOvertimeDay
                  : AppStrings.emptyUndertimeDay)
              : (_filter == OvertimeType.overtime
                  ? AppStrings.emptyOvertime
                  : AppStrings.emptyUndertime));
    }
    return ListView.builder(
        padding: const EdgeInsets.all(AppDimens.spacingSm),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _LeItem(r: _filtered[i]));
  }
}

/// item_late_early.xml karşılığı
class _LeItem extends StatelessWidget {
  final LateEarlyRecord r;
  const _LeItem({required this.r});

  @override
  Widget build(BuildContext context) {
    final isOver = r.type == OvertimeType.overtime;
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      padding: const EdgeInsets.all(AppDimens.spacingMd),
      decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1))
          ]),
      child: Row(children: [
        // Tür badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
              gradient: AppColors.orangeGradient,
              borderRadius: BorderRadius.circular(4)),
          child: Text(isOver ? 'FAZLA' : 'EKSİK',
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.white)),
        ),
        const SizedBox(width: AppDimens.spacingSm),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.personnelName ?? '-',
              style: const TextStyle(
                  fontSize: AppDimens.textBody,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
          Text(r.department ?? '',
              style: const TextStyle(
                  fontSize: AppDimens.textCaption,
                  color: AppColors.textSecondary)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(r.actualTime ?? '-',
              style: const TextStyle(
                  fontSize: AppDimens.textBody,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
          Text('+${r.differenceMinutes} dk',
              style: TextStyle(
                  fontSize: AppDimens.textCaption,
                  color: isOver
                      ? AppColors.statusSuccess
                      : AppColors.statusDanger)),
        ]),
      ]),
    );
  }
}
