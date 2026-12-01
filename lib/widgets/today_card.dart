import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/attendance_record.dart';
import '../services/home_widget_service.dart';
import '../utils/date_utils.dart';

/// Personel ana ekranındaki "Bugün" kartı: giriş/çıkış saati, içeride/dışarıda
/// bilgisi ve içerideyken canlı çalışma süresi.
class TodayCard extends StatefulWidget {
  const TodayCard({super.key});

  @override
  State<TodayCard> createState() => TodayCardState();
}

class TodayCardState extends State<TodayCard> with WidgetsBindingObserver {
  AttendanceRecord? _rec;
  bool _loading = true;
  String? _error;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    reload();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _inside) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) reload();
  }

  Future<void> reload() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await apiService.getDailyReport(sessionManager.personnelId);
      final today = PdksDate.today();
      _rec = list.where((r) => PdksDate.parseDay(r.date) == today).firstOrNull;
      HomeWidgetService.showPersonel(_rec);
    } catch (e) {
      _error = apiErrorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  bool get _hasIn => (_rec?.checkIn ?? '').trim().isNotEmpty;
  bool get _hasOut => (_rec?.checkOut ?? '').trim().isNotEmpty;

  /// İçeride mi? Önce sunucu kaydı, kayıt yoksa son başarılı yerel işlem.
  bool get _inside {
    if (_rec != null) return _hasIn && !_hasOut;
    final last = checkInGuard.lastSuccessAt(sessionManager.personnelId);
    if (last == null || !PdksDate.isSameDay(last, DateTime.now())) {
      return false;
    }
    return checkInGuard.lastAction(sessionManager.personnelId) == 'in';
  }

  Duration? get _worked {
    if (!_hasIn) return null;
    final start = PdksDate.atTime(PdksDate.today(), _rec!.checkIn);
    if (start == null) return null;
    final end = _hasOut
        ? PdksDate.atTime(PdksDate.today(), _rec!.checkOut)
        : DateTime.now();
    if (end == null || end.isBefore(start)) return null;
    return end.difference(start);
  }

  @override
  Widget build(BuildContext context) {
    final inside = _inside;
    final worked = _worked;
    final statusColor =
        inside ? AppColors.statusSuccess : AppColors.statusNeutral;

    return Material(
      color: AppColors.cardBackground,
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        onTap: reload,
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.spacingMd),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 4, height: 22, color: AppColors.primary),
              const SizedBox(width: AppDimens.spacingSm),
              Expanded(
                child: Text(AppStrings.todayTitle,
                    style: TextStyle(
                        fontSize: AppDimens.textSubtitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
              ),
              if (_loading)
                const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary))
              else
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.circle, size: 8, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                        inside
                            ? AppStrings.todayInside
                            : AppStrings.todayOutside,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusColor)),
                  ]),
                ),
            ]),
            const SizedBox(height: AppDimens.spacingSm),
            if (_error != null && _rec == null)
              Text(_error!,
                  style: const TextStyle(
                      fontSize: AppDimens.textCaption,
                      color: AppColors.statusDanger))
            else
              Row(children: [
                _cell(AppStrings.todayCheckIn,
                    _hasIn ? _short(_rec!.checkIn!) : '--:--'),
                _cell(AppStrings.todayCheckOut,
                    _hasOut ? _short(_rec!.checkOut!) : '--:--'),
                _cell(
                    inside
                        ? AppStrings.todayWorkingNow
                        : AppStrings.todayWorked,
                    worked == null ? '-' : PdksDate.duration(worked),
                    highlight: inside),
              ]),
            if (!_loading && _rec == null && _error == null)
              Padding(
                padding: EdgeInsets.only(top: AppDimens.spacingXs),
                child: Text(AppStrings.todayNoRecord,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        color: AppColors.textSecondary)),
              ),
          ]),
        ),
      ),
    );
  }

  static String _short(String t) {
    final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(t);
    return m == null ? t : '${m.group(1)!.padLeft(2, '0')}:${m.group(2)}';
  }

  Widget _cell(String label, String value, {bool highlight = false}) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 11, color: AppColors.textHint)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: highlight
                    ? AppColors.statusSuccess
                    : AppColors.textPrimary)),
      ]),
    );
  }
}
