import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/models/app_config.dart';
import 'package:online_pdks/models/mobile_message.dart';
import 'package:online_pdks/services/device_capabilities.dart';
import 'package:online_pdks/services/device_registration.dart';
import 'package:online_pdks/services/message_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_env.dart';

void main() {
  group('mesaj modelleri', () {
    test('personel mesajı: sunucu alanları ve UTC → yerel saat', () {
      final m = PersonnelMessage.fromJson({
        'id': 7,
        'title': 'Başlık',
        'body': 'Metin',
        'category': null,
        'priority': 'high',
        'created_at': '2026-12-13T06:40:00+00:00',
        'expires_at': null,
        'read_at': null,
      });
      expect(m.id, 7);
      expect(m.isHigh, isTrue);
      expect(m.isRead, isFalse);
      expect(m.createdAt!.toUtc(), DateTime.utc(2026, 12, 13, 6, 40));
      expect(m.createdAt!.isUtc, isFalse);
      expect(m.expiresAt, isNull);
    });

    test('bilinmeyen öncelik normal sayılır; bozuk satırlar atlanır', () {
      final list = PersonnelMessage.listFromJson([
        {'id': 1, 'title': 'a', 'priority': 'urgent'},
        {'title': 'kimliksiz'},
        'metin',
      ]);
      expect(list.length, 1);
      expect(list.single.isHigh, isFalse);
      expect(PersonnelMessage.listFromJson(null), isEmpty);
    });

    test('gönderilen mesaj ayrıntısı: okunma sayıları alıcılardan hesaplanır',
        () {
      final d = SentMessageDetail.fromJson({
        'message': {'id': 3, 'title': 't', 'body': 'b', 'priority': 'normal'},
        'recipients': [
          {
            'personnel_id': 1,
            'personnel_name': ' Ali Veli ',
            'read_at': '2026-12-13T07:00:00Z'
          },
          {'personnel_id': 2, 'personnel_name': 'Ayşe', 'read_at': null},
        ],
      });
      expect(d.message.recipientCount, 2);
      expect(d.readCount, 1);
      expect(d.recipients.first.name, 'Ali Veli');
    });

    test('alıcı seçimi gövdesi', () {
      expect(Audience.everyone.toJson(), {'all': true});
      expect(
          const Audience(departmentIds: {3, 1}, personnelIds: {9}).toJson(), {
        'all': false,
        'department_ids': [1, 3],
        'personnel_ids': [9],
      });
      expect(const Audience().isEmpty, isTrue);
      expect(const Audience(personnelIds: {1}).isEmpty, isFalse);
    });
  });

  group('MessageService', () {
    late FakeApiService api;
    late SharedPreferences prefs;
    late List<String> shown;
    late bool allowed;

    MessageService make() =>
        MessageService(prefs, FakeSession(patron: false), api,
            screenAllowed: () => allowed,
            notifier: (t, b) async => shown.add(b));

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      api = FakeApiService(FakeSession(patron: false));
      shown = [];
      allowed = true;
    });

    test('ilk kontrolde eski mesajlar bildirilmez, sayaçlar dolar', () async {
      final s = make();
      final list = await s.sync(notify: true);
      expect(list!.map((m) => m.id), [12, 11, 9]);
      expect(shown, isEmpty);
      expect(s.unread.value, 2);
      expect(s.importantUnread.value!.id, 12);
      expect(s.lastSeenId, 12);
    });

    test('yeni mesaj bir kez bildirilir', () async {
      final s = make();
      await s.sync(notify: true);
      api.messages = [
        ...api.messages,
        PersonnelMessage(
            id: 13,
            title: 'İK\'ya uğrayın',
            createdAt: DateTime(2026, 12, 13, 14)),
      ];
      await s.sync(notify: true);
      expect(shown, ['İK\'ya uğrayın']);
      await s.sync(notify: true);
      expect(shown.length, 1);
      // Başka bir örnek (arka plan izolesi) de aynı kayıttan devam eder
      await make().sync(notify: true);
      expect(shown.length, 1);
    });

    test('ön planda görülen mesaj arka planda yeniden bildirilmez', () async {
      final s = make();
      await s.sync();
      api.messages = [
        ...api.messages,
        const PersonnelMessage(id: 14, title: 'x')
      ];
      await s.sync(); // uygulama açıkken: bildirim yok, rozet artar
      expect(shown, isEmpty);
      expect(s.unread.value, 3);
      await make().sync(notify: true);
      expect(shown, isEmpty);
    });

    test('çok sayıda yeni mesajda tek özet bildirimi', () async {
      final s = make();
      await s.sync(notify: true);
      api.messages = [
        ...api.messages,
        for (var i = 20; i < 25; i++) PersonnelMessage(id: i, title: 'm$i'),
      ];
      await s.sync(notify: true);
      expect(shown, ['5 yeni mesajınız var']);
    });

    test('okundu: sunucuya iletilir, sayaç ve önemli kart güncellenir',
        () async {
      final s = make();
      final list = await s.sync();
      await s.markRead(list!.first);
      expect(api.readCalls, [12]);
      expect(s.unread.value, 1);
      expect(s.importantUnread.value, isNull);
    });

    test('çevrimdışı okundu kuyruğa alınır ve sonraki kontrolde gönderilir',
        () async {
      final s = make();
      final list = await s.sync();
      api.messagesOffline = true;
      await s.markRead(list!.first);
      expect(api.readCalls, isEmpty);
      expect(s.debugState(), contains('"queue":[12]'));
      // Bağlantı yokken kontrol: liste alınamaz, kuyruk durur
      expect(await s.sync(), isNull);
      expect(s.debugState(), contains('"queue":[12]'));
      api.messagesOffline = false;
      final after = await s.sync();
      expect(api.readCalls, [12]);
      expect(s.debugState(), contains('"queue":[]'));
      expect(after!.firstWhere((m) => m.id == 12).isRead, isTrue);
    });

    test('silinmiş mesaj için okundu kuyruğa alınmaz', () async {
      final s = make();
      await s.markRead(const PersonnelMessage(id: 999, title: 'yok'));
      expect(s.debugState(), contains('"queue":[]'));
    });

    test('mesaj yetkisi kapalıysa sunucuya sorulmaz', () async {
      final s = make();
      await s.sync();
      allowed = false;
      expect(await s.sync(notify: true), isNull);
      expect(s.unread.value, 0);
      expect(s.importantUnread.value, isNull);
    });

    test('sunucuda özellik yoksa (404) desteklenmiyor sayılır', () async {
      api.config = null;
      final s = make();
      expect(await s.sync(notify: true), isNull);
      expect(s.supported, isFalse);
      expect(shown, isEmpty);
    });

    test('patron oturumunda çalışmaz', () async {
      final s = MessageService(prefs, FakeSession(patron: true), api);
      expect(await s.sync(notify: true), isNull);
    });

    test('yetki anahtarı', () {
      expect(
          MessageService.allowedBy(const AppConfig(fromServer: true)), isTrue);
      expect(
          MessageService.allowedBy(const AppConfig(
              fromServer: true, screens: {ScreenKey.messages: false})),
          isFalse);
    });
  });

  group('cihaz kaydı gövdesi', () {
    const device = DeviceCapabilities(
        gms: false,
        installer: InstallSource.manual,
        manufacturer: 'HUAWEI',
        model: 'ELS-NX9',
        osVersion: 'Android 12 (API 31)');

    test('personel: anlık bildirim yok, token boş, device_id gönderilmez', () {
      final b = DeviceRegistration.buildBody(
          patron: false,
          deviceId: 'abc',
          appBuild: 13,
          device: device,
          platform: 'android',
          locale: 'tr-TR');
      expect(b, {
        'platform': 'android',
        'push_provider': 'none',
        'token': '',
        'app_build': 13,
        'locale': 'tr-TR',
        'gms': false,
        'installer': 'manual',
        'manufacturer': 'HUAWEI',
        'model': 'ELS-NX9',
        'os_version': 'Android 12 (API 31)',
      });
    });

    test('patron: device_id zorunlu; boş alanlar ve iOS', () {
      final b = DeviceRegistration.buildBody(
          patron: true,
          deviceId: 'dev-1',
          appBuild: 13,
          device: const DeviceCapabilities(installer: InstallSource.appStore),
          platform: 'ios');
      expect(b['device_id'], 'dev-1');
      expect(b.containsKey('gms'), isFalse);
      expect(b.containsKey('manufacturer'), isFalse);
      expect(b['installer'], 'appstore');
    });

    test('uzun değerler sunucu sınırına kesilir', () {
      final b = DeviceRegistration.buildBody(
          patron: false,
          deviceId: 'x',
          appBuild: 1,
          device: DeviceCapabilities(model: 'm' * 300, osVersion: 'o' * 300),
          platform: 'android');
      expect((b['model'] as String).length, 100);
      expect((b['os_version'] as String).length, 60);
    });
  });
}
