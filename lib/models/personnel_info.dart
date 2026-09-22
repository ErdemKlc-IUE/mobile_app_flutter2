import '../constants/app_constants.dart';

class PersonnelInfo {
  final int id;
  final String name;
  final String? department, checkIn, checkOut;
  final String status;
  final bool isPatron;

  /// Sunucudaki is_inside — personel şu an firma içinde mi?
  final bool isInside;

  PersonnelInfo(
      {required this.id,
      required this.name,
      this.department,
      this.checkIn,
      this.checkOut,
      this.status = '',
      this.isPatron = false,
      this.isInside = false});

  String get statusDisplay => PersonnelStatus.display(status);

  factory PersonnelInfo.fromJson(Map<String, dynamic> j) {
    bool asBool(dynamic raw) {
      if (raw is bool) return raw;
      if (raw is num) return raw.toInt() == 1;
      if (raw is String) return raw.toLowerCase() == 'true' || raw == '1';
      return false;
    }

    return PersonnelInfo(
        id: j['id'] ?? 0,
        name: j['name'] ?? '',
        department: j['department'],
        checkIn: j['check_in'],
        checkOut: j['check_out'],
        status: j['status'] ?? '',
        isPatron: asBool(j['is_patron']),
        isInside: asBool(j['is_inside']));
  }
}
