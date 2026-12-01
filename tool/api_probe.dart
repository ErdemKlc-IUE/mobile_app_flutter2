// OnlinePDKS API yanıt kontrolü (yalnızca okuma).
//
// Çalıştırma (proje kökünde):  dart run tool/api_probe.dart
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

const baseUrl = 'https://onlinepdks.com.tr/mobile/api/';
const probeDeviceId = 'API_PROBE_PC';

final dio = Dio(BaseOptions(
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
    {Map<String, dynamic>? query, Object? body, String? token}) async {
  final opts = Options(method: method, headers: {
    if (token != null) 'Authorization': 'Bearer $token',
  });
  try {
    final r = await dio.request(path,
        queryParameters: query, data: body, options: opts);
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

String ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String dmy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

Future<void> main() async {
  stdout.writeln('OnlinePDKS API kontrolü — yalnızca okuma isteği atılır.\n');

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
  }

  // ── Patron ──
  stdout.writeln('\nPATRON modülü');
  final bCompany = ask('  Şirket kodu: ');
  final bCard = ask('  Kart no (görünmez): ', hidden: true);
  final (bToken, _) = await login('patron', bCompany, bCard);
  if (bToken != null) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await call('patron_ozet', 'GET', 'patron/dashboard-summary', token: bToken);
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
    await call(
        'patron_bekleyen_izinler', 'GET', 'patron/pending-leave-requests',
        query: {'status': 'pending'}, token: bToken);
    await call('patron_onayli_izinler', 'GET', 'patron/pending-leave-requests',
        query: {'status': 'approved'}, token: bToken);
  }

  final out = File('tool/api_probe_result.json');
  await out.writeAsString(const JsonEncoder.withIndent('  ').convert(result));
  stdout.writeln('\nSonuç yazıldı: ${out.path}');
  stdout
      .writeln('Not: Test hesabı telefonda "Cihaz Kısıtlaması" verirse patron '
          'panelinden cihaz kaydını sıfırlayın.');
}
