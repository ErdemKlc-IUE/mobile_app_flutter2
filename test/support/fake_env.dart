// Test ortamı: sahte oturum ve sahte API ile ekranları giriş bilgisi
// olmadan çizmek için.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:online_pdks/constants/app_constants.dart';
import 'package:online_pdks/constants/app_strings.dart';
import 'package:online_pdks/constants/app_theme.dart';
import 'package:online_pdks/main.dart' as app;
import 'package:dio/dio.dart';
import 'package:online_pdks/models/advance_request.dart';
import 'package:online_pdks/models/app_config.dart';
import 'package:online_pdks/models/screen_policy.dart';
import 'package:online_pdks/services/app_config_service.dart';
import 'package:online_pdks/models/api_response.dart';
import 'package:online_pdks/models/approval_request.dart';
import 'package:online_pdks/models/attendance_record.dart';
import 'package:online_pdks/models/dashboard_summary.dart';
import 'package:online_pdks/models/department.dart';
import 'package:online_pdks/models/late_early_record.dart';
import 'package:online_pdks/models/leave_request.dart';
import 'package:online_pdks/models/mobile_message.dart';
import 'package:online_pdks/models/monthly_overtime.dart';
import 'package:online_pdks/services/message_service.dart';
import 'package:online_pdks/models/overtime_poll.dart';
import 'package:online_pdks/services/poll_service.dart';
import 'package:online_pdks/models/personnel_info.dart';
import 'package:online_pdks/services/api_service.dart';
import 'package:online_pdks/services/app_settings.dart';
import 'package:online_pdks/services/check_in_guard.dart';
import 'package:online_pdks/services/device_capabilities.dart';
import 'package:online_pdks/services/session_manager.dart';
import 'package:online_pdks/widgets/app_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeSession extends SessionManager {
  FakeSession({required this.patron});
  final bool patron;

  @override
  bool get isLoggedIn => true;
  @override
  bool get isPatron => patron;
  @override
  String get moduleType => patron ? ModuleType.patron : ModuleType.personel;
  @override
  String get companyCode => 'DEMO';
  @override
  String get token => 'test';
  @override
  int get personnelId => patron ? 43 : 42;
  @override
  String get personnelName => patron ? 'Ayşe Yönetici' : 'Işıl Şahin';
}

final _dmy = DateFormat('dd.MM.yyyy');
String _d(int daysAgo) =>
    _dmy.format(DateTime.now().subtract(Duration(days: daysAgo)));

class FakeApiService extends ApiService {
  FakeApiService(super.session);

  /// null: sunucuda yeni uç noktalar yok (404)
  AppConfig? config = const AppConfig(fromServer: true);

  ScreenPolicy policy = const ScreenPolicy(
    company: {'location_checkin': false},
    departments: {
      2: {'location_checkin': true, 'export_excel': false}
    },
    personnel: {
      101: {'advance_request': false}
    },
  );

  DioException _notFound(String path) => DioException(
      requestOptions: RequestOptions(path: path),
      response:
          Response(requestOptions: RequestOptions(path: path), statusCode: 404),
      type: DioExceptionType.badResponse);

  // ── v1.7: mesajlar ──

  /// Personelin sunucudaki mesajları (yeniden eskiye döndürülür)
  List<PersonnelMessage> messages = [
    PersonnelMessage(
        id: 12,
        title: 'Muhasebeye uğrayın',
        body: 'Lütfen gün içinde muhasebeye uğrayın. Bordro imzası bekleniyor.',
        priority: 'high',
        createdAt: DateTime(2026, 12, 13, 9, 40)),
    PersonnelMessage(
        id: 11,
        title: 'Yılbaşı mesai düzeni hakkında duyuru',
        body: '31 Aralık Perşembe günü mesai 13:00\'te sona erecektir.',
        createdAt: DateTime(2026, 12, 12, 16, 5)),
    PersonnelMessage(
        id: 9,
        title: 'İş güvenliği eğitimi',
        body:
            'Eğitim 15 Aralık Salı 10:00\'da toplantı salonunda yapılacaktır.',
        createdAt: DateTime(2026, 12, 8, 11, 0),
        readAt: DateTime(2026, 12, 8, 12, 30)),
  ];

  /// true: mesaj çağrıları ağ hatası verir
  bool messagesOffline = false;
  final List<int> readCalls = [];
  final List<Map<String, dynamic>> deviceCalls = [];
  final List<Map<String, dynamic>> sentCalls = [];

  DioException _offline(String path) => DioException(
      requestOptions: RequestOptions(path: path),
      type: DioExceptionType.connectionError);

  @override
  Future<List<PersonnelMessage>> getMessages(
      {int? sinceId, int page = 1}) async {
    if (config == null) throw _notFound('personel/messages');
    if (messagesOffline) throw _offline('personel/messages');
    if (page > 1) return [];
    final list = [...messages]..sort((a, b) => b.id.compareTo(a.id));
    return sinceId == null
        ? list
        : (list.where((m) => m.id > sinceId).toList().reversed.toList());
  }

  @override
  Future<void> markMessageRead(int id) async {
    if (messagesOffline) throw _offline('personel/messages/$id/read');
    if (!messages.any((m) => m.id == id)) {
      throw _notFound('personel/messages/$id/read');
    }
    readCalls.add(id);
    messages = [
      for (final m in messages) m.id == id ? m.asRead(DateTime.now()) : m
    ];
  }

  @override
  Future<List<MessageTemplate>> getMessageTemplates() async {
    if (config == null) throw _notFound('patron/message-templates');
    return const [
      MessageTemplate(
          title: 'Muhasebeye uğrayın', body: 'Lütfen muhasebeye uğrayın.'),
      MessageTemplate(
          title: 'İK\'ya uğrayın',
          body: 'Lütfen İnsan Kaynakları\'na uğrayın.'),
      MessageTemplate(
          title: 'Toplantı',
          body: 'Saat 15:00\'te toplantı salonunda buluşalım.'),
    ];
  }

  @override
  Future<AudienceCount> previewMessage(Audience target) async {
    if (config == null) throw _notFound('patron/messages/preview');
    final n = target.all
        ? 128
        : target.departmentIds.length * 12 + target.personnelIds.length;
    return AudienceCount(recipientCount: n, noPushCount: n);
  }

  @override
  Future<AudienceCount> sendMessage(
      {required String title,
      required String body,
      required Audience target,
      String priority = 'normal'}) async {
    sentCalls.add({
      'title': title,
      'body': body,
      'priority': priority,
      'target': target.toJson()
    });
    return previewMessage(target);
  }

  @override
  Future<List<SentMessage>> getSentMessages({int page = 1}) async {
    if (config == null) throw _notFound('patron/messages');
    if (page > 1) return [];
    return [
      SentMessage(
          id: 12,
          title: 'Muhasebeye uğrayın',
          priority: 'high',
          senderType: 'patron',
          createdAt: DateTime(2026, 12, 13, 9, 40),
          recipientCount: 3,
          readCount: 1),
      SentMessage(
          id: 11,
          title: 'Yılbaşı mesai düzeni hakkında duyuru',
          senderType: 'panel',
          createdAt: DateTime(2026, 12, 12, 16, 5),
          recipientCount: 128,
          readCount: 97),
    ];
  }

  @override
  Future<SentMessageDetail> getSentMessage(int id) async =>
      SentMessageDetail.fromJson({
        'message': {
          'id': id,
          'title': 'Muhasebeye uğrayın',
          'body':
              'Lütfen gün içinde muhasebeye uğrayın. Bordro imzası bekleniyor.',
          'priority': 'high',
          'sender_type': 'patron',
          'created_at': '2026-12-13T06:40:00+00:00',
        },
        'recipients': [
          {
            'personnel_id': 101,
            'personnel_name': 'İsmail Çelik',
            'read_at': '2026-12-13T07:02:00+00:00'
          },
          {
            'personnel_id': 102,
            'personnel_name': 'Şule Öztürk',
            'read_at': null
          },
          {
            'personnel_id': 103,
            'personnel_name': 'Çağrı Yıldırım',
            'read_at': null
          },
        ],
      });

  // ── v1.8: fazla mesai anketleri ──

  /// Testlerde "şimdi" (anket tarihleri buna göre kurulur)
  static final pollNow = DateTime(2026, 12, 14, 10, 0);

  /// Personele gönderilmiş anketler
  List<OvertimePoll> polls = [
    OvertimePoll(
        id: 5,
        title: 'Yıl sonu sevkiyatı için fazla mesai',
        date: DateTime(2026, 12, 14),
        startTime: '18:00',
        endTime: '21:00',
        deadlineAt: DateTime(2026, 12, 14, 16, 0),
        quota: 12,
        note: 'Yemek ve servis şirket tarafından karşılanacaktır.'),
    OvertimePoll(
        id: 4,
        title: 'Cumartesi sayım mesaisi',
        date: DateTime(2026, 12, 19),
        startTime: '09:00',
        endTime: '14:00',
        deadlineAt: DateTime(2026, 12, 18, 17, 0),
        answer: 'yes',
        responseNote: 'Servisle geleceğim.',
        answeredAt: DateTime(2026, 12, 13, 11, 20)),
    OvertimePoll(
        id: 2,
        title: 'Kasım ayı sevkiyat mesaisi',
        date: DateTime(2026, 11, 27),
        startTime: '18:00',
        endTime: '20:00',
        deadlineAt: DateTime(2026, 11, 27, 15, 0),
        isOpenOnServer: false,
        answer: 'no'),
  ];
  bool pollsOffline = false;
  final List<(int, String, String)> pollAnswers = [];
  final List<Map<String, dynamic>> pollCreates = [];

  /// true: hatırlatma 503 PUSH_UNAVAILABLE döner (FCM tanımlı değil)
  bool pushUnavailable = true;

  @override
  Future<List<OvertimePoll>> getMyPolls(
      {bool all = false, int page = 1}) async {
    if (config == null) throw _notFound('personel/overtime-polls');
    if (pollsOffline) throw _offline('personel/overtime-polls');
    if (page > 1) return [];
    return all ? [...polls] : polls.where((p) => p.isOpenOnServer).toList();
  }

  @override
  Future<void> answerPoll(int id, String answer, {String note = ''}) async {
    if (pollsOffline) throw _offline('response');
    final p = polls.where((p) => p.id == id).firstOrNull;
    if (p == null) throw _notFound('response');
    if (!p.isOpenOnServer) {
      throw DioException(
          requestOptions: RequestOptions(path: 'response'),
          response: Response(
              requestOptions: RequestOptions(path: 'response'),
              statusCode: 409,
              data: {
                'code': 'POLL_CLOSED',
                'message': 'Anket cevaplamaya kapandı.'
              }),
          type: DioExceptionType.badResponse);
    }
    pollAnswers.add((id, answer, note));
    polls = [
      for (final x in polls)
        x.id == id ? x.answered(answer, note, DateTime.now()) : x
    ];
  }

  @override
  Future<AudienceCount> previewPoll(Audience target) => previewMessage(target);

  @override
  Future<AudienceCount> createPoll(PollDraft draft) async {
    pollCreates.add(draft.toJson());
    return previewMessage(draft.target);
  }

  @override
  Future<List<OvertimePoll>> getPolls(
      {required bool open, int page = 1}) async {
    if (config == null) throw _notFound('patron/overtime-polls');
    if (page > 1) return [];
    return open
        ? [
            OvertimePoll(
                id: 5,
                title: 'Yıl sonu sevkiyatı için fazla mesai',
                date: DateTime(2026, 12, 14),
                startTime: '18:00',
                endTime: '21:00',
                deadlineAt: DateTime(2026, 12, 14, 16, 0),
                quota: 12,
                yesCount: 7,
                noCount: 3,
                unansweredCount: 14),
          ]
        : [
            OvertimePoll(
                id: 2,
                title: 'Kasım ayı sevkiyat mesaisi',
                date: DateTime(2026, 11, 27),
                startTime: '18:00',
                endTime: '20:00',
                deadlineAt: DateTime(2026, 11, 27, 15, 0),
                isOpenOnServer: false,
                yesCount: 9,
                noCount: 4,
                unansweredCount: 2),
          ];
  }

  /// Ayrıntıda dönecek anket açık mı (kapanan anket: gerçekleşen çıkışlar dolu)
  bool pollDetailOpen = true;

  @override
  Future<PollDetail> getPoll(int id) async => PollDetail.fromJson({
        'poll': {
          'id': id,
          'title': 'Yıl sonu sevkiyatı için fazla mesai',
          'date': pollDetailOpen ? '2026-12-14' : '2026-11-27',
          'start_time': '18:00',
          'end_time': '21:00',
          'deadline_at': pollDetailOpen
              ? '2026-12-14T13:00:00+00:00'
              : '2026-11-27T12:00:00+00:00',
          'quota': 3,
          'note': 'Yemek ve servis şirket tarafından karşılanacaktır.',
          'status': pollDetailOpen ? 'open' : 'closed',
        },
        'yes_count': 2,
        'no_count': 1,
        'unanswered_count': 1,
        'recipients': [
          {
            'personnel_id': 101,
            'personnel_name': 'İsmail Çelik',
            'answer': 'yes',
            'note': 'Servisle geleceğim.',
            'answered_at': '2026-12-13T08:20:00+00:00',
            'changed_count': 1,
            'actual_check_out': pollDetailOpen ? null : '2026-11-27T21:04:00',
            'stayed': pollDetailOpen ? null : true,
            'mismatch': null,
          },
          {
            'personnel_id': 102,
            'personnel_name': 'Şule Öztürk',
            'answer': 'yes',
            'note': null,
            'answered_at': '2026-12-13T09:05:00+00:00',
            'changed_count': 0,
            'actual_check_out': pollDetailOpen ? null : '2026-11-27T18:10:00',
            'stayed': pollDetailOpen ? null : false,
            'mismatch': pollDetailOpen ? null : 'yes_left_early',
          },
          {
            'personnel_id': 103,
            'personnel_name': 'Çağrı Yıldırım',
            'answer': 'no',
            'note': 'Çocuğumu okuldan alacağım.',
            'answered_at': '2026-12-13T09:40:00+00:00',
            'changed_count': 0,
          },
          {
            'personnel_id': 104,
            'personnel_name': 'Gökhan Işık',
            'answer': null
          },
        ],
      });

  @override
  Future<AudienceCount> remindPoll(int id) async {
    if (pushUnavailable) {
      throw DioException(
          requestOptions: RequestOptions(path: 'remind'),
          response: Response(
              requestOptions: RequestOptions(path: 'remind'),
              statusCode: 503,
              data: {'code': 'PUSH_UNAVAILABLE'}),
          type: DioExceptionType.badResponse);
    }
    return const AudienceCount(recipientCount: 1, noPushCount: 0);
  }

  @override
  Future<void> closePoll(int id) async {
    pollDetailOpen = false;
  }

  @override
  Future<void> registerDevice(Map<String, dynamic> body) async {
    if (config == null) throw _notFound('device-token');
    deviceCalls.add(body);
  }

  @override
  Future<void> unregisterDevice(String deviceId) async {
    deviceCalls.add({'delete': deviceId});
  }

  @override
  Future<AppConfig> getAppConfig() async =>
      config ?? (throw _notFound('app-config'));

  @override
  Future<ScreenPolicy> getScreenPolicy() async =>
      config == null ? throw _notFound('screen-policy') : policy;

  @override
  Future<EffectivePolicy> getEffectivePolicy(int personnelId) async {
    if (config == null) throw _notFound('screen-policy/effective');
    return EffectivePolicy({
      for (final k in PolicyKeys.all)
        k: policy.resolve(k, PolicyScope.personnel, personnelId,
            departmentId: 2)
    });
  }

  @override
  Future<int> updateScreenPolicy(
          {required PolicyScope scope,
          required int scopeId,
          Map<String, bool> values = const {},
          List<String> resetKeys = const []}) async =>
      3;

  static const _names = [
    'Işıl Şahin',
    'İsmail Çelik',
    'Ömer Faruk Güneş',
    'Şule Yıldırım',
    'Ümit Kaya',
    'Çağla Doğan',
    'Ahmet Yılmaz',
    'Gülşen Öztürk',
    'Mehmet Ali Karagöz',
    'Zeynep Aydın',
  ];
  static const _depts = [
    'Muhasebe',
    'İnsan Kaynakları',
    'Üretim',
    'Bilgi İşlem'
  ];
  static const _st = [
    'active',
    'late',
    'early',
    'on_leave',
    'absent',
    'active'
  ];

  @override
  Future<DashboardSummary> getDashboardSummary({int? departmentId}) async =>
      DashboardSummary(
          activeCount: 112,
          totalCount: 128,
          onLeaveCount: 6,
          absentCount: 4,
          lateCount: 7,
          earlyLeaveCount: 3,
          insideCount: 98,
          departmentName: departmentId == null ? null : _depts[0]);

  @override
  Future<List<Department>> getDepartments() async => [
        for (var i = 0; i < _depts.length; i++)
          Department.fromJson({'id': i + 1, 'name': _depts[i]})
      ];

  @override
  Future<List<PersonnelInfo>> getPersonnelList({int? departmentId}) async => [
        for (var i = 0; i < _names.length; i++)
          PersonnelInfo.fromJson({
            'id': 100 + i,
            'name': _names[i],
            'department': _depts[i % _depts.length],
            'check_in': i % 6 == 4
                ? null
                : '08:${(10 + i * 3).toString().padLeft(2, '0')}',
            'check_out': i % 3 == 0 ? '17:45' : null,
            'status': _st[i % _st.length],
            'is_inside': i % 3 != 0,
          })
      ];

  LeaveRequest _leave(int i, String status) => LeaveRequest.fromJson({
        'id': '261005-00$i',
        'personnel_name': _names[i % _names.length],
        'department': _depts[i % _depts.length],
        'leave_type': ['yillik', 'gunluk', 'saatlik'][i % 3],
        'start_date': _d(-i - 2),
        'end_date': _d(-i - 4),
        'start_time': i % 3 == 2 ? '13:00' : null,
        'end_time': i % 3 == 2 ? '17:00' : null,
        'reason': 'Aile ziyareti için izin talebi',
        'request_date': _d(i),
        'status': status,
        'remaining_days': 9,
      });

  AdvanceRequest _adv(int i, String status) => AdvanceRequest.fromJson({
        'id': '261006-00$i',
        'personnel_name': _names[(i + 3) % _names.length],
        'department': _depts[(i + 1) % _depts.length],
        'amount': 2500 + i * 750,
        'reason': 'Kira ödemesi',
        'request_date': _d(i),
        'status': status,
      });

  @override
  Future<List<LeaveRequest>> getPendingLeaveRequests(
          {String? type, String? status}) async =>
      [for (var i = 0; i < 4; i++) _leave(i, status ?? 'pending')]
          .where((l) => type == null || l.leaveType == type)
          .toList();

  @override
  Future<List<AdvanceRequest>> getPendingAdvanceRequests(
          {String? status}) async =>
      [for (var i = 0; i < 3; i++) _adv(i, status ?? 'pending')];

  @override
  Future<ApiResponse> approveRequest(ApprovalRequest request) async =>
      ApiResponse(success: true);
  @override
  Future<ApiResponse> rejectRequest(ApprovalRequest request) async =>
      ApiResponse(success: true);

  @override
  Future<List<LateEarlyRecord>> getLateEarlyReport({DateTime? date}) async => [
        for (var i = 0; i < 6; i++)
          LateEarlyRecord.fromJson({
            'personnel_name': _names[i],
            'department': _depts[i % _depts.length],
            'scheduled_time': i.isEven ? '08:30' : '17:30',
            'actual_time': i.isEven ? '08:5$i' : '17:0$i',
            'difference_minutes': 20 + i,
            'type': i.isEven ? 'late' : 'early',
            'date': _d(1),
          })
      ];

  AttendanceRecord _att(int daysAgo) => AttendanceRecord.fromJson({
        'date': _d(daysAgo),
        'day_name': DateFormat('EEEE', 'tr_TR')
            .format(DateTime.now().subtract(Duration(days: daysAgo))),
        'check_in': '08:${(5 + daysAgo * 4) % 60}'.padRight(5, '0'),
        'check_out': daysAgo == 0 ? null : '18:1$daysAgo',
        'work_hours': '9.5',
        'overtime_hours': daysAgo.isEven ? '1.5' : '0',
        // Sunucunun gerçek durum metinleri (LogKayit.Durum)
        'status': const [
          'Çıkış Eksik',
          'OK',
          'Eksik Çalışma',
          'DEVAMSIZLIK',
          'YILLIK IZIN',
          'HAFTA TATILI',
          'Manuel Fazla Mesai'
        ][daysAgo % 7],
      });

  @override
  Future<List<AttendanceRecord>> getDailyReport(int personnelId,
          {bool allowCache = true}) async =>
      [_att(0)];

  @override
  Future<List<AttendanceRecord>> getWeeklyReport(int personnelId) async =>
      [for (var i = 0; i < 7; i++) _att(i)];

  @override
  Future<MonthlyOvertime> getMonthlyOvertime(
          int personnelId, String month) async =>
      MonthlyOvertime.fromJson({
        'month': month,
        'total_work_hours': 168.5,
        'total_overtime_hours': 12.5,
        'total_work_days': 21,
        'absent_days': 1,
        'late_count': 3,
        'early_leave_count': 1,
      });

  @override
  Future<List<LeaveRequest>> getLeaveHistory(int personnelId) async => [
        _leave(0, 'approved'),
        _leave(1, 'pending'),
        _leave(2, 'rejected'),
      ];

  @override
  Future<List<AdvanceRequest>> getAdvanceHistory(int personnelId) async =>
      [_adv(0, 'approved'), _adv(1, 'pending')];
}

/// Global servisleri sahte olanlarla kurar.
/// [config]: sunucudan gelecek ayarlar; null ise sunucuda özellik yok (404).
Future<void> setUpFakeApp(
    {required bool patron,
    AppConfig? config = const AppConfig(fromServer: true)}) async {
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('tr_TR', null);
  await initializeDateFormatting('en_US', null);
  app.sessionManager = FakeSession(patron: patron);
  final api = FakeApiService(app.sessionManager)..config = config;
  app.apiService = api;
  final prefs = await SharedPreferences.getInstance();
  app.appConfig = AppConfigService(prefs, app.sessionManager, api);
  await app.appConfig.refresh(force: true);
  app.checkInGuard = CheckInGuard(prefs,
      durations: () => app.appConfig.value.guard,
      serverConfirms: () => app.appConfig.value.fromServer);
  app.messageService = MessageService(prefs, app.sessionManager, api,
      screenAllowed: () => MessageService.allowedBy(app.appConfig.value),
      notifier: (_, __) async {});
  await app.messageService.sync();
  app.pollService = PollService(prefs, app.sessionManager, api,
      screenAllowed: () => PollService.allowedBy(app.appConfig.value),
      notifier: (_, __, ___) async {},
      now: () => FakeApiService.pollNow);
  await app.pollService.sync();
  app.appSettings = await AppSettings.load();
  app.appVersion = '1.8.0';
  app.appBuild = 14;
  DeviceCapabilities.current = const DeviceCapabilities();
  AppStrings.isEnglish = false;
  _mockPlatformChannels();
}

void _mockPlatformChannels() {
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'home_widget',
    'dexterous.com/flutter/local_notifications',
    'plugins.flutter.io/quick_actions_android',
    'plugins.flutter.io/quick_actions',
    'dev.fluttercommunity.plus/connectivity',
    'plugins.flutter.io/local_auth',
    'plugins.flutter.io/local_auth_android',
  ]) {
    m.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
  }
}

/// Testte gerçek yazı tiplerini (Roboto, Material Icons) yükler. Varsayılan
/// test yazı tipi (Ahem) her harfi kare çizdiği için taşmaları abartır.
bool _fontsLoaded = false;
Future<void> loadRealFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  // flutter_tester: <sdk>/bin/cache/artifacts/engine/<platform>/flutter_tester
  final exe = File(Platform.resolvedExecutable).parent;
  var dir = '${exe.parent.parent.path}/material_fonts';
  final root = Platform.environment['FLUTTER_ROOT'];
  if (!Directory(dir).existsSync() && root != null) {
    dir = '$root/bin/cache/artifacts/material_fonts';
  }
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('$dir/$f');
      if (!file.existsSync()) return;
      loader
          .addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
    }
    await loader.load();
  }

  const roboto = ['Roboto-Regular.ttf', 'Roboto-Bold.ttf', 'Roboto-Medium.ttf'];
  await load('Roboto', roboto);
  // Yazı tipi belirtilmeyen metinler testte 'FlutterTest' ailesiyle çizilir;
  // cihazdaki gibi görünmesi için bu aileye de Roboto yüklenir.
  await load('FlutterTest', roboto);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

/// Ekran ölçüsü, yazı ölçeği ve sistem çubuğu payı ile bir test senaryosu.
class Viewport {
  const Viewport(this.name, this.size,
      {this.textScale = 1.0, this.bottomInset = 0, this.topInset = 24});
  final String name;
  final Size size;
  final double textScale;
  final double bottomInset;
  final double topInset;
}

const viewports = [
  Viewport('kucuk', Size(360, 640)),
  Viewport('kucuk-3tus-buyukyazi', Size(360, 640),
      textScale: 1.3, bottomInset: 48),
  Viewport('normal-3tus', Size(412, 915), bottomInset: 48),
  Viewport('normal-buyukyazi', Size(412, 915), textScale: 1.5, bottomInset: 24),
];

/// [screen] widget'ını uygulama temasıyla ve verilen görünüm ayarıyla çizer.
Future<void> pumpScreen(WidgetTester tester, Widget screen,
    {required Viewport vp, required bool dark}) async {
  AppColors.isDark = dark;
  tester.view.physicalSize = vp.size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding =
      FakeViewPadding(top: vp.topInset * 3, bottom: vp.bottomInset * 3);
  tester.view.viewPadding =
      FakeViewPadding(top: vp.topInset * 3, bottom: vp.bottomInset * 3);
  tester.platformDispatcher.textScaleFactorTestValue = vp.textScale;
  final theme = AppTheme.build();
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: AppStrings.locale,
    supportedLocales: const [Locale('tr', 'TR'), Locale('en', 'US')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: theme,
    darkTheme: theme,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    builder: buildAppShell,
    home: screen,
  ));
  // Sahte API anında döner; animasyonlar ve gecikmeli yüklemeler için
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void resetView(WidgetTester tester) {
  tester.view.reset();
  tester.platformDispatcher.clearTextScaleFactorTestValue();
  AppColors.isDark = false;
}
