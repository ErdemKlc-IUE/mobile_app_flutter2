/// Sunucudan gelen uygulama ayarları (GET {personel|patron}/app-config).
library;

/// Personel panelinde yönetici tarafından açılıp kapatılabilen ekranlar.
enum ScreenKey {
  qrCheckin('qr_checkin'),
  locationCheckin('location_checkin'),
  attendanceReport('attendance_report'),
  leaveRequest('leave_request'),
  advanceRequest('advance_request'),
  monthlyOvertime('monthly_overtime'),
  messages('messages'),
  overtimePolls('overtime_polls');

  const ScreenKey(this.apiKey);
  final String apiKey;

  static ScreenKey? fromApi(String key) {
    for (final k in values) {
      if (k.apiKey == key) return k;
    }
    return null;
  }
}

/// Ekran yetkilerinde kullanılan tüm anahtarlar (8 ekran + 2 dışa aktarma).
class PolicyKeys {
  static const exportPdf = 'export_pdf';
  static const exportExcel = 'export_excel';
  static final List<String> all = [
    ...ScreenKey.values.map((k) => k.apiKey),
    exportPdf,
    exportExcel,
  ];
}

/// Mükerrer giriş-çıkış koruması süreleri. Süre 0 ise o kural kapalıdır.
class GuardDurations {
  final Duration hardCooldown;
  final Duration sameQrWindow;
  final Duration confirmWindow;

  const GuardDurations({
    this.hardCooldown = const Duration(seconds: 60),
    this.sameQrWindow = const Duration(seconds: 120),
    this.confirmWindow = const Duration(seconds: 600),
  });

  static const defaults = GuardDurations();

  /// Sunucudaki sınırlar: 0–600, 0–3600, 0–86400 sn ve onay ≥ kesin bekleme.
  /// Aralık dışındaki alan tek başına varsayılana döner.
  factory GuardDurations.fromJson(Map<String, dynamic>? j) {
    if (j == null) return defaults;
    int? read(String snake, String camel, int max) {
      final v = _int(j[snake] ?? j[camel]);
      return (v == null || v < 0 || v > max) ? null : v;
    }

    final hard = read('hard_cooldown_sec', 'hardCooldownSec', 600) ??
        defaults.hardCooldown.inSeconds;
    final qr = read('same_qr_window_sec', 'sameQrWindowSec', 3600) ??
        defaults.sameQrWindow.inSeconds;
    var confirm = read('confirm_window_sec', 'confirmWindowSec', 86400) ??
        defaults.confirmWindow.inSeconds;
    if (confirm < hard) confirm = hard;
    return GuardDurations(
      hardCooldown: Duration(seconds: hard),
      sameQrWindow: Duration(seconds: qr),
      confirmWindow: Duration(seconds: confirm),
    );
  }

  Map<String, dynamic> toJson() => {
        'hard_cooldown_sec': hardCooldown.inSeconds,
        'same_qr_window_sec': sameQrWindow.inSeconds,
        'confirm_window_sec': confirmWindow.inSeconds,
      };
}

/// "Yeni sürüm var" bilgisi. Zorunlu güncelleme yoktur; yalnız kart gösterilir.
class UpdateNotice {
  final int latestBuild;
  final String? message;

  /// Yalnız https adresleri kabul edilir.
  final String? apkUrl;

  const UpdateNotice({required this.latestBuild, this.message, this.apkUrl});

  static UpdateNotice? fromJson(Map<String, dynamic>? j) {
    if (j == null) return null;
    final build = _int(j['latest_build'] ?? j['latestBuild']);
    if (build == null || build <= 0) return null;
    final msg = j['message']?.toString().trim();
    final raw = (j['apk_url'] ?? j['apkUrl'])?.toString().trim();
    final uri = raw == null ? null : Uri.tryParse(raw);
    final safe = uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? raw
        : null;
    return UpdateNotice(
        latestBuild: build,
        message: (msg == null || msg.isEmpty) ? null : msg,
        apkUrl: safe);
  }

  Map<String, dynamic> toJson() =>
      {'latest_build': latestBuild, 'message': message, 'apk_url': apkUrl};
}

class AppConfig {
  final int version;
  final UpdateNotice? update;

  /// Kapalı ekranlar false; listede olmayan ekran açık sayılır.
  final Map<ScreenKey, bool> screens;
  final bool exportPdf;
  final bool exportExcel;
  final GuardDurations guard;

  /// true: ayarlar sunucudan (ya da sunucudan alınmış önbellekten) geldi.
  /// false: sunucuda bu özellik yok; yerleşik varsayılanlar kullanılıyor.
  final bool fromServer;

  const AppConfig({
    this.version = 0,
    this.update,
    this.screens = const {},
    this.exportPdf = true,
    this.exportExcel = true,
    this.guard = GuardDurations.defaults,
    this.fromServer = false,
  });

  static const defaults = AppConfig();

  bool isScreenAllowed(ScreenKey key) => screens[key] ?? true;

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    final screens = <ScreenKey, bool>{};
    final rawScreens = j['screens'];
    if (rawScreens is Map) {
      rawScreens.forEach((k, v) {
        final key = ScreenKey.fromApi(k.toString());
        if (key != null && v is bool) screens[key] = v;
      });
    }
    final export = _map(j['export']);
    return AppConfig(
      version: _int(j['config_version'] ?? j['configVersion']) ?? 0,
      update: UpdateNotice.fromJson(_map(j['update'])),
      screens: screens,
      exportPdf: export?['pdf'] is bool ? export!['pdf'] as bool : true,
      exportExcel: export?['excel'] is bool ? export!['excel'] as bool : true,
      guard: GuardDurations.fromJson(
          _map(j['checkin_guard'] ?? j['checkinGuard'])),
      fromServer: true,
    );
  }

  Map<String, dynamic> toJson() => {
        'config_version': version,
        if (update != null) 'update': update!.toJson(),
        'screens': {for (final e in screens.entries) e.key.apiKey: e.value},
        'export': {'pdf': exportPdf, 'excel': exportExcel},
        'checkin_guard': guard.toJson(),
      };
}

int? _int(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

Map<String, dynamic>? _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;
