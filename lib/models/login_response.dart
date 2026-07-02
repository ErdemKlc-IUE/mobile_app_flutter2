class LoginResponse {
  final bool success;
  final String? message;
  final String? token;
  final int personnelId;
  final String? personnelName;
  final bool isPatron;
  final String? department;

  LoginResponse({
    required this.success,
    this.message,
    this.token,
    this.personnelId = -1,
    this.personnelName,
    this.isPatron = false,
    this.department,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) => LoginResponse(
        success: json['success'] ?? false,
        message: json['message'],
        token: json['token'],
        personnelId: _intValue(json['personnel_id']),
        personnelName: json['personnel_name'],
        isPatron: _boolValue(json['is_patron']),
        department: json['department'],
      );

  static int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? -1;
    return -1;
  }

  static bool _boolValue(Object? value) {
    if (value is bool) return value;
    if (value is num) return value.toInt() == 1;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return false;
  }
}
