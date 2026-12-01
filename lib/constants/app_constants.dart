class LeaveType {
  static const String annual = 'yillik';
  static const String daily = 'gunluk';
  static const String hourly = 'saatlik';
  static const String advance = 'avans';
  static const List<String> values = [annual, daily, hourly];
  static const List<String> labels = [
    'Yıllık İzin',
    'Günlük İzin',
    'Saatlik İzin'
  ];
}

class RequestStatus {
  static const String pending = 'pending';
  static const String approved = 'approved';
  static const String rejected = 'rejected';
}

class ApprovalAction {
  static const String approve = 'approve';
  static const String reject = 'reject';
}

class AttendanceStatus {
  static const String normal = 'normal';
  static const String late = 'late';
  static const String early = 'early';
  static const String absent = 'absent';
  static const String leave = 'leave';

  static String display(String status) {
    switch (status) {
      case normal:
        return 'Normal';
      case late:
        return 'Geç';
      case early:
        return 'Erken Çıkış';
      case absent:
        return 'Devamsız';
      case leave:
        return 'İzinli';
      default:
        return status;
    }
  }
}

class PersonnelStatus {
  static const String active = 'active';
  static const String late = 'late';
  static const String early = 'early';
  static const String onLeave = 'on_leave';
  static const String absent = 'absent';
  static const String noRecord = 'no_record';

  static String display(String status) {
    switch (status) {
      case active:
        return 'Aktif';
      case onLeave:
        return 'İzinli';
      case absent:
        return 'Devamsız';
      case late:
        return 'Geç';
      case early:
        return 'Erken Çıkış';
      default:
        return status;
    }
  }
}

class OvertimeType {
  static const String overtime = 'overtime';
  static const String undertime = 'undertime';
}

class CheckInType {
  static const String location = 'location';
  static const String qrScan = 'qr_scan';
}

class RequestType {
  static const String leave = 'leave';
  static const String advance = 'advance';
}

class ModuleType {
  static const String patron = 'patron';
  static const String personel = 'personel';
}

/// Uygulama değerlendirme (rate) pop-up ayarları
class AppReviewConfig {
  /// App Store'daki sayısal uygulama kimliği (ör. '1234567890').
  /// App Store Connect > Uygulama Bilgileri > Apple ID alanından alınır.
  /// Boş bırakılırsa iOS'ta store yönlendirmesi yapılamaz.
  static const String iosAppStoreId = '6771380440';

  /// Play Store paket adı (Android yönlendirmesi için yedek).
  static const String androidPackageName = 'tr.com.onlinepdks.mobile';

  /// Pop-up gösterimleri arasındaki minimum gün sayısı.
  static const int intervalDays = 7;

  /// İlk gösterimde "Kapat" butonunun pasif kalacağı süre (saniye).
  static const int firstShowCloseDelaySeconds = 5;
}

/// Mükerrer giriş-çıkış koruması süreleri
class CheckInGuardConfig {
  /// Başarılı kayıttan sonra hiçbir işleme izin verilmeyen süre
  static const Duration hardCooldown = Duration(seconds: 60);

  /// Aynı QR içeriğinin tekrar okutulamayacağı süre
  static const Duration sameQrWindow = Duration(minutes: 2);

  /// Bu süre içindeki yeni işlem için kullanıcıdan onay istenir
  static const Duration confirmWindow = Duration(minutes: 10);
}
