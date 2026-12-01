import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_constants.dart';
import '../../models/leave_submit_request.dart';
import '../../models/leave_request.dart';
import '../../widgets/common_widgets.dart';

/// activity_leave_request.xml + fragment_leave_form.xml + fragment_leave_history.xml + item_leave_history.xml
class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({super.key});
  @override
  State<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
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
        title: Text(AppStrings.titleLeaveRequest),
        bottom: TabBar(
            controller: _tab,
            labelColor: AppColors.white,
            unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
            indicatorColor: AppColors.white,
            tabs: [
              Tab(text: AppStrings.tabNewRequest),
              Tab(text: AppStrings.tabHistory)
            ]),
      ),
      body: TabBarView(
          controller: _tab, children: const [_LeaveForm(), LeaveHistoryList()]),
    );
  }
}

class _LeaveForm extends StatefulWidget {
  const _LeaveForm();
  @override
  State<_LeaveForm> createState() => _LeaveFormState();
}

class _LeaveFormState extends State<_LeaveForm> {
  int _typeIdx = 0;
  final _startD = TextEditingController(),
      _endD = TextEditingController(),
      _startT = TextEditingController(),
      _endT = TextEditingController(),
      _reason = TextEditingController();
  bool _loading = false;
  final _df = DateFormat('dd.MM.yyyy'), _tf = DateFormat('HH:mm');

  /// İzin geçmişinden okunan kalan yıllık izin hakkı (sunucu göndermezse null)
  double? _remaining;

  @override
  void initState() {
    super.initState();
    _loadRemaining();
  }

  Future<void> _loadRemaining() async {
    try {
      final h = await apiService.getLeaveHistory(sessionManager.personnelId);
      // Önce yıllık izin kayıtlarındaki değer, yoksa herhangi bir kayıttaki
      final withValue = h.where((e) => e.remainingDaysRaw != null).toList();
      final annual =
          withValue.where((e) => e.leaveType == LeaveType.annual).firstOrNull;
      final v = (annual ?? withValue.firstOrNull)?.remainingDaysRaw;
      // Sunucu bu alanı hesaplamadığında 0 gönderiyor; yanlış "0 gün" göstermemek için gizle
      if (v == null || v <= 0) return;
      if (mounted) setState(() => _remaining = v);
    } catch (_) {}
  }

  Widget _remainingCard() {
    final v = _remaining;
    if (v == null) return const SizedBox.shrink();
    final txt =
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      padding: const EdgeInsets.all(AppDimens.spacingMd),
      decoration: BoxDecoration(
        gradient: AppColors.orangeGradient,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      ),
      child: Row(children: [
        const Icon(Icons.beach_access, color: AppColors.white, size: 32),
        const SizedBox(width: AppDimens.spacingMd),
        Expanded(
          child: Text(AppStrings.remainingLeaveLabel,
              style: TextStyle(
                  color: AppColors.white,
                  fontSize: AppDimens.textBody,
                  fontWeight: FontWeight.w600)),
        ),
        Text(AppStrings.daysValue(txt),
            style: const TextStyle(
                color: AppColors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold)),
      ]),
    );
  }

  bool get _hourly => _typeIdx == 2;
  bool get _daily => _typeIdx == 1;

  // ══════════ TARİH / SAAT YARDIMCILARI ══════════

  /// Bugün — saat bilgisi olmadan
  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime? _parseDate(String s) {
    if (s.isEmpty) return null;
    try {
      return _df.parseStrict(s);
    } catch (_) {
      return null;
    }
  }

  TimeOfDay? _parseTime(String s) {
    final p = s.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  /// Seçilen tarih bugünse ve saat şu andan önceyse true
  bool _isPastTime(DateTime date, TimeOfDay t) {
    if (date.isAfter(_today)) return false;
    return DateTime(date.year, date.month, date.day, t.hour, t.minute)
        .isBefore(DateTime.now());
  }

  Future<void> _pickDate(TextEditingController c) async {
    final isStart = c == _startD;

    // Alt sınır: hiçbir tarih bugünden eski olamaz.
    // Bitiş tarihi ayrıca başlangıç tarihinden de eski olamaz.
    DateTime first = _today;
    if (!isStart) {
      final sd = _parseDate(_startD.text);
      if (sd != null && sd.isAfter(first)) first = sd;
    }

    DateTime initial = _parseDate(c.text) ?? first;
    if (initial.isBefore(first)) initial = first;

    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(_today.year + 5, 12, 31),
    );
    if (d == null) return;

    c.text = _df.format(d);

    if (isStart) {
      if (_daily || _hourly) {
        _endD.text = c.text;
      } else {
        // Başlangıç ileri alındıysa geçersiz kalan bitiş tarihini temizle
        final ed = _parseDate(_endD.text);
        if (ed != null && ed.isBefore(d)) _endD.clear();
      }
      // Bugüne çekildiyse geçmişte kalan saat seçimlerini temizle
      if (_hourly) {
        final st = _parseTime(_startT.text);
        if (st != null && _isPastTime(d, st)) _startT.clear();
        final et = _parseTime(_endT.text);
        if (et != null && _isPastTime(d, et)) _endT.clear();
      }
    }
    setState(() {});
  }

  Future<void> _pickTime(TextEditingController c) async {
    final date = _parseDate(_startD.text);
    if (date == null) {
      _msg(AppStrings.errorStartDateRequired);
      return;
    }

    final isToday = !date.isAfter(_today);
    final now = TimeOfDay.now();
    TimeOfDay initial = _parseTime(c.text) ??
        (isToday ? now : const TimeOfDay(hour: 8, minute: 0));
    if (_isPastTime(date, initial)) initial = now;

    final t = await showTimePicker(context: context, initialTime: initial);
    if (t == null) return;

    // Bugün için geçmiş saat seçilemez
    if (_isPastTime(date, t)) {
      _msg(AppStrings.errorPastTime);
      return;
    }

    if (c == _endT) {
      final st = _parseTime(_startT.text);
      if (st != null && _minutes(t) <= _minutes(st)) {
        _msg(AppStrings.errorEndTimeBeforeStart);
        return;
      }
    } else {
      // Başlangıç saati ileri alındıysa geçersiz kalan bitiş saatini temizle
      final et = _parseTime(_endT.text);
      if (et != null && _minutes(et) <= _minutes(t)) _endT.clear();
    }

    c.text = _tf.format(DateTime(0, 1, 1, t.hour, t.minute));
    setState(() {});
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _submit() async {
    final sd = _parseDate(_startD.text);
    if (sd == null) {
      _msg(AppStrings.errorStartDateRequired);
      return;
    }
    if (sd.isBefore(_today)) {
      _msg(AppStrings.errorPastDate);
      return;
    }

    if (_daily || _hourly) {
      _endD.text = _startD.text;
    } else {
      final ed = _parseDate(_endD.text);
      if (ed == null) {
        _msg(AppStrings.errorEndDateRequired);
        return;
      }
      if (ed.isBefore(_today)) {
        _msg(AppStrings.errorPastDate);
        return;
      }
      if (ed.isBefore(sd)) {
        _msg(AppStrings.errorEndBeforeStart);
        return;
      }
    }

    if (_hourly) {
      final st = _parseTime(_startT.text), et = _parseTime(_endT.text);
      if (st == null || et == null) {
        _msg(AppStrings.errorTimeRangeRequired);
        return;
      }
      if (_isPastTime(sd, st)) {
        _msg(AppStrings.errorPastTime);
        return;
      }
      if (_minutes(et) <= _minutes(st)) {
        _msg(AppStrings.errorEndTimeBeforeStart);
        return;
      }
    }
    setState(() => _loading = true);
    try {
      final req = LeaveSubmitRequest(
          personnelId: sessionManager.personnelId,
          leaveType: LeaveType.values[_typeIdx],
          startDate: _startD.text,
          endDate: _endD.text,
          startTime: _hourly ? _startT.text : null,
          endTime: _hourly ? _endT.text : null,
          reason: _reason.text.isEmpty ? '-' : _reason.text);
      final resp = await apiService.submitLeaveRequest(req);
      if (mounted) {
        _msg(resp.success
            ? AppStrings.leaveRequestSent
            : (resp.message ?? AppStrings.errorSubmitFailed));
        if (resp.success) {
          _startD.clear();
          _endD.clear();
          _startT.clear();
          _endT.clear();
          _reason.clear();
          setState(() => _typeIdx = 0);
        }
      }
    } catch (e) {
      if (mounted) {
        _msg(AppStrings.errorOperation);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        child: Column(children: [
          _remainingCard(),
          PdksCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(AppStrings.leaveType,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary)),
                const SizedBox(height: AppDimens.spacingXs),
                Container(
                  height: AppDimens.buttonHeight,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.spacingSm),
                  decoration: BoxDecoration(
                      color: AppColors.inputFill,
                      borderRadius:
                          BorderRadius.circular(AppDimens.buttonRadius),
                      border: Border.all(color: AppColors.divider)),
                  child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                          isExpanded: true,
                          value: _typeIdx,
                          items: List.generate(
                              3,
                              (i) => DropdownMenuItem(
                                  value: i, child: Text(LeaveType.labels[i]))),
                          onChanged: (v) => setState(() {
                                _typeIdx = v ?? 0;
                                if (_daily || _hourly) {
                                  _endD.text = _startD.text;
                                }
                              }))),
                ),
                const SizedBox(height: AppDimens.spacingMd),
                Text(AppStrings.startDate,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary)),
                const SizedBox(height: AppDimens.spacingXs),
                TextField(
                    controller: _startD,
                    readOnly: true,
                    onTap: () => _pickDate(_startD),
                    decoration:
                        InputDecoration(hintText: AppStrings.selectDate)),
                const SizedBox(height: AppDimens.spacingMd),
                Text(AppStrings.endDate,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary)),
                const SizedBox(height: AppDimens.spacingXs),
                TextField(
                    controller: _endD,
                    readOnly: true,
                    enabled: !_daily && !_hourly,
                    onTap: () => _pickDate(_endD),
                    decoration:
                        InputDecoration(hintText: AppStrings.selectDate)),
                if (_hourly) ...[
                  const SizedBox(height: AppDimens.spacingMd),
                  Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(AppStrings.startTime,
                              style: TextStyle(
                                  fontSize: AppDimens.textCaption,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: AppDimens.spacingXs),
                          TextField(
                              controller: _startT,
                              readOnly: true,
                              onTap: () => _pickTime(_startT),
                              decoration: InputDecoration(
                                  hintText: AppStrings.timeHint)),
                        ])),
                    const SizedBox(width: AppDimens.spacingSm),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(AppStrings.endTime,
                              style: TextStyle(
                                  fontSize: AppDimens.textCaption,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: AppDimens.spacingXs),
                          TextField(
                              controller: _endT,
                              readOnly: true,
                              onTap: () => _pickTime(_endT),
                              decoration: InputDecoration(
                                  hintText: AppStrings.timeHint)),
                        ])),
                  ]),
                ],
                const SizedBox(height: AppDimens.spacingMd),
                Text(AppStrings.description,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary)),
                const SizedBox(height: AppDimens.spacingXs),
                TextField(
                    controller: _reason,
                    maxLines: 3,
                    decoration:
                        InputDecoration(hintText: AppStrings.leaveReasonHint)),
                const SizedBox(height: AppDimens.spacingMd),
                SizedBox(
                    width: double.infinity,
                    height: AppDimens.buttonHeight,
                    child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.white))
                            : Text(AppStrings.submitRequest))),
              ])),
        ]));
  }
}

/// İzin geçmişi listesi. [personnelId] verilirse (patron) o personelin geçmişi.
class LeaveHistoryList extends StatefulWidget {
  final int? personnelId;
  const LeaveHistoryList({super.key, this.personnelId});
  @override
  State<LeaveHistoryList> createState() => _LeaveHistState();
}

class _LeaveHistState extends State<LeaveHistoryList> {
  List<LeaveRequest> _items = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _items = await apiService
          .getLeaveHistory(widget.personnelId ?? sessionManager.personnelId);
    } catch (e) {
      _error = apiErrorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);
    if (_items.isEmpty) {
      return EmptyState(message: AppStrings.leaveHistoryEmpty);
    }
    return ListView.builder(
        padding: const EdgeInsets.all(AppDimens.spacingSm),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final it = _items[i];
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
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(it.leaveTypeDisplay,
                        style: TextStyle(
                            fontSize: AppDimens.textBody,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                    Text('${it.startDate ?? ''} — ${it.endDate ?? ''}',
                        style: TextStyle(
                            fontSize: AppDimens.textCaption,
                            color: AppColors.textSecondary)),
                    Text(AppStrings.requestDateLabel(it.requestDate ?? '-'),
                        style:
                            TextStyle(fontSize: 11, color: AppColors.textHint)),
                  ])),
              StatusBadge(status: it.status ?? ''),
            ]),
          );
        });
  }
}
