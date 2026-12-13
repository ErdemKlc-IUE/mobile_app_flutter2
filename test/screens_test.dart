// Tüm ana ekranları açık/koyu temada, küçük ekranda, büyük yazıda ve
// alt navigasyon çubuğu payıyla çizer. Taşma (overflow) ya da başka bir
// çizim hatası testi başarısız yapar.
//
// Ekran görüntüsü üretmek için:
//   flutter test test/screens_test.dart --update-goldens --dart-define=SCREENSHOTS=true
// Görüntüler test/screenshots/ altına yazılır (repoya eklenmez).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/models/personnel_info.dart';
import 'package:online_pdks/screens/battery_help_screen.dart';
import 'package:online_pdks/screens/diagnostics_screen.dart';
import 'package:online_pdks/screens/login_screen.dart';
import 'package:online_pdks/models/department.dart';
import 'package:online_pdks/models/mobile_message.dart';
import 'package:online_pdks/screens/patron/message_compose_screen.dart';
import 'package:online_pdks/models/overtime_poll.dart';
import 'package:online_pdks/screens/patron/poll_detail_screen.dart';
import 'package:online_pdks/screens/patron/poll_form_screen.dart';
import 'package:online_pdks/screens/patron/polls_screen.dart';
import 'package:online_pdks/screens/personel/poll_answer_screen.dart';
import 'package:online_pdks/screens/patron/sent_messages_screen.dart';
import 'package:online_pdks/screens/personel/messages_screen.dart';
import 'package:online_pdks/widgets/audience_picker.dart';
import 'package:online_pdks/services/device_capabilities.dart';
import 'package:online_pdks/screens/module_selection_screen.dart';
import 'package:online_pdks/screens/notification_history_screen.dart';
import 'package:online_pdks/screens/patron/approval_list_screen.dart';
import 'package:online_pdks/screens/patron/late_early_list_screen.dart';
import 'package:online_pdks/screens/patron/leave_calendar_screen.dart';
import 'package:online_pdks/screens/patron/patron_dashboard_screen.dart';
import 'package:online_pdks/screens/patron/pending_requests_screen.dart';
import 'package:online_pdks/screens/patron/personnel_detail_screen.dart';
import 'package:online_pdks/screens/patron/personnel_profile_screen.dart';
import 'package:online_pdks/screens/patron/screen_policy_screen.dart';
import 'package:online_pdks/models/app_config.dart';
import 'package:online_pdks/screens/personel/advance_request_screen.dart';
import 'package:online_pdks/screens/personel/attendance_report_screen.dart';
import 'package:online_pdks/screens/personel/leave_request_screen.dart';
import 'package:online_pdks/screens/personel/monthly_overtime_screen.dart';
import 'package:online_pdks/screens/personel/personel_dashboard_screen.dart';
import 'package:online_pdks/screens/settings_screen.dart';

import 'package:online_pdks/widgets/checkin_result_dialog.dart';

import 'support/fake_env.dart';

const _screenshots = bool.fromEnvironment('SCREENSHOTS');

final _person = PersonnelInfo(
    id: 101,
    name: 'İsmail Çelik',
    department: 'İnsan Kaynakları',
    checkIn: '08:13',
    status: 'active',
    isInside: true);

final Map<String, Widget Function()> _patronScreens = {
  'patron-ana': () => const PatronDashboardScreen(),
  'patron-personel-detay': () => const PersonnelDetailScreen(),
  'patron-personel-profil': () => PersonnelProfileScreen(person: _person),
  'patron-bekleyen': () => const PendingRequestsScreen(),
  'patron-onay-izin': () => const ApprovalListScreen(type: 'leave'),
  'patron-izin-takvimi': () => const LeaveCalendarScreen(),
  'patron-gec-erken': () => const LateEarlyListScreen(),
  'patron-yetkiler': () => const ScreenPolicyScreen(),
  'patron-yetkiler-kisi': () => ScreenPolicyScreen(initialPerson: _person),
  'patron-mesajlar': () => const SentMessagesScreen(),
  'patron-mesaj-yaz': () => const MessageComposeScreen(),
  'patron-mesaj-yaz-kisi': () => MessageComposeScreen(initialPerson: _person),
  'patron-mesaj-ayrinti': () => const SentMessageDetailScreen(id: 12),
  'patron-alici-sec': () => AudiencePickerScreen(departments: [
        Department(id: 1, name: 'İnsan Kaynakları'),
        Department(id: 2, name: 'Üretim'),
        Department(id: 3, name: 'Çağrı Merkezi ve Müşteri İlişkileri'),
      ], people: [
        _person,
        PersonnelInfo(
            id: 102,
            name: 'Şule Öztürk',
            department: 'Üretim',
            status: 'active'),
        PersonnelInfo(
            id: 103,
            name: 'Çağrı Yıldırım',
            department: 'Üretim',
            status: 'late'),
      ], initial: const Audience(departmentIds: {2}, personnelIds: {102})),
  'patron-anketler': () => PollsScreen(now: FakeApiService.pollNow),
  'patron-anket-yeni': () => PollFormScreen(now: FakeApiService.pollNow),
  'patron-anket-ayrinti': () =>
      PollDetailScreen(id: 5, now: FakeApiService.pollNow),
  'patron-ayarlar': () => const SettingsScreen(),
  'pil-yardimi': () => const BatteryHelpScreen(androidOverride: true),
  'pil-yardimi-ios': () => const BatteryHelpScreen(androidOverride: false),
  'cihaz-uyumlulugu': () => const DiagnosticsScreen(
      capabilities: DeviceCapabilities(
          gms: false,
          installer: InstallSource.manual,
          manufacturer: 'HUAWEI',
          model: 'ELS-NX9',
          osVersion: 'Android 12 (API 31)')),
  'patron-bildirim-gecmisi': () => const NotificationHistoryScreen(),
};

final Map<String, Widget Function()> _personelScreens = {
  'personel-ana': () => const PersonelDashboardScreen(),
  'personel-devam': () => const AttendanceReportScreen(),
  'personel-mesai': () => const MonthlyOvertimeScreen(),
  'personel-izin': () => const LeaveRequestScreen(),
  'personel-avans': () => const AdvanceRequestScreen(),
  'personel-mesajlar': () => const MessagesScreen(),
  'personel-mesaj-ayrinti': () => MessageDetailScreen(
      message: PersonnelMessage(
          id: 12,
          title: 'Muhasebeye uğrayın',
          body:
              'Lütfen gün içinde muhasebeye uğrayın. Bordro imzası bekleniyor.',
          priority: 'high',
          createdAt: DateTime(2026, 12, 13, 9, 40),
          expiresAt: DateTime(2026, 12, 20, 18, 0))),
  'personel-anketler': () => MyPollsScreen(now: FakeApiService.pollNow),
  'personel-anket-cevap': () => PollAnswerScreen(
      now: FakeApiService.pollNow,
      poll: OvertimePoll(
          id: 5,
          title: 'Yıl sonu sevkiyatı için fazla mesai',
          date: DateTime(2026, 12, 14),
          startTime: '18:00',
          endTime: '21:00',
          deadlineAt: DateTime(2026, 12, 14, 16, 0),
          quota: 12,
          note: 'Yemek ve servis şirket tarafından karşılanacaktır.')),
  'personel-anket-cevapli': () => PollAnswerScreen(
      now: FakeApiService.pollNow,
      poll: OvertimePoll(
          id: 4,
          title: 'Cumartesi sayım mesaisi',
          date: DateTime(2026, 12, 19),
          startTime: '09:00',
          endTime: '14:00',
          deadlineAt: DateTime(2026, 12, 18, 17, 0),
          answer: 'yes',
          responseNote: 'Servisle geleceğim.')),
  'personel-ayarlar': () => const SettingsScreen(),
  'modul-secimi': () => const ModuleSelectionScreen(),
  'giris-personel': () => const LoginScreen(moduleType: 'personel'),
  'giris-patron': () => const LoginScreen(moduleType: 'patron'),
};

void _group(String name, bool patron, Map<String, Widget Function()> screens,
    {AppConfig? config = const AppConfig(fromServer: true)}) {
  group(name, () {
    setUp(() async {
      await setUpFakeApp(patron: patron, config: config);
      await loadRealFonts();
    });

    for (final entry in screens.entries) {
      for (final dark in [false, true]) {
        for (final vp in viewports) {
          final id = '${entry.key}_${dark ? 'koyu' : 'acik'}_${vp.name}';
          testWidgets(id, (tester) async {
            addTearDown(() => resetView(tester));
            final errors = <FlutterErrorDetails>[];
            final previous = FlutterError.onError;
            FlutterError.onError = errors.add;
            await pumpScreen(tester, entry.value(), vp: vp, dark: dark);
            FlutterError.onError = previous;
            final error =
                errors.isEmpty ? tester.takeException() : errors.first;
            if (_screenshots) {
              autoUpdateGoldenFiles = true;
              await expectLater(find.byType(MaterialApp),
                  matchesGoldenFile('screenshots/$id.png'));
            }
            if (error != null) fail('$id: $error');
          });
        }
      }
    }
  });
}

/// Diyalog açan bir düğme; test düğmeye basıp diyaloğu çizer.
class _DialogHost extends StatelessWidget {
  const _DialogHost(this.open);
  final void Function(BuildContext) open;
  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(
          child: Builder(
              builder: (c) => TextButton(
                  onPressed: () => open(c), child: const Text('ac')))));
}

final Map<String, void Function(BuildContext)> _dialogs = {
  'diyalog-giris-basarili': (c) => showCheckinResultDialog(c,
      success: true, direction: 'in', time: '08:50', personName: 'Işıl Şahin'),
  'diyalog-giris-hata': (c) => showCheckinResultDialog(c,
      success: false, message: 'Sunucuya ulaşılamadı'),
  'diyalog-onay': (c) => showCheckinConfirmDialog(c,
      title: 'Tekrar kayıt',
      message: '5 dakika önce giriş yaptınız. Yine de devam edilsin mi?'),
};

void main() {
  _group('patron', true, _patronScreens);
  _group('personel', false, _personelScreens);

  // Yönetici bazı ekranları kapatmış
  _group('personel-kisitli', false,
      {'personel-ana-kisitli': () => const PersonelDashboardScreen()},
      config: const AppConfig(fromServer: true, screens: {
        ScreenKey.qrCheckin: false,
        ScreenKey.advanceRequest: false,
        ScreenKey.monthlyOvertime: false,
      }));
  _group('personel-giris-kapali', false,
      {'personel-ana-giris-kapali': () => const PersonelDashboardScreen()},
      config: const AppConfig(fromServer: true, screens: {
        ScreenKey.qrCheckin: false,
        ScreenKey.locationCheckin: false,
        ScreenKey.attendanceReport: false,
      }));
  // Sunucu yeni sürüm bildirdi: ana ekranlarda güncelleme kartı
  const withUpdate = AppConfig(
      fromServer: true,
      exportExcel: false,
      update: UpdateNotice(
          latestBuild: 20,
          message: 'Mesaj ve mesai anketi özellikleri eklendi.',
          apkUrl: 'https://example.com/onlinepdks.apk'));
  _group('guncelleme-patron', true,
      {'patron-ana-guncelleme': () => const PatronDashboardScreen()},
      config: withUpdate);
  _group(
      'guncelleme-personel',
      false,
      {
        'personel-ana-guncelleme': () => const PersonelDashboardScreen(),
        // Excel kapalı: yalnız PDF düğmesi
        'personel-devam-yalniz-pdf': () => const AttendanceReportScreen(),
      },
      config: withUpdate);
  // Dışa aktarma tamamen kapalı: düğme yok
  _group('disa-aktarma-kapali', false,
      {'personel-devam-aktarma-kapali': () => const AttendanceReportScreen()},
      config: const AppConfig(
          fromServer: true, exportPdf: false, exportExcel: false));
  // Sunucuda yeni uç noktalar yok: yeni kartlar görünmez
  _group('eski-sunucu', true,
      {'patron-ana-eski-sunucu': () => const PatronDashboardScreen()},
      config: null);

  group('diyaloglar', () {
    setUp(() async {
      await setUpFakeApp(patron: false);
      await loadRealFonts();
    });
    for (final entry in _dialogs.entries) {
      for (final dark in [false, true]) {
        final vp = viewports[1];
        final id = '${entry.key}_${dark ? 'koyu' : 'acik'}_${vp.name}';
        testWidgets(id, (tester) async {
          addTearDown(() => resetView(tester));
          await pumpScreen(tester, _DialogHost(entry.value),
              vp: vp, dark: dark);
          await tester.tap(find.text('ac'));
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          final error = tester.takeException();
          if (_screenshots) {
            autoUpdateGoldenFiles = true;
            await expectLater(find.byType(MaterialApp),
                matchesGoldenFile('screenshots/$id.png'));
          }
          if (error != null) fail('$id: $error');
        });
      }
    }
  });
}
