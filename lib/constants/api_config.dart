class ApiConfig {
  /// Canlı sunucu.
  static const String productionBaseUrl =
      'https://onlinepdks.com.tr/mobile/api/';

  /// Derleme sırasında başka bir sunucuya bağlanmak için:
  ///   flutter run --dart-define=API_BASE_URL=https://test.ornek.com/mobile/api/
  /// Verilmezse canlı sunucu kullanılır. Mağazaya gidecek derlemede verilmemeli.
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static final String baseUrl = _normalize(
      _override.trim().isEmpty ? productionBaseUrl : _override.trim());

  /// Uygulama canlı sunucu dışında bir sunucuya bağlı mı?
  static bool get isTestServer => baseUrl != productionBaseUrl;

  static String get host => Uri.tryParse(baseUrl)?.host ?? baseUrl;

  static String _normalize(String url) => url.endsWith('/') ? url : '$url/';

  /// Tarih parametresi gönderilen uç noktalarda kullanılan biçim
  /// (ör. patron/late-early-report?date=...). Sunucu farklı bir biçim
  /// bekliyorsa yalnızca burası değiştirilir.
  static const String dateParamFormat = 'yyyy-MM-dd';

  /// Varsayılan biçimle kayıt dönmezse denenecek diğer biçimler
  static const List<String> dateParamFallbacks = ['dd.MM.yyyy'];

  // AUTH
  static const String login = 'login';
  static const String resetDevice = 'auth/reset-device';

  // PATRON
  static const String dashboardSummary = 'patron/dashboard-summary';
  static const String personnelList = 'patron/personnel-list';
  static const String departmentList = 'departments';
  static const String pendingLeaveRequests = 'patron/pending-leave-requests';
  static const String pendingAdvanceRequests =
      'patron/pending-advance-requests';
  static const String approveRequest = 'patron/approve-request';
  static const String rejectRequest = 'patron/reject-request';
  static const String lateEarlyReport = 'patron/late-early-report';
  static const String calculateDailyAttendance = 'calculate-daily-attendance';

  // PERSONEL
  static const String dailyReport = 'personel/daily-report';
  static const String weeklyReport = 'personel/weekly-report';
  static const String monthlyOvertime = 'personel/monthly-overtime';
  static const String leaveRequest = 'personel/submit-leave-request';
  static const String leaveHistory = 'personel/leave-history';
  static const String advanceRequest = 'personel/advance-request';
  static const String advanceHistory = 'personel/advance-history';
  static const String checkInOut = 'personel/check-in-out';
  static const String qrCheckInOut = 'personel/qr-check-in-out';

  // v1.6: sunucudan ayarlar ve ekran yetkileri
  static const String personelAppConfig = 'personel/app-config';
  static const String patronAppConfig = 'patron/app-config';
  static const String screenPolicy = 'patron/screen-policy';
  static const String screenPolicyEffective = 'patron/screen-policy/effective';

  // v1.7: cihaz kaydı ve yönetici mesajları
  static const String personelDeviceToken = 'personel/device-token';
  static const String patronDeviceToken = 'patron/device-token';
  static const String personelMessages = 'personel/messages';
  static String personelMessageRead(int id) => 'personel/messages/$id/read';
  static const String messageTemplates = 'patron/message-templates';
  static const String patronMessagesPreview = 'patron/messages/preview';
  static const String patronMessages = 'patron/messages';
  static String patronMessage(int id) => 'patron/messages/$id';

  // v1.8: fazla mesai anketleri
  static const String personelPolls = 'personel/overtime-polls';
  static String personelPollResponse(int id) =>
      'personel/overtime-polls/$id/response';
  static const String patronPolls = 'patron/overtime-polls';
  static const String patronPollsPreview = 'patron/overtime-polls/preview';
  static String patronPoll(int id) => 'patron/overtime-polls/$id';
  static String patronPollRemind(int id) => 'patron/overtime-polls/$id/remind';
  static String patronPollClose(int id) => 'patron/overtime-polls/$id/close';
}
