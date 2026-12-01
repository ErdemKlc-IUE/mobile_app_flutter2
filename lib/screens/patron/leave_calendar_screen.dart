import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/leave_request.dart';
import '../../utils/date_utils.dart';
import '../../widgets/common_widgets.dart';

/// Onaylanmış izinlerin aylık takvimi. Güne dokununca o gün izinli olanlar listelenir.
class LeaveCalendarScreen extends StatefulWidget {
  const LeaveCalendarScreen({super.key});
  @override
  State<LeaveCalendarScreen> createState() => _LeaveCalendarScreenState();
}

class _LeaveCalendarScreenState extends State<LeaveCalendarScreen> {
  final Map<DateTime, List<LeaveRequest>> _byDay = {};
  DateTime _focused = PdksDate.today();
  DateTime _selected = PdksDate.today();
  bool _loading = true;
  String? _error;

  /// Uzun izinlerde takvimi şişirmemek için tek izinde en fazla bu kadar gün işlenir
  static const _maxSpanDays = 120;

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
    final all = <LeaveRequest>[];
    final errors = <String>[];
    await Future.wait(LeaveType.values.map((t) async {
      try {
        final l = await apiService.getPendingLeaveRequests(
            type: t, status: RequestStatus.approved);
        all.addAll(l);
      } catch (e) {
        errors.add(apiErrorMessage(e));
      }
    }));
    _byDay.clear();
    for (final r in all) {
      final start = PdksDate.parseDay(r.startDate);
      if (start == null) continue;
      var end = PdksDate.parseDay(r.endDate) ?? start;
      if (end.isBefore(start)) end = start;
      var d = start;
      var n = 0;
      while (!d.isAfter(end) && n < _maxSpanDays) {
        _byDay.putIfAbsent(d, () => []).add(r);
        d = DateTime(d.year, d.month, d.day + 1);
        n++;
      }
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = errors.isEmpty ? null : errors.first;
    });
  }

  List<LeaveRequest> _events(DateTime day) =>
      _byDay[DateTime(day.year, day.month, day.day)] ?? const [];

  @override
  Widget build(BuildContext context) {
    final dayList = _events(_selected);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleLeaveCalendar, actions: [
        IconButton(
            icon: const Icon(Icons.today),
            tooltip: AppStrings.today,
            onPressed: () => setState(() {
                  _focused = PdksDate.today();
                  _selected = PdksDate.today();
                })),
      ]),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: ListView(children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(AppDimens.spacingSm),
                    child: InlineError(message: _error!, onRetry: _load),
                  ),
                Container(
                  color: AppColors.cardBackground,
                  child: TableCalendar<LeaveRequest>(
                    locale: 'tr_TR',
                    firstDay: DateTime(PdksDate.today().year - 2),
                    lastDay: DateTime(PdksDate.today().year + 2, 12, 31),
                    focusedDay: _focused,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    availableCalendarFormats: const {
                      CalendarFormat.month: 'Ay'
                    },
                    selectedDayPredicate: (d) => isSameDay(d, _selected),
                    eventLoader: _events,
                    onDaySelected: (sel, foc) => setState(() {
                      _selected = DateTime(sel.year, sel.month, sel.day);
                      _focused = foc;
                    }),
                    onPageChanged: (f) => _focused = f,
                    headerStyle: const HeaderStyle(
                        titleCentered: true, formatButtonVisible: false),
                    calendarStyle: const CalendarStyle(
                      todayDecoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle),
                      selectedDecoration: BoxDecoration(
                          color: AppColors.primary, shape: BoxShape.circle),
                      markerDecoration: BoxDecoration(
                          color: AppColors.statusInfo, shape: BoxShape.circle),
                      markersMaxCount: 3,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppDimens.spacingMd,
                      AppDimens.spacingMd,
                      AppDimens.spacingMd,
                      AppDimens.spacingSm),
                  child: Text(
                      AppStrings.leaveCalendarDayTitle(
                          PdksDate.dmy(_selected), dayList.length),
                      style: const TextStyle(
                          fontSize: AppDimens.textSubtitle,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary)),
                ),
                if (dayList.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(AppDimens.spacingMd),
                    child: Text(AppStrings.leaveCalendarEmptyDay,
                        style: TextStyle(color: AppColors.textSecondary)),
                  )
                else
                  ...dayList.map((r) => Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppDimens.spacingSm),
                        child: PdksCard(
                          child: Row(children: [
                            Container(
                                width: 4,
                                height: 36,
                                color: AppColors.statusInfo),
                            const SizedBox(width: AppDimens.spacingSm),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.personnelName ?? '-',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary)),
                                    Text(
                                        '${r.leaveTypeDisplay} • ${r.startDate ?? ''}'
                                        '${r.endDate != null && r.endDate != r.startDate ? ' — ${r.endDate}' : ''}'
                                        '${(r.startTime ?? '').isNotEmpty ? ' ${r.startTime}-${r.endTime ?? ''}' : ''}',
                                        style: const TextStyle(
                                            fontSize: AppDimens.textCaption,
                                            color: AppColors.textSecondary)),
                                  ]),
                            ),
                            if ((r.department ?? '').isNotEmpty)
                              Text(r.department!,
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.textHint)),
                          ]),
                        ),
                      )),
                const SizedBox(height: AppDimens.spacingLg),
              ]),
            ),
    );
  }
}
