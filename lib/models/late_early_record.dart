import '../constants/app_constants.dart';
import '../constants/app_strings.dart';

class LateEarlyRecord {
  final String? personnelName, department, scheduledTime, actualTime, date;
  final String type;
  final int differenceMinutes;

  LateEarlyRecord(
      {this.personnelName,
      this.department,
      this.type = '',
      this.scheduledTime,
      this.actualTime,
      this.differenceMinutes = 0,
      this.date});

  String get typeDisplay {
    switch (type) {
      case OvertimeType.overtime:
        return AppStrings.typeOvertime;
      case OvertimeType.undertime:
        return AppStrings.typeUndertime;
      case AttendanceStatus.late:
        return AppStrings.typeLate;
      case AttendanceStatus.early:
        return AppStrings.typeEarly;
      default:
        return type;
    }
  }

  factory LateEarlyRecord.fromJson(Map<String, dynamic> j) => LateEarlyRecord(
        personnelName: j['personnel_name'],
        department: j['department'],
        type: j['type'] ?? '',
        scheduledTime: j['scheduled_time'],
        actualTime: j['actual_time'],
        differenceMinutes: j['difference_minutes'] ?? 0,
        date: j['date'],
      );
}
