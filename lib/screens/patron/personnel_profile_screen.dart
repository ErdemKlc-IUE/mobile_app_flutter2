import 'package:flutter/material.dart';

import '../../constants/app_strings.dart';
import '../../utils/tr_text.dart';
import '../../constants/app_theme.dart';
import '../../models/personnel_info.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/device_reset.dart';
import '../personel/attendance_report_screen.dart';
import '../personel/leave_request_screen.dart';
import '../personel/monthly_overtime_screen.dart';

/// Patron için tek personelin detay ekranı: bugünkü durum, raporlar ve
/// cihaz kaydı sıfırlama.
///
/// Raporlar personel uç noktalarını `personnel_id` ile çağırır. Sunucu patron
/// token'ıyla başka bir personelin verisini vermezse ilgili ekranda hata
/// mesajı ve "Tekrar dene" görünür.
class PersonnelProfileScreen extends StatelessWidget {
  final PersonnelInfo person;
  const PersonnelProfileScreen({super.key, required this.person});

  @override
  Widget build(BuildContext context) {
    final p = person;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: p.name, actions: [
        IconButton(
          icon: const Icon(Icons.phonelink_erase),
          tooltip: AppStrings.deviceResetOption,
          onPressed: () => confirmDeviceReset(context, p),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        children: [
          PdksCard(
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryVeryLight,
                child: Text(_initials(p.name),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
              ),
              const SizedBox(width: AppDimens.spacingMd),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text(p.name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppDimens.textSubtitle,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary)),
                        ),
                        if (p.isInside) ...[
                          const SizedBox(width: 6),
                          const InsideBadge(),
                        ],
                      ]),
                      if ((p.department ?? '').isNotEmpty)
                        Text(p.department!,
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textSecondary)),
                      const SizedBox(height: AppDimens.spacingSm),
                      Row(children: [
                        Text(
                            '${AppStrings.todayCheckIn}: ${p.checkIn ?? '--:--'}',
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textPrimary)),
                        const SizedBox(width: AppDimens.spacingMd),
                        Text(
                            '${AppStrings.todayCheckOut}: ${p.checkOut ?? '--:--'}',
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textPrimary)),
                      ]),
                    ]),
              ),
              StatusBadge(status: p.status),
            ]),
          ),
          const SizedBox(height: AppDimens.spacingSm),
          MenuCard(
            accentColor: AppColors.statusInfo,
            title: AppStrings.titleAttendanceReport,
            subtitle: AppStrings.profileAttendanceSubtitle,
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => AttendanceReportScreen(
                        personnelId: p.id, personName: p.name))),
          ),
          MenuCard(
            accentColor: AppColors.statusWarning,
            title: AppStrings.titleMonthlyOvertime,
            subtitle: AppStrings.profileOvertimeSubtitle,
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => MonthlyOvertimeScreen(
                        personnelId: p.id, personName: p.name))),
          ),
          MenuCard(
            accentColor: AppColors.statusSuccess,
            title: AppStrings.profileLeaveHistory,
            subtitle: AppStrings.profileLeaveSubtitle,
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => Scaffold(
                          backgroundColor: AppColors.background,
                          appBar: PdksToolbar(
                              title:
                                  '${p.name} — ${AppStrings.profileLeaveHistory}'),
                          body: LeaveHistoryList(personnelId: p.id),
                        ))),
          ),
          Padding(
            padding: EdgeInsets.all(AppDimens.spacingSm),
            child: Text(AppStrings.profileAccessNote,
                style: TextStyle(
                    fontSize: AppDimens.textCaption,
                    color: AppColors.textHint)),
          ),
        ],
      ),
    );
  }

  static String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return TrText.upper(parts.first[0]);
    return TrText.upper(parts.first[0] + parts.last[0]);
  }
}
