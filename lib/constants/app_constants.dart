import 'app_strings.dart';

class LeaveType {
  static const String annual = 'yillik';
  static const String daily = 'gunluk';
  static const String hourly = 'saatlik';
  static const String advance = 'avans';
  static const List<String> values = [annual, daily, hourly];
  static List<String> get labels => [
        AppStrings.leaveAnnual,
        AppStrings.leaveDaily,
        AppStrings.leaveHourly,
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

/// Devam kaydı durumu rozetinin rengi
enum StatusTone { success, warning, danger, info, neutral }

/// Giriş-çıkış raporundaki `status` alanı. Sunucu bu alanı veritabanındaki
/// Türkçe durum metniyle gönderir ("OK", "Çıkış Eksik", "DEVAMSIZLIK",
/// "HAFTA TATILI" ...); eski sunucular İngilizce kod gönderir. İkisi de
/// burada tek bir koda indirgenir. Tanınmayan metin olduğu gibi gösterilir.
class AttendanceStatus {
  static const String normal = 'normal';
  static const String late = 'late';
  static const String early = 'early';
  static const String absent = 'absent';
  static const String leave = 'leave';
  static const String missingOut = 'missing_out';
  static const String missingIn = 'missing_in';
  static const String shortWork = 'short_work';
  static const String weekOff = 'week_off';
  static const String holiday = 'holiday';
  static const String annualLeave = 'annual_leave';
  static const String paidLeave = 'paid_leave';
  static const String unpaidLeave = 'unpaid_leave';
  static const String manualIn = 'manual_in';
  static const String manualOut = 'manual_out';
  static const String manualOvertime = 'manual_overtime';

  /// Harf dışındakileri atar, Türkçe harfleri sadeleştirir, küçültür:
  /// "HAFTA TATILI", "Hafta Tatili", "hafta tatılı" -> "haftatatili"
  static String _fold(String s) {
    const map = {
      'İ': 'i', 'I': 'i', 'ı': 'i', 'Ş': 's', 'ş': 's', 'Ğ': 'g', 'ğ': 'g',
      'Ü': 'u', 'ü': 'u', 'Ö': 'o', 'ö': 'o', 'Ç': 'c', 'ç': 'c', //
    };
    final b = StringBuffer();
    for (final ch in s.trim().split('')) {
      final c = map[ch] ?? ch.toLowerCase();
      if (RegExp(r'[a-z0-9]').hasMatch(c)) b.write(c);
    }
    return b.toString();
  }

  static const Map<String, String> _known = {
    'ok': normal,
    'normal': normal,
    'late': late,
    'gec': late,
    'early': early,
    'erkencikis': early,
    'absent': absent,
    'devamsizlik': absent,
    'devamsiz': absent,
    'leave': leave,
    'onleave': leave,
    'izinli': leave,
    'cikiseksik': missingOut,
    'giriseksik': missingIn,
    'eksikcalisma': shortWork,
    'haftatatili': weekOff,
    'resmitatil': holiday,
    'yillikizin': annualLeave,
    'ucretliizin': paidLeave,
    'ucretsizizin': unpaidLeave,
    'manuelgiris': manualIn,
    'manuelcikis': manualOut,
    'manuelfazlamesai': manualOvertime,
  };

  /// Sunucu metnini bilinen bir koda çevirir; tanınmıyorsa null.
  static String? normalize(String status) => _known[_fold(status)];

  /// Gösterilecek bir durum yok mu ("-" ya da boş)
  static bool isEmpty(String status) => _fold(status).isEmpty;

  static String display(String status) {
    switch (normalize(status)) {
      case normal:
        return AppStrings.stNormal;
      case late:
        return AppStrings.stLate;
      case early:
        return AppStrings.stEarly;
      case absent:
        return AppStrings.stAbsent;
      case leave:
        return AppStrings.stLeave;
      case missingOut:
        return AppStrings.stMissingOut;
      case missingIn:
        return AppStrings.stMissingIn;
      case shortWork:
        return AppStrings.stShortWork;
      case weekOff:
        return AppStrings.stWeekOff;
      case holiday:
        return AppStrings.stHoliday;
      case annualLeave:
        return AppStrings.stAnnualLeave;
      case paidLeave:
        return AppStrings.stPaidLeave;
      case unpaidLeave:
        return AppStrings.stUnpaidLeave;
      case manualIn:
        return AppStrings.stManualIn;
      case manualOut:
        return AppStrings.stManualOut;
      case manualOvertime:
        return AppStrings.stManualOvertime;
      default:
        return isEmpty(status) ? '-' : status.trim();
    }
  }

  static StatusTone tone(String status) {
    switch (normalize(status)) {
      case normal:
        return StatusTone.success;
      case late:
      case absent:
        return StatusTone.danger;
      case early:
      case missingOut:
      case missingIn:
      case shortWork:
        return StatusTone.warning;
      case leave:
      case annualLeave:
      case paidLeave:
      case unpaidLeave:
      case manualIn:
      case manualOut:
      case manualOvertime:
        return StatusTone.info;
      default:
        return StatusTone.neutral;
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
        return AppStrings.stActive;
      case onLeave:
        return AppStrings.stLeave;
      case absent:
        return AppStrings.stAbsent;
      case late:
        return AppStrings.stLate;
      case early:
        return AppStrings.stEarly;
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
