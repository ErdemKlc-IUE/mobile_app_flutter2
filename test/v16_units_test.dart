import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:online_pdks/constants/app_constants.dart';
import 'package:online_pdks/constants/app_strings.dart';
import 'package:online_pdks/models/app_config.dart';
import 'package:online_pdks/screens/diagnostics_screen.dart';
import 'package:online_pdks/services/device_capabilities.dart';
import 'package:online_pdks/services/location_service.dart';
import 'package:online_pdks/services/update_service.dart';
import 'package:online_pdks/widgets/background_health_card.dart';

Position _pos(DateTime at, {bool mocked = false}) => Position(
    latitude: 41,
    longitude: 29,
    timestamp: at,
    accuracy: 20,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    isMocked: mocked);

void main() {
  group('devam durumu eşlemesi', () {
    setUp(() => AppStrings.isEnglish = false);

    test('sunucu metinleri koda çevrilir (büyük/küçük harf ve Türkçe harf)',
        () {
      const cases = {
        'OK': AttendanceStatus.normal,
        'Çıkış Eksik': AttendanceStatus.missingOut,
        'Giriş Eksik': AttendanceStatus.missingIn,
        'Eksik Çalışma': AttendanceStatus.shortWork,
        'DEVAMSIZLIK': AttendanceStatus.absent,
        'HAFTA TATILI': AttendanceStatus.weekOff,
        'Hafta Tatili': AttendanceStatus.weekOff,
        'RESMI TATIL': AttendanceStatus.holiday,
        'YILLIK IZIN': AttendanceStatus.annualLeave,
        'ÜCRETLI IZIN': AttendanceStatus.paidLeave,
        'ÜCRETSIZ IZIN': AttendanceStatus.unpaidLeave,
        'Manuel Giriş': AttendanceStatus.manualIn,
        'Manuel Çıkış': AttendanceStatus.manualOut,
        'Manuel Fazla Mesai': AttendanceStatus.manualOvertime,
        // eski sunucu kodları
        'normal': AttendanceStatus.normal,
        'late': AttendanceStatus.late,
        'absent': AttendanceStatus.absent,
        'on_leave': AttendanceStatus.leave,
      };
      cases.forEach((raw, code) =>
          expect(AttendanceStatus.normalize(raw), code, reason: raw));
    });

    test('gösterim ve renk', () {
      expect(AttendanceStatus.display('OK'), 'Normal');
      expect(AttendanceStatus.display('HAFTA TATILI'), 'Hafta Tatili');
      expect(AttendanceStatus.display('ÜCRETSIZ IZIN'), 'Ücretsiz İzin');
      expect(AttendanceStatus.tone('OK'), StatusTone.success);
      expect(AttendanceStatus.tone('DEVAMSIZLIK'), StatusTone.danger);
      expect(AttendanceStatus.tone('Çıkış Eksik'), StatusTone.warning);
      expect(AttendanceStatus.tone('YILLIK IZIN'), StatusTone.info);
      expect(AttendanceStatus.tone('HAFTA TATILI'), StatusTone.neutral);
    });

    test('tanınmayan metin olduğu gibi, boş/tire "-"', () {
      expect(AttendanceStatus.normalize('Görevli'), isNull);
      expect(AttendanceStatus.display(' Görevli '), 'Görevli');
      expect(AttendanceStatus.tone('Görevli'), StatusTone.neutral);
      expect(AttendanceStatus.display('-'), '-');
      expect(AttendanceStatus.display(''), '-');
    });

    test('İngilizce arayüzde çeviri', () {
      AppStrings.isEnglish = true;
      addTearDown(() => AppStrings.isEnglish = false);
      expect(AttendanceStatus.display('RESMI TATIL'), 'Public Holiday');
    });
  });

  group('güncelleme kartı', () {
    const notice = UpdateNotice(latestBuild: 20);
    final now = DateTime(2026, 12, 13, 12);

    test('yalnız daha yeni sürümde gösterilir', () {
      expect(UpdateService.shouldShow(notice, 12, now: now), isTrue);
      expect(UpdateService.shouldShow(notice, 20, now: now), isFalse);
      expect(UpdateService.shouldShow(notice, 25, now: now), isFalse);
      expect(UpdateService.shouldShow(null, 12, now: now), isFalse);
      // derleme numarası okunamadıysa kart gösterilmez
      expect(UpdateService.shouldShow(notice, 0, now: now), isFalse);
    });

    test('kapatılınca aynı sürüm 24 saat gizlenir', () {
      bool show(Duration ago, {int build = 20}) =>
          UpdateService.shouldShow(notice, 12,
              dismissedBuild: build, dismissedAt: now.subtract(ago), now: now);
      expect(show(const Duration(hours: 1)), isFalse);
      expect(show(const Duration(hours: 23, minutes: 59)), isFalse);
      expect(show(const Duration(hours: 24)), isTrue);
      // başka bir sürüm kapatılmıştı: yeni sürüm hemen gösterilir
      expect(show(const Duration(hours: 1), build: 19), isTrue);
      // saat geri alınmış (kapatma gelecekte görünüyor): gizleme sayılmaz
      expect(show(const Duration(hours: -5)), isTrue);
    });

    test('elle kurulumda APK adresi yoksa Güncelle düğmesi yok', () {
      DeviceCapabilities.current =
          const DeviceCapabilities(installer: InstallSource.manual);
      addTearDown(
          () => DeviceCapabilities.current = const DeviceCapabilities());
      expect(UpdateService.canUpdate(notice), isFalse);
      expect(
          UpdateService.canUpdate(const UpdateNotice(
              latestBuild: 20, apkUrl: 'https://example.com/a.apk')),
          isTrue);
      DeviceCapabilities.current =
          const DeviceCapabilities(installer: InstallSource.appGallery);
      expect(UpdateService.canUpdate(notice), isTrue);
    });
  });

  test('cihaz uyumluluğu paylaşım metni', () {
    expect(
        DiagnosticsScreen.report(
            [('Google Play Hizmetleri', 'Yok'), ('Cihaz', 'HUAWEI ELS-NX9')]),
        'OnlinePDKS\nGoogle Play Hizmetleri: Yok\nCihaz: HUAWEI ELS-NX9');
  });

  test('kurulum kaynağı', () {
    expect(
        DeviceCapabilities.sourceOf('com.android.vending'), InstallSource.play);
    expect(DeviceCapabilities.sourceOf('com.huawei.appmarket'),
        InstallSource.appGallery);
    expect(DeviceCapabilities.sourceOf(null), InstallSource.manual);
    expect(DeviceCapabilities.sourceOf('com.google.android.packageinstaller'),
        InstallSource.manual);
  });

  test('son bilinen konum: en fazla 2 dakikalık ve sahte değil', () {
    final now = DateTime(2026, 12, 13, 9);
    bool ok(Duration age, {bool mocked = false}) =>
        LocationService.isUsableFallback(
            _pos(now.subtract(age), mocked: mocked),
            now: now);
    expect(ok(const Duration(seconds: 30)), isTrue);
    expect(ok(const Duration(minutes: 2)), isTrue);
    expect(ok(const Duration(minutes: 2, seconds: 1)), isFalse);
    expect(ok(const Duration(seconds: 30), mocked: true), isFalse);
    expect(ok(const Duration(seconds: -30)), isFalse);
  });

  test('arka plan uyarısı: 24 saatten uzun süredir çalışmadıysa', () {
    final now = DateTime(2026, 12, 13, 9);
    bool stale({bool enabled = true, Duration? last, Duration? first}) =>
        BackgroundHealthCard.isStale(
            enabled: enabled,
            lastRun: last == null ? null : now.subtract(last),
            firstSeen: first == null ? null : now.subtract(first),
            now: now);
    expect(stale(last: const Duration(hours: 2)), isFalse);
    expect(stale(last: const Duration(hours: 25)), isTrue);
    // bildirimler kapalıysa uyarı yok
    expect(stale(enabled: false, last: const Duration(hours: 25)), isFalse);
    // hiç çalışmadı: yeni kurulumda ilk 24 saat beklenir
    expect(stale(first: const Duration(hours: 3)), isFalse);
    expect(stale(first: const Duration(hours: 30)), isTrue);
    expect(stale(), isFalse);
  });
}
