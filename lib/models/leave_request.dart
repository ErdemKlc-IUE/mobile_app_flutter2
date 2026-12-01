import '../constants/app_constants.dart';
import '../constants/app_strings.dart';

class LeaveRequest {
  final String? id,
      personnelName,
      department,
      startDate,
      endDate,
      startTime,
      endTime,
      reason,
      status,
      requestDate;
  final String leaveType;
  final double remainingDays;

  /// Sunucu `remaining_days` alanını gönderdiyse değeri, göndermediyse null
  final double? remainingDaysRaw;

  LeaveRequest(
      {this.id,
      this.personnelName,
      this.department,
      this.leaveType = '',
      this.startDate,
      this.endDate,
      this.startTime,
      this.endTime,
      this.reason,
      this.status,
      this.requestDate,
      this.remainingDays = 0,
      this.remainingDaysRaw});

  String get leaveTypeDisplay {
    switch (leaveType) {
      case LeaveType.annual:
        return AppStrings.leaveAnnual;
      case LeaveType.daily:
        return AppStrings.leaveDaily;
      case LeaveType.hourly:
        return AppStrings.leaveHourly;
      default:
        return leaveType;
    }
  }

  factory LeaveRequest.fromJson(Map<String, dynamic> j) => LeaveRequest(
        id: j['id']?.toString(),
        personnelName: j['personnel_name'],
        department: j['department'],
        leaveType: j['leave_type'] ?? '',
        startDate: j['start_date'],
        endDate: j['end_date'],
        startTime: j['start_time'],
        endTime: j['end_time'],
        reason: j['reason'],
        status: j['status'],
        requestDate: j['request_date'],
        remainingDays: _toDouble(j['remaining_days']) ?? 0,
        remainingDaysRaw: _toDouble(j['remaining_days']),
      );

  static double? _toDouble(Object? v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '.'));
  }
}
