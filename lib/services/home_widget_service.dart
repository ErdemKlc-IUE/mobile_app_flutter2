import 'dart:io';

import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../constants/app_strings.dart';
import '../models/attendance_record.dart';
import '../models/dashboard_summary.dart';
import '../utils/date_utils.dart';
import 'api_service.dart';
import 'session_manager.dart';

/// Android ana ekran widget'ı: patron için içerideki personel sayısı,
/// personel için bugünkü giriş/çıkış saati.
class HomeWidgetService {
  static const _provider = 'tr.com.onlinepdks.mobile.PdksHomeWidgetProvider';

  static Future<void> _save(
      {required String title,
      required String value,
      required String subtitle}) async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>('w_title', title);
      await HomeWidget.saveWidgetData<String>('w_value', value);
      await HomeWidget.saveWidgetData<String>('w_subtitle', subtitle);
      await HomeWidget.saveWidgetData<String>('w_updated',
          '${AppStrings.widgetUpdated} ${DateFormat('HH:mm').format(DateTime.now())}');
      await HomeWidget.updateWidget(qualifiedAndroidName: _provider);
    } catch (_) {}
  }

  static Future<void> showPatron(DashboardSummary s) => _save(
        title: AppStrings.insideNowLabel,
        value: '${s.insideCount}',
        subtitle: AppStrings.widgetPatronSubtitle(
            s.activeCount, s.onLeaveCount, s.absentCount),
      );

  static Future<void> showPersonel(AttendanceRecord? today) {
    final hasIn = (today?.checkIn ?? '').trim().isNotEmpty;
    final hasOut = (today?.checkOut ?? '').trim().isNotEmpty;
    String short(String? t) {
      final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(t ?? '');
      return m == null
          ? '--:--'
          : '${m.group(1)!.padLeft(2, '0')}:${m.group(2)}';
    }

    return _save(
      title: AppStrings.todayTitle,
      value: hasIn ? short(today!.checkIn) : '--:--',
      subtitle: !hasIn
          ? AppStrings.todayNoRecord
          : hasOut
              ? '${AppStrings.todayCheckOut}: ${short(today!.checkOut)}'
              : AppStrings.todayInside,
    );
  }

  static Future<void> showLoggedOut() => _save(
      title: AppStrings.appName, value: '—', subtitle: AppStrings.widgetSignIn);

  /// Arka plan görevi için: oturuma göre veriyi çekip widget'ı günceller
  /// [attendanceAllowed]: personelde günlük rapor ekranı kapalıysa sunucu
  /// veriyi vermez; widget son gösterdiği değerle kalır.
  static Future<void> refresh(SessionManager s, ApiService api,
      {bool attendanceAllowed = true}) async {
    if (!Platform.isAndroid) return;
    if (!s.isLoggedIn) return showLoggedOut();
    if (s.isPatron) {
      await showPatron(await api.getDashboardSummary());
    } else if (attendanceAllowed) {
      final list = await api.getDailyReport(s.personnelId);
      final today = PdksDate.today();
      await showPersonel(
          list.where((r) => PdksDate.parseDay(r.date) == today).firstOrNull);
    }
  }
}
