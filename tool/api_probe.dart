// OnlinePDKS API yanıt kontrolü (yalnızca okuma).
//
// Çalıştırma (proje kökünde):  dart run tool/api_probe.dart
// Test sunucusu için:           dart run tool/api_probe.dart --base=https://test.ornek.com/mobile/api/
//                               (ya da API_BASE_URL ortam değişkeni)
//
// Canlı sunucu dışındaki bir adreste, v1.6–v1.8 için planlanan yeni uç noktalar da
// (app-config, screen-policy, messages, overtime-polls ...) yalnızca GET ile denenir.
//
// - Şirket kodu ve kart numarası terminalde sorulur, kart numarası ekranda görünmez,
//   hiçbir yere kaydedilmez.
// - Yalnızca GET istekleri ve giriş isteği atılır; giriş/çıkış, onay, talep gibi
//   kayıt oluşturan hiçbir istek gönderilmez.
// - Sonuç tool/api_probe_result.json dosyasına yazılır. Kişi adları maskelenir,
//   listelerden en fazla 2 örnek alınır.
// - DİKKAT: Giriş isteği cihaz kimliği olarak "API_PROBE_PC" gönderir. Sunucu hesabı
//   bu kimliğe bağlarsa test hesabıyla telefondan girişte "Cihaz Kısıtlaması" çıkar;
//   patron panelinden cihaz kaydını sıfırlamak yeterlidir.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

const productionBaseUrl = 'https://onlinepdks.com.tr/mobile/api/';
const probeDeviceId = 'API_PROBE_PC';

late final String baseUrl;

final Dio dio = Dio(BaseOptions(
  baseUrl: baseUrl,
  connectTimeout: const Duration(seconds: 30),
  receiveTimeout: const Duration(seconds: 30),
  validateStatus: (_) => true,
  headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
));

final result = <String, dynamic>{
  'olusturma': DateTime.now().toIso8601String(),
  'istekler': <Map<String, dynamic>>[],
};

String ask(String prompt, {bool hidden = false}) {
  stdout.write(prompt);
  final hide = hidden && stdin.hasTerminal;
  if (hide) stdin.echoMode = false;
  final v = stdin.readLineSync()?.trim() ?? '';
  if (hide) {
    stdin.echoMode = true;
    stdout.writeln();
  }
  return v;
}

const _maskKeys = {
  'personnel_name',
  'name',
  'title',
  'body',
  'message',
  'reason',
  'note',
  'token',
  'card_no',
  'department_name',
};

/// Kişisel alanları maskeler, listeleri kısaltır; yapı ve tipler korunur.
dynamic sanitize(dynamic v, [String? key]) {
  if (v is Map) {
    return {
      for (final e in v.entries)
        e.key.toString(): sanitize(e.value, e.key.toString())
    };
  }
  if (v is List) {
    return {
      '_liste_uzunlugu': v.length,
      'ornekler': v.take(2).map((e) => sanitize(e)).toList(),
    };
  }
  if (key != null && _maskKeys.contains(key) && v is String && v.isNotEmpty) {
    return key == 'token' ? '<token ${v.length} karakter>' : '***';
  }
  return v;
}

Future<Response?> call(String label, String method, String path,
    {Map<String, dynamic>? query,
    Object? body,
    String? token,
    bool record = true}) async {
  final opts = Options(method: method, headers: {
    if (token != null) 'Authorization': 'Bearer $token',
  });
  try {
    final r = await dio.request(path,
        queryParameters: query, data: body, options: opts);
    if (!record) return r;
    (result['istekler'] as List).add({
      'etiket': label,
      'istek': '$method $path',
      'parametreler': query,
      'durum_kodu': r.statusCode,
      'yanit': sanitize(r.data),
    });
    stdout.writeln('  $label → HTTP ${r.statusCode}');
    return r;
  } catch (e) {
    (result['istekler'] as List)
        .add({'etiket': label, 'istek': '$method $path', 'hata': '$e'});
    stdout.writeln('  $label → HATA: $e');
    return null;
  }
}

Map<String, dynamic> dataOf(Response? r) {
  final d = r?.data;
  if (d is Map && d['data'] is Map) return Map<String, dynamic>.from(d['data']);
  if (d is Map) return Map<String, dynamic>.from(d);
  return {};
}

Future<(String?, int?)> login(
    String module, String company, String card) async {
  if (company.isEmpty || card.isEmpty) {
    stdout.writeln('  Bilgi girilmedi, $module atlandı.');
    return (null, null);
  }
  final r = await call('giris_$module', 'POST', 'login', body: {
    'company_code': company,
    'card_no': card,
    'device_id': probeDeviceId,
    'device_model': 'API Probe (PC)',
    'module_type': module,
    'mac_address': 'AID_$probeDeviceId',
  });
  final d = dataOf(r);
  final token = d['token']?.toString();
  final pid = int.tryParse('${d['personnel_id']}');
  if (token == null || token.isEmpty) {
    stdout.writeln('  Giriş başarısız: ${d['message'] ?? r?.data}');
    return (null, null);
  }
  return (token, pid);
}

int _len(Response? r) {
  final d = r?.data;
  final l = d is Map ? d['data'] : d;
  return l is List ? l.length : 0;
}

String ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String dmy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String _resolveBaseUrl(List<String> args) {
  var url = Platform.environment['API_BASE_URL'] ?? '';
  for (final a in args) {
    if (a.startsWith('--base=')) url = a.substring(7);
  }
  url = url.trim();
  if (url.isEmpty) url = productionBaseUrl;
  return url.endsWith('/') ? url : '$url/';
}

bool get isTestServer => baseUrl != productionBaseUrl;

/// v1.6–v1.8 planındaki yeni uç noktalar (yalnız GET). Sunucu farklı yol
/// kullandıysa 404 döner; sonuçlar uygulamayı gerçek API'ye uyarlamak için.
Future<void> probeNewPersonelApis(String token, int pid) async {
  stdout.writeln('  Yeni uç noktalar (personel)…');
  await call('V2_personel_app_config', 'GET', 'personel/app-config',
      query: {'personnel_id': pid}, token: token);
  final msgs = await call('V2_personel_mesajlar', 'GET', 'personel/messages',
      query: {'personnel_id': pid}, token: token);
  final polls = await call(
      'V2_personel_anketler', 'GET', 'personel/overtime-polls',
      query: {'personnel_id': pid, 'status': 'all'}, token: token);
  await call('V2_personel_anketler_acik', 'GET', 'personel/overtime-polls',
      query: {'personnel_id': pid, 'status': 'open'}, token: token);
  final mid = firstId(msgs?.data);
  if (mid != null) {
    await call('V2_personel_mesaj_detay', 'GET', 'personel/messages/$mid',
        query: {'personnel_id': pid}, token: token);
  }
  final poll = firstId(polls?.data);
  if (poll != null) {
    await call(
        'V2_personel_anket_detay', 'GET', 'personel/overtime-polls/$poll',
        query: {'personnel_id': pid}, token: token);
  }
}

/// Liste yanıtındaki ilk kaydın id'si (liste doğrudan ya da data/items içinde).
dynamic firstId(dynamic data) {
  dynamic l = data;
  if (l is Map) l = l['data'] ?? l['items'] ?? l['messages'] ?? l['polls'];
  if (l is List && l.isNotEmpty && l.first is Map) return l.first['id'];
  return null;
}

Future<void> probeNewPatronApis(String token, int? personelId) async {
  stdout.writeln('  Yeni uç noktalar (patron)…');
  await call('V2_patron_app_config', 'GET', 'patron/app-config', token: token);
  await call('V2_patron_ekran_yetkileri', 'GET', 'patron/screen-policy',
      token: token);
  if (personelId != null) {
    await call(
        'V2_patron_etkin_yetkiler', 'GET', 'patron/screen-policy/effective',
        query: {'personnel_id': personelId}, token: token);
  }
  await call('V2_patron_mesaj_sablonlari', 'GET', 'patron/message-templates',
      token: token);
  final msgs =
      await call('V2_patron_mesajlar', 'GET', 'patron/messages', token: token);
  final mid = firstId(msgs?.data);
  if (mid != null) {
    await call('V2_patron_mesaj_detay', 'GET', 'patron/messages/$mid',
        token: token);
  }
  for (final st in ['open', 'closed']) {
    final polls = await call(
        'V2_patron_anketler_$st', 'GET', 'patron/overtime-polls',
        query: {'status': st}, token: token);
    final id = firstId(polls?.data);
    if (id != null) {
      await call(
          'V2_patron_anket_detay_$st', 'GET', 'patron/overtime-polls/$id',
          token: token);
    }
  }
}

Future<void> main(List<String> args) async {
  baseUrl = _resolveBaseUrl(args);
  result['sunucu'] = baseUrl;
  stdout.writeln('OnlinePDKS API kontrolü — yalnızca okuma isteği atılır.');
  stdout.writeln('Sunucu: $baseUrl${isTestServer ? '  (TEST)' : ''}\n');

  // ── Personel ──
  stdout.writeln('PERSONEL modülü');
  final pCompany = ask('  Şirket kodu: ');
  final pCard = ask('  Kart no (görünmez): ', hidden: true);
  final (pToken, pId) = await login('personel', pCompany, pCard);
  if (pToken != null && pId != null) {
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    await call('personel_gunluk_rapor', 'GET', 'personel/daily-report',
        query: {'personnel_id': pId}, token: pToken);
    await call('personel_haftalik_rapor', 'GET', 'personel/weekly-report',
        query: {'personnel_id': pId}, token: pToken);
    await call('personel_aylik_mesai', 'GET', 'personel/monthly-overtime',
        query: {'personnel_id': pId, 'month': month}, token: pToken);
    // A4: remaining_days
    await call('A4_izin_gecmisi', 'GET', 'personel/leave-history',
        query: {'personnel_id': pId}, token: pToken);
    await call('personel_avans_gecmisi', 'GET', 'personel/advance-history',
        query: {'personnel_id': pId}, token: pToken);
    if (isTestServer) await probeNewPersonelApis(pToken, pId);
  }

  // ── Patron ──
  stdout.writeln('\nPATRON modülü');
  final bCompany = ask('  Şirket kodu: ');
  final bCard = ask('  Kart no (görünmez): ', hidden: true);
  final (bToken, _) = await login('patron', bCompany, bCard);
  if (bToken != null) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await call('patron_ozet', 'GET', 'patron/dashboard-summary', token: bToken);
    if (isTestServer) await probeNewPatronApis(bToken, pId);
    final list = await call(
        'patron_personel_listesi', 'GET', 'patron/personnel-list',
        token: bToken);

    // A2: geç/erken raporu tarih biçimi
    await call('A2_gec_erken_varsayilan', 'GET', 'patron/late-early-report',
        token: bToken);
    await call('A2_gec_erken_yyyy-MM-dd', 'GET', 'patron/late-early-report',
        query: {'date': ymd(yesterday)}, token: bToken);
    await call('A2_gec_erken_dd.MM.yyyy', 'GET', 'patron/late-early-report',
        query: {'date': dmy(yesterday)}, token: bToken);
    await call('A2_gec_erken_3_gun_once', 'GET', 'patron/late-early-report',
        query: {'date': ymd(yesterday.subtract(const Duration(days: 2)))},
        token: bToken);

    // A3: patron token'ıyla başka personelin raporları
    int? otherId = pId;
    final ld = list?.data;
    final items = ld is Map ? ld['data'] : ld;
    if (otherId == null && items is List && items.isNotEmpty) {
      otherId = int.tryParse('${(items.first as Map)['id']}');
    }
    if (otherId != null) {
      await call('A3_patron_gunluk_rapor', 'GET', 'personel/daily-report',
          query: {'personnel_id': otherId}, token: bToken);
      await call('A3_patron_aylik_mesai', 'GET', 'personel/monthly-overtime',
          query: {
            'personnel_id': otherId,
            'month':
                '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}'
          },
          token: bToken);
      await call('A3_patron_izin_gecmisi', 'GET', 'personel/leave-history',
          query: {'personnel_id': otherId}, token: bToken);
    }
    // ── B1: Son 14 günde dolu bir geç/erken günü bul, iki tarih biçimini karşılaştır ──
    stdout.writeln('  Dolu geç/erken günü aranıyor…');
    for (var i = 1; i <= 14; i++) {
      final d = DateTime.now().subtract(Duration(days: i));
      final a = await call('', 'GET', 'patron/late-early-report',
          query: {'date': ymd(d)}, token: bToken, record: false);
      final la = _len(a);
      if (la > 0) {
        final b = await call('', 'GET', 'patron/late-early-report',
            query: {'date': dmy(d)}, token: bToken, record: false);
        (result['istekler'] as List).add({
          'etiket': 'B1_gec_erken_dolu_gun',
          'gun': ymd(d),
          'kayit_sayisi_yyyy-MM-dd': la,
          'kayit_sayisi_dd.MM.yyyy': _len(b),
          'ornek_yyyy-MM-dd': sanitize(a?.data),
        });
        stdout
            .writeln('  B1 → ${ymd(d)}: yyyy-MM-dd=$la, dd.MM.yyyy=${_len(b)}');
        break;
      }
      if (i == 14) stdout.writeln('  B1 → son 14 günde kayıt yok');
    }

    // ── B2: Kaydı olan bir personelin haftalık/günlük raporu (tarih/saat biçimi) ──
    stdout.writeln('  Kaydı olan personel aranıyor…');
    if (items is List) {
      var tried = 0;
      var found = false;
      for (final it in items) {
        if (tried >= 20) break;
        tried++;
        final id = int.tryParse('${(it as Map)['id']}');
        if (id == null) continue;
        final w = await call('', 'GET', 'personel/weekly-report',
            query: {'personnel_id': id}, token: bToken, record: false);
        if (_len(w) > 0) {
          final dRep = await call('', 'GET', 'personel/daily-report',
              query: {'personnel_id': id}, token: bToken, record: false);
          (result['istekler'] as List).add({
            'etiket': 'B2_dolu_rapor',
            'haftalik': sanitize(w?.data),
            'gunluk': sanitize(dRep?.data),
          });
          stdout.writeln(
              '  B2 → bulundu (haftalık ${_len(w)}, günlük ${_len(dRep)} kayıt)');
          found = true;
          break;
        }
      }
      if (!found) stdout.writeln('  B2 → ilk $tried personelde kayıt yok');
    }

    await call(
        'patron_bekleyen_izinler', 'GET', 'patron/pending-leave-requests',
        query: {'status': 'pending'}, token: bToken);
    await call('patron_onayli_izinler', 'GET', 'patron/pending-leave-requests',
        query: {'status': 'approved'}, token: bToken);
  }

  final out = File(isTestServer
      ? 'tool/api_probe_result_test.json'
      : 'tool/api_probe_result.json');
  await out.writeAsString(const JsonEncoder.withIndent('  ').convert(result));
  stdout.writeln('\nSonuç yazıldı: ${out.path}');
  stdout
      .writeln('Not: Test hesabı telefonda "Cihaz Kısıtlaması" verirse patron '
          'panelinden cihaz kaydını sıfırlayın.');
}
