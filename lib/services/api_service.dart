import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../constants/api_config.dart';
import '../constants/app_strings.dart';
import '../models/login_request.dart';
import '../models/login_response.dart';
import '../models/api_response.dart';
import '../models/dashboard_summary.dart';
import '../models/department.dart';
import '../models/personnel_info.dart';
import '../models/attendance_record.dart';
import '../models/leave_request.dart';
import '../models/leave_submit_request.dart';
import '../models/advance_request.dart';
import '../models/advance_submit_request.dart';
import '../models/app_config.dart';
import '../models/mobile_message.dart';
import '../models/overtime_poll.dart';
import '../models/approval_request.dart';
import '../models/check_in_out_request.dart';
import '../models/check_in_out_response.dart';
import '../models/late_early_record.dart';
import '../models/monthly_overtime.dart';
import '../models/reset_device_request.dart';
import '../models/screen_policy.dart';
import 'api_errors.dart';
import 'api_cache.dart';
import 'session_manager.dart';

/// Kullanıcı dostu API hata sınıfı
class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Herhangi bir hatadan ekranda gösterilecek Türkçe mesaj üretir.
String apiErrorMessage(Object e) {
  if (e is ApiException) return e.message;
  if (e is DioException) {
    final err = e.error;
    if (err is String && err.isNotEmpty) return err;
    final data = e.response?.data;
    if (data is Map && data['message'] is String) return data['message'];
    return AppStrings.errorLoadFailed;
  }
  return AppStrings.errorGeneric;
}

/// Hata, internet olmadığı için isteğin hiç gönderilmemesinden mi kaynaklanıyor?
bool isOfflineError(Object e) =>
    e is DioException && e.requestOptions.extra['offline'] == true;

class ApiService {
  late Dio _dio;
  final SessionManager _session;

  /// 401 oturum süresi dolduğunda çağrılacak callback
  VoidCallback? onSessionExpired;

  /// Sunucu bir ekranın yönetici tarafından kapatıldığını bildirdiğinde
  /// (403 SCREEN_DISABLED) çağrılır; ayarların yenilenmesi için.
  VoidCallback? onScreenDisabled;

  ApiService(this._session) {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // Auth interceptor + bağlantı kontrolü
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // İnternet bağlantısı kontrolü
        final connectivity = await Connectivity().checkConnectivity();
        if (connectivity.contains(ConnectivityResult.none)) {
          options.extra['offline'] = true;
          return handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              error: AppStrings.errorNoInternet,
            ),
          );
        }

        final token = _session.token;
        if (token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        final company = _session.companyCode;
        if (company.isNotEmpty) {
          options.headers['X-Company-Code'] = company;
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) {
          onSessionExpired?.call();
        }
        if (isScreenDisabled(error)) onScreenDisabled?.call();
        // Dio hatasını kullanıcı dostu mesaja çevir
        final friendlyError = DioException(
          requestOptions: error.requestOptions,
          response: error.response,
          type: error.type,
          error: error.requestOptions.extra['offline'] == true
              ? AppStrings.errorNoInternetLong
              : _friendlyErrorMessage(error),
        );
        return handler.next(friendlyError);
      },
    ));
  }

  /// Dio hatasını kullanıcı dostu Türkçe mesaja çevirir
  String _friendlyErrorMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AppStrings.errorTimeout;
      case DioExceptionType.connectionError:
        return AppStrings.errorConnectionLong;
      case DioExceptionType.badResponse:
        // Yeni uç noktalar { code, message } gövdesi döner
        final body = apiErrorBody(error);
        final apiCode = body?['code']?.toString();
        if (apiCode != null) {
          final known = AppStrings.apiCodeMessage(apiCode);
          if (known != null) return known;
          final msg = body?['message'];
          if (msg is String && msg.trim().isNotEmpty) return msg;
        }
        final code = error.response?.statusCode ?? 0;
        if (code == 401) return AppStrings.errorSessionExpired;
        if (code == 403) return AppStrings.errorForbidden;
        if (code == 404) return AppStrings.errorNotFound;
        if (code >= 500) {
          return AppStrings.errorServerLong;
        }
        return AppStrings.errorHttp(code);
      case DioExceptionType.cancel:
        return AppStrings.errorCancelled;
      default:
        return AppStrings.errorGeneric;
    }
  }

  Map<String, dynamic>? _query(Map<String, Object?> params) {
    final query = <String, dynamic>{};
    params.forEach((key, value) {
      if (value != null) query[key] = value;
    });
    return query.isEmpty ? null : query;
  }

  Map<String, dynamic> _readMap(Object? data) {
    final raw = data is Map && data['data'] is Map ? data['data'] : data;
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    throw ApiException(AppStrings.errorBadResponse);
  }

  List<Map<String, dynamic>> _readList(Object? data) {
    final raw = data is Map && data['data'] is List ? data['data'] : data;
    if (raw is! List) {
      throw ApiException(AppStrings.errorBadList);
    }
    return raw.map((item) {
      if (item is Map) return Map<String, dynamic>.from(item);
      throw ApiException(AppStrings.errorBadListItem);
    }).toList();
  }

  /// GET isteği; başarılı yanıtı önbelleğe yazar. Bağlantı yoksa veya yanıt
  /// gelmezse önbellekteki son veriyi döndürür ve [ApiCache.offlineDataTime]'ı ayarlar.
  Future<_CachedResponse> _get(String path,
      {Map<String, dynamic>? queryParameters, bool allowCache = true}) async {
    final key =
        '${_session.companyCode}|${_session.personnelId}|$path|${jsonEncode(queryParameters ?? const {})}';
    try {
      final r = await _dio.get(path, queryParameters: queryParameters);
      ApiCache.put(key, r.data);
      ApiCache.offlineDataTime.value = null;
      return _CachedResponse(r.data);
    } on DioException catch (e) {
      if (allowCache && e.response == null) {
        final c = await ApiCache.get(key);
        if (c != null) {
          ApiCache.offlineDataTime.value = c.$2;
          return _CachedResponse(c.$1);
        }
      }
      rethrow;
    }
  }

  // ══════════ AUTH ══════════

  Future<LoginResponse> login(LoginRequest request) async {
    final resp = await _dio.post(ApiConfig.login, data: request.toJson());
    return LoginResponse.fromJson(_readMap(resp.data));
  }

  Future<ApiResponse> resetDevice(ResetDeviceRequest request) async {
    final resp = await _dio.post(ApiConfig.resetDevice, data: request.toJson());
    return ApiResponse.fromJson(_readMap(resp.data));
  }

  // ══════════ PATRON ══════════

  Future<DashboardSummary> getDashboardSummary({int? departmentId}) async {
    final resp = await _get(ApiConfig.dashboardSummary,
        queryParameters: _query({'department_id': departmentId}));
    return DashboardSummary.fromJson(_readMap(resp.data));
  }

  Future<List<PersonnelInfo>> getPersonnelList({int? departmentId}) async {
    final resp = await _get(ApiConfig.personnelList,
        queryParameters: _query({'department_id': departmentId}));
    return _readList(resp.data).map(PersonnelInfo.fromJson).toList();
  }

  Future<List<Department>> getDepartments() async {
    final resp = await _get(ApiConfig.departmentList);
    return _readList(resp.data).map(Department.fromJson).toList();
  }

  Future<List<LeaveRequest>> getPendingLeaveRequests(
      {String? type, String? status}) async {
    final resp = await _get(ApiConfig.pendingLeaveRequests,
        queryParameters: _query({'type': type, 'status': status}));
    return _readList(resp.data).map(LeaveRequest.fromJson).toList();
  }

  Future<List<AdvanceRequest>> getPendingAdvanceRequests(
      {String? status}) async {
    final resp = await _get(ApiConfig.pendingAdvanceRequests,
        queryParameters: _query({'status': status}));
    return _readList(resp.data).map(AdvanceRequest.fromJson).toList();
  }

  Future<ApiResponse> approveRequest(ApprovalRequest request) async {
    final resp =
        await _dio.post(ApiConfig.approveRequest, data: request.toJson());
    return ApiResponse.fromJson(_readMap(resp.data));
  }

  Future<ApiResponse> rejectRequest(ApprovalRequest request) async {
    final resp =
        await _dio.post(ApiConfig.rejectRequest, data: request.toJson());
    return ApiResponse.fromJson(_readMap(resp.data));
  }

  /// Geç/erken raporu. [date] verilmezse sunucunun varsayılan günü (dün).
  ///
  /// Sunucunun beklediği tarih biçimi belgelenmediği için iki biçim denenir:
  /// önce bilinen/varsayılan biçim, sonuç boşsa diğeri. Kayıt dönen biçim
  /// cihazda saklanır ve sonraki isteklerde yalnızca o kullanılır.
  Future<List<LateEarlyRecord>> getLateEarlyReport({DateTime? date}) async {
    if (date == null) {
      final resp = await _get(ApiConfig.lateEarlyReport);
      return _readList(resp.data).map(LateEarlyRecord.fromJson).toList();
    }
    final prefs = await SharedPreferences.getInstance();
    final learned = prefs.getString(_kLateEarlyDateFormat);
    final formats = learned != null
        ? [learned]
        : [ApiConfig.dateParamFormat, ...ApiConfig.dateParamFallbacks];
    List<LateEarlyRecord> last = [];
    for (final f in formats) {
      final resp = await _get(ApiConfig.lateEarlyReport,
          queryParameters: {'date': DateFormat(f).format(date)});
      last = _readList(resp.data).map(LateEarlyRecord.fromJson).toList();
      if (last.isNotEmpty) {
        if (learned == null) await prefs.setString(_kLateEarlyDateFormat, f);
        return last;
      }
    }
    return last;
  }

  static const _kLateEarlyDateFormat = 'api_late_early_date_format';

  Future<ApiResponse> calculateDailyAttendance(
      {DateTime? startDate, DateTime? endDate, int? personnelId}) async {
    final params = <String, dynamic>{};
    if (startDate != null) {
      params['baslangicTarihi'] = startDate.toIso8601String();
    }
    if (endDate != null) params['bitisTarihi'] = endDate.toIso8601String();
    if (personnelId != null) params['personelId'] = personnelId;
    final resp = await _dio.post(ApiConfig.calculateDailyAttendance,
        queryParameters: params);
    return ApiResponse.fromJson(_readMap(resp.data));
  }

  // ══════════ AYARLAR VE EKRAN YETKİLERİ (v1.6) ══════════

  /// Uygulama ayarları. Uç nokta yoksa 404 (DioException) fırlatır.
  Future<AppConfig> getAppConfig() async {
    final resp = _session.isPatron
        ? await _dio.get(ApiConfig.patronAppConfig)
        : await _dio.get(ApiConfig.personelAppConfig,
            queryParameters: {'personnel_id': _session.personnelId});
    return AppConfig.fromJson(_readMap(resp.data));
  }

  Future<ScreenPolicy> getScreenPolicy() async {
    final resp = await _dio.get(ApiConfig.screenPolicy);
    return ScreenPolicy.fromJson(_readMap(resp.data));
  }

  Future<EffectivePolicy> getEffectivePolicy(int personnelId) async {
    final resp = await _dio.get(ApiConfig.screenPolicyEffective,
        queryParameters: {'personnel_id': personnelId});
    return EffectivePolicy.fromJson(_readMap(resp.data));
  }

  /// [values]: bu kapsamda açıkça ayarlanacak anahtarlar;
  /// [resetKeys]: bu kapsamdaki kaydı silinip üst kapsama bırakılacaklar.
  /// Etkilenen personel sayısını döndürür.
  Future<int> updateScreenPolicy({
    required PolicyScope scope,
    required int scopeId,
    Map<String, bool> values = const {},
    List<String> resetKeys = const [],
  }) async {
    final resp = await _dio.put(ApiConfig.screenPolicy, data: {
      'scope': scope.apiValue,
      'scope_id': scope == PolicyScope.company ? 0 : scopeId,
      if (values.isNotEmpty) 'values': values,
      if (resetKeys.isNotEmpty) 'reset_keys': resetKeys,
    });
    final n = _readMap(resp.data)['affected_personnel_count'];
    return n is num ? n.toInt() : 0;
  }

  // ══════════ v1.7: CİHAZ KAYDI VE MESAJLAR ══════════

  /// Cihazı sunucuya kaydeder (web panelindeki cihaz listesi için).
  Future<void> registerDevice(Map<String, dynamic> body) async {
    await _dio.post(
        _session.isPatron
            ? ApiConfig.patronDeviceToken
            : ApiConfig.personelDeviceToken,
        data: body);
  }

  Future<void> unregisterDevice(String deviceId) async {
    await _dio.delete(
        _session.isPatron
            ? ApiConfig.patronDeviceToken
            : ApiConfig.personelDeviceToken,
        queryParameters: {'device_id': deviceId});
  }

  /// Personelin mesajları. [sinceId] verilirse yalnız daha yeni mesajlar
  /// (eskiden yeniye); verilmezse yeniden eskiye, sayfa başı 50.
  Future<List<PersonnelMessage>> getMessages(
      {int? sinceId, int page = 1}) async {
    final resp = await _dio.get(ApiConfig.personelMessages, queryParameters: {
      if (sinceId != null) 'since_id': sinceId,
      'page': page,
    });
    return PersonnelMessage.listFromJson(resp.data);
  }

  Future<void> markMessageRead(int id) async {
    await _dio.post(ApiConfig.personelMessageRead(id));
  }

  Future<List<MessageTemplate>> getMessageTemplates() async {
    final resp = await _dio.get(ApiConfig.messageTemplates);
    return MessageTemplate.listFromJson(resp.data);
  }

  Future<AudienceCount> previewMessage(Audience target) async {
    final resp =
        await _dio.post(ApiConfig.patronMessagesPreview, data: target.toJson());
    return AudienceCount.fromJson(_readMap(resp.data));
  }

  Future<AudienceCount> sendMessage({
    required String title,
    required String body,
    required Audience target,
    String priority = MessagePriority.normal,
  }) async {
    final resp = await _dio.post(ApiConfig.patronMessages, data: {
      'title': title,
      'body': body,
      'priority': priority,
      'target': target.toJson(),
    });
    return AudienceCount.fromJson(_readMap(resp.data));
  }

  Future<List<SentMessage>> getSentMessages({int page = 1}) async {
    final resp = await _dio
        .get(ApiConfig.patronMessages, queryParameters: {'page': page});
    return SentMessage.listFromJson(resp.data);
  }

  Future<SentMessageDetail> getSentMessage(int id) async {
    final resp = await _dio.get(ApiConfig.patronMessage(id));
    return SentMessageDetail.fromJson(_readMap(resp.data));
  }

  // ══════════ v1.8: FAZLA MESAİ ANKETLERİ ══════════

  /// Personelin anketleri. [all] false ise yalnız cevaplanabilir olanlar.
  Future<List<OvertimePoll>> getMyPolls(
      {bool all = false, int page = 1}) async {
    final resp = await _dio.get(ApiConfig.personelPolls,
        queryParameters: {'status': all ? 'all' : 'open', 'page': page});
    return OvertimePoll.listFromJson(resp.data);
  }

  Future<void> answerPoll(int id, String answer, {String note = ''}) async {
    await _dio.post(ApiConfig.personelPollResponse(id), data: {
      'answer': answer,
      if (note.trim().isNotEmpty) 'note': note.trim(),
    });
  }

  Future<AudienceCount> previewPoll(Audience target) async {
    final resp =
        await _dio.post(ApiConfig.patronPollsPreview, data: target.toJson());
    return AudienceCount.fromJson(_readMap(resp.data));
  }

  Future<AudienceCount> createPoll(PollDraft draft) async {
    final resp = await _dio.post(ApiConfig.patronPolls, data: draft.toJson());
    return AudienceCount.fromJson(_readMap(resp.data));
  }

  /// [open]: true açık, false kapanan anketler
  Future<List<OvertimePoll>> getPolls(
      {required bool open, int page = 1}) async {
    final resp = await _dio.get(ApiConfig.patronPolls,
        queryParameters: {'status': open ? 'open' : 'closed', 'page': page});
    return OvertimePoll.listFromJson(resp.data);
  }

  Future<PollDetail> getPoll(int id) async {
    final resp = await _dio.get(ApiConfig.patronPoll(id));
    return PollDetail.fromJson(_readMap(resp.data));
  }

  /// Yanıtsızlara hatırlatma. Sunucuda anlık bildirim tanımlı değilse
  /// 503 `PUSH_UNAVAILABLE`, beş dakika dolmadıysa 429 döner.
  Future<AudienceCount> remindPoll(int id) async {
    final resp = await _dio.post(ApiConfig.patronPollRemind(id));
    return AudienceCount.fromJson(_readMap(resp.data));
  }

  Future<void> closePoll(int id) async {
    await _dio.post(ApiConfig.patronPollClose(id));
  }

  // ══════════ PERSONEL ══════════

  /// [allowCache]: false ise bağlantı yokken önbellek kullanılmaz (kayıt doğrulama)
  Future<List<AttendanceRecord>> getDailyReport(int personnelId,
      {bool allowCache = true}) async {
    final resp = await _get(ApiConfig.dailyReport,
        queryParameters: {'personnel_id': personnelId}, allowCache: allowCache);
    return _readList(resp.data).map(AttendanceRecord.fromJson).toList();
  }

  Future<List<AttendanceRecord>> getWeeklyReport(int personnelId) async {
    final resp = await _get(ApiConfig.weeklyReport,
        queryParameters: {'personnel_id': personnelId});
    return _readList(resp.data).map(AttendanceRecord.fromJson).toList();
  }

  Future<MonthlyOvertime> getMonthlyOvertime(
      int personnelId, String month) async {
    final resp = await _get(ApiConfig.monthlyOvertime,
        queryParameters: {'personnel_id': personnelId, 'month': month});
    return MonthlyOvertime.fromJson(_readMap(resp.data));
  }

  Future<ApiResponse> submitLeaveRequest(LeaveSubmitRequest request) async {
    final resp =
        await _dio.post(ApiConfig.leaveRequest, data: request.toJson());
    return ApiResponse.fromJson(_readMap(resp.data));
  }

  Future<List<LeaveRequest>> getLeaveHistory(int personnelId) async {
    final resp = await _get(ApiConfig.leaveHistory,
        queryParameters: {'personnel_id': personnelId});
    return _readList(resp.data).map(LeaveRequest.fromJson).toList();
  }

  Future<ApiResponse> submitAdvanceRequest(AdvanceSubmitRequest request) async {
    final resp =
        await _dio.post(ApiConfig.advanceRequest, data: request.toJson());
    return ApiResponse.fromJson(_readMap(resp.data));
  }

  Future<List<AdvanceRequest>> getAdvanceHistory(int personnelId) async {
    final resp = await _get(ApiConfig.advanceHistory,
        queryParameters: {'personnel_id': personnelId});
    return _readList(resp.data).map(AdvanceRequest.fromJson).toList();
  }

  Future<CheckInOutResponse> checkInOut(CheckInOutRequest request) async {
    final resp = await _dio.post(ApiConfig.checkInOut, data: request.toJson());
    return CheckInOutResponse.fromJson(_readMap(resp.data));
  }

  Future<CheckInOutResponse> qrCheckInOut(CheckInOutRequest request) async {
    final resp =
        await _dio.post(ApiConfig.qrCheckInOut, data: request.toJson());
    return CheckInOutResponse.fromJson(_readMap(resp.data));
  }
}

class _CachedResponse {
  final Object? data;
  _CachedResponse(this.data);
}
