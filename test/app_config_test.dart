import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/models/app_config.dart';
import 'package:online_pdks/models/screen_policy.dart';
import 'package:online_pdks/services/app_config_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_env.dart';

void main() {
  group('AppConfig.fromJson', () {
    test('sunucu yanıtı ayrıştırılır', () {
      final c = AppConfig.fromJson({
        'config_version': 7,
        'update': {
          'latest_build': 14,
          'message': 'Yeni sürüm',
          'apk_url': 'https://ornek.com.tr/app.apk'
        },
        'screens': {
          'qr_checkin': true,
          'location_checkin': false,
          'bilinmeyen_ekran': false,
        },
        'export': {'pdf': true, 'excel': false},
        'checkin_guard': {
          'hard_cooldown_sec': 30,
          'same_qr_window_sec': 0,
          'confirm_window_sec': 300
        }
      });
      expect(c.fromServer, isTrue);
      expect(c.version, 7);
      expect(c.update!.latestBuild, 14);
      expect(c.update!.apkUrl, 'https://ornek.com.tr/app.apk');
      expect(c.isScreenAllowed(ScreenKey.qrCheckin), isTrue);
      expect(c.isScreenAllowed(ScreenKey.locationCheckin), isFalse);
      // Listede olmayan ekran açık sayılır
      expect(c.isScreenAllowed(ScreenKey.messages), isTrue);
      expect(c.exportPdf, isTrue);
      expect(c.exportExcel, isFalse);
      expect(c.guard.hardCooldown, const Duration(seconds: 30));
      expect(c.guard.sameQrWindow, Duration.zero);
      expect(c.guard.confirmWindow, const Duration(seconds: 300));
    });

    test('patron yanıtı: screens ve update yok', () {
      final c = AppConfig.fromJson({
        'config_version': 3,
        'export': {'pdf': false, 'excel': true},
        'checkin_guard': {}
      });
      expect(c.update, isNull);
      expect(c.screens, isEmpty);
      expect(c.exportPdf, isFalse);
      expect(c.guard.hardCooldown, GuardDurations.defaults.hardCooldown);
    });

    test('aralık dışı süreler varsayılana döner, onay ≥ kesin bekleme', () {
      final g = GuardDurations.fromJson({
        'hard_cooldown_sec': 9999,
        'same_qr_window_sec': -5,
        'confirm_window_sec': 10,
      });
      expect(g.hardCooldown, const Duration(seconds: 60));
      expect(g.sameQrWindow, const Duration(seconds: 120));
      expect(g.confirmWindow, const Duration(seconds: 60));
    });

    test('camelCase yazım da okunur', () {
      final c = AppConfig.fromJson({
        'configVersion': 2,
        'checkinGuard': {'hardCooldownSec': 15}
      });
      expect(c.version, 2);
      expect(c.guard.hardCooldown, const Duration(seconds: 15));
    });

    test('apk_url yalnız https ise kabul edilir', () {
      UpdateNotice? u(String url) =>
          UpdateNotice.fromJson({'latest_build': 5, 'apk_url': url});
      expect(u('https://a.com/x.apk')!.apkUrl, isNotNull);
      expect(u('http://a.com/x.apk')!.apkUrl, isNull);
      expect(u('javascript:alert(1)')!.apkUrl, isNull);
      expect(u('intent://x')!.apkUrl, isNull);
      expect(UpdateNotice.fromJson({'latest_build': 0}), isNull);
    });

    test('toJson → fromJson aynı değerleri verir', () {
      final c = AppConfig.fromJson({
        'config_version': 9,
        'update': {'latest_build': 20, 'apk_url': 'https://a.com/b.apk'},
        'screens': {'leave_request': false},
        'export': {'pdf': false, 'excel': false},
        'checkin_guard': {'hard_cooldown_sec': 5, 'confirm_window_sec': 50}
      });
      final d = AppConfig.fromJson(c.toJson());
      expect(d.version, 9);
      expect(d.update!.latestBuild, 20);
      expect(d.isScreenAllowed(ScreenKey.leaveRequest), isFalse);
      expect(d.exportPdf, isFalse);
      expect(d.guard.confirmWindow, const Duration(seconds: 50));
    });
  });

  group('AppConfigService', () {
    late FakeSession session;
    late FakeApiService api;
    late SharedPreferences prefs;
    late DateTime now;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      session = FakeSession(patron: false);
      api = FakeApiService(session);
      now = DateTime(2026, 12, 13, 10);
    });

    AppConfigService make() =>
        AppConfigService(prefs, session, api, now: () => now);

    test('sunucudan alır, önbelleğe yazar, yeni örnek önbellekten okur',
        () async {
      api.config = const AppConfig(
          fromServer: true, version: 4, screens: {ScreenKey.qrCheckin: false});
      final s = make();
      expect(s.value.fromServer, isFalse);
      await s.refresh();
      expect(s.value.version, 4);
      expect(s.value.isScreenAllowed(ScreenKey.qrCheckin), isFalse);

      final s2 = make()..loadCached();
      expect(s2.value.version, 4);
      expect(s2.value.isScreenAllowed(ScreenKey.qrCheckin), isFalse);
    });

    test('5 dakika içinde tekrar istemez; force ile ister', () async {
      final s = make();
      api.config = const AppConfig(fromServer: true, version: 1);
      await s.refresh();
      api.config = const AppConfig(fromServer: true, version: 2);
      now = now.add(const Duration(minutes: 2));
      await s.refresh();
      expect(s.value.version, 1);
      await s.refresh(force: true);
      expect(s.value.version, 2);
      api.config = const AppConfig(fromServer: true, version: 3);
      now = now.add(const Duration(minutes: 6));
      await s.refresh();
      expect(s.value.version, 3);
    });

    test('uç nokta yoksa (404) varsayılana döner ve önbelleği siler', () async {
      final s = make();
      api.config = const AppConfig(fromServer: true, version: 1);
      await s.refresh();
      api.config = null;
      await s.refresh(force: true);
      expect(s.value.fromServer, isFalse);
      expect((make()..loadCached()).value.fromServer, isFalse);
    });

    test('clear önbelleği siler', () async {
      final s = make();
      await s.refresh();
      await s.clear();
      expect(s.value.fromServer, isFalse);
      expect((make()..loadCached()).value.fromServer, isFalse);
    });
  });

  group('ScreenPolicy', () {
    final p = ScreenPolicy.fromJson({
      'company': {'location_checkin': false, 'export_excel': false},
      'departments': {
        '2': {'location_checkin': true}
      },
      'personnel': {
        '42': {'export_excel': true, 'qr_checkin': false}
      },
    });

    test('öncelik: kişi > departman > şirket > varsayılan', () {
      PolicyValue v(String k) =>
          p.resolve(k, PolicyScope.personnel, 42, departmentId: 2);
      expect(v('qr_checkin').allowed, isFalse);
      expect(v('qr_checkin').source, 'personnel');
      expect(v('location_checkin').allowed, isTrue);
      expect(v('location_checkin').source, 'department');
      expect(v('export_excel').allowed, isTrue);
      expect(v('export_excel').source, 'personnel');
      expect(v('leave_request').allowed, isTrue);
      expect(v('leave_request').source, 'default');
    });

    test('başka departmandaki kişi şirket ayarını alır', () {
      final v = p.resolve('location_checkin', PolicyScope.personnel, 50,
          departmentId: 3);
      expect(v.allowed, isFalse);
      expect(v.source, 'company');
    });

    test('devralınan değer kapsamın kendi kaydını saymaz', () {
      expect(
          p
              .inherited('export_excel', PolicyScope.personnel, departmentId: 2)
              .allowed,
          isFalse);
      expect(p.inherited('location_checkin', PolicyScope.company).source,
          'default');
      expect(p.inherited('location_checkin', PolicyScope.department).source,
          'company');
    });

    test('etkin yetki yanıtı', () {
      final e = EffectivePolicy.fromJson({
        'values': {'qr_checkin': false, 'messages': true},
        'sources': {'qr_checkin': 'department', 'messages': 'default'}
      });
      expect(e.of('qr_checkin').allowed, isFalse);
      expect(e.of('qr_checkin').source, 'department');
      expect(e.of('advance_request').allowed, isTrue);
    });
  });
}
