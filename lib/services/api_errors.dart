import 'package:dio/dio.dart';

/// Sunucunun `{ code, message }` gövdesindeki hata kodları.
class ApiErrorCode {
  static const invalidRequest = 'INVALID_MOBILE_REQUEST';
  static const screenDisabled = 'SCREEN_DISABLED';
  static const featureDisabled = 'FEATURE_DISABLED';
  static const duplicateCheckin = 'DUPLICATE_CHECKIN';
  static const pollClosed = 'POLL_CLOSED';
  static const noRecipients = 'NO_RECIPIENTS';
  static const reminderTooSoon = 'REMINDER_TOO_SOON';
  static const pushUnavailable = 'PUSH_UNAVAILABLE';
}

Map<String, dynamic>? apiErrorBody(Object e) {
  if (e is! DioException) return null;
  final d = e.response?.data;
  return d is Map ? Map<String, dynamic>.from(d) : null;
}

/// Hata gövdesindeki `code`; yoksa null.
String? apiErrorCode(Object e) => apiErrorBody(e)?['code']?.toString();

int? apiStatusCode(Object e) =>
    e is DioException ? e.response?.statusCode : null;

/// Uç nokta sunucuda (bu firma için) yok.
bool isFeatureMissing(Object e) => apiStatusCode(e) == 404;

/// Ekran yönetici tarafından kapatılmış (yeni ya da eski tablo düzeni).
bool isScreenDisabled(Object e) {
  final c = apiErrorCode(e);
  return c == ApiErrorCode.screenDisabled || c == ApiErrorCode.featureDisabled;
}
