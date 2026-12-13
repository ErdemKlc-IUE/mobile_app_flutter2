import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/models/late_early_record.dart';
import 'package:online_pdks/services/report_export.dart';
import 'package:online_pdks/utils/xlsx_writer.dart';

Map<String, String> _unzip(List<int> bytes) {
  final a = ZipDecoder().decodeBytes(bytes);
  return {
    for (final f in a.files)
      if (f.isFile) f.name: utf8.decode(f.content as List<int>)
  };
}

void main() {
  test('sütun adları', () {
    expect(XlsxWriter.columnName(0), 'A');
    expect(XlsxWriter.columnName(25), 'Z');
    expect(XlsxWriter.columnName(26), 'AA');
    expect(XlsxWriter.columnName(27), 'AB');
    expect(XlsxWriter.columnName(701), 'ZZ');
    expect(XlsxWriter.columnName(702), 'AAA');
  });

  test('XML kaçış ve geçersiz karakterler', () {
    expect(XlsxWriter.escapeXml('A & B <c> "d"'),
        'A &amp; B &lt;c&gt; &quot;d&quot;');
    expect(XlsxWriter.escapeXml('a\u0001b\u000Bc'), 'abc');
    expect(XlsxWriter.escapeXml('İstanbul ğüşöç ✓'), 'İstanbul ğüşöç ✓');
  });

  test('dosya yapısı ve hücreler', () {
    final x =
        XlsxWriter(sheetName: 'Giriş/Çıkış [Raporu]: çok uzun bir sayfa adı')
          ..addRow(['Başlık'], bold: true)
          ..addRow(['Ad', 'Dakika'], bold: true)
          ..addRow(['Şule & Işıl <test>', 480])
          ..addRow(['Ondalık', 7.5])
          ..addRow([null, '']);
    x.freezeRows = 2;
    final files = _unzip(x.encode());

    expect(
        files.keys,
        containsAll([
          '[Content_Types].xml',
          '_rels/.rels',
          'xl/workbook.xml',
          'xl/_rels/workbook.xml.rels',
          'xl/styles.xml',
          'xl/worksheets/sheet1.xml',
        ]));

    // Sayfa adı: yasak karakterler atılır, 31 karakterle sınırlanır
    final name = RegExp(r'<sheet name="([^"]*)"')
        .firstMatch(files['xl/workbook.xml']!)![1]!;
    expect(name.length, lessThanOrEqualTo(31));
    expect(name, isNot(contains('[')));
    expect(name, isNot(contains('/')));

    final sheet = files['xl/worksheets/sheet1.xml']!;
    expect(sheet, contains('<pane ySplit="2" topLeftCell="A3"'));
    // Kalın başlık, metin inline string
    expect(
        sheet,
        contains('<c r="A1" s="1" t="inlineStr">'
            '<is><t xml:space="preserve">Başlık</t></is></c>'));
    // Metin kaçışlı, sayı sayı olarak
    expect(sheet, contains('Şule &amp; Işıl &lt;test&gt;'));
    expect(sheet, contains('<c r="B3"><v>480</v></c>'));
    expect(sheet, contains('<c r="B4"><v>7.5</v></c>'));
    // Boş hücreler yazılmaz
    expect(sheet, isNot(contains('r="A5"')));
    expect(sheet, contains('<cols>'));
  });

  test('rapor tablosu Excel içeriği ve dosya adı', () {
    final t = Reports.lateEarly(dayLabel: '12.12.2026', records: [
      LateEarlyRecord.fromJson({
        'personnel_name': 'İsmail Çelik',
        'department': 'Üretim',
        'type': 'undertime',
        'scheduled_time': '08:30',
        'actual_time': '08:55',
        'difference_minutes': 25,
        'date': '12.12.2026',
      })
    ]);
    final bytes = ExcelExport.build(t);
    final sheet = _unzip(bytes)['xl/worksheets/sheet1.xml']!;
    // 1: başlık, 2: alt başlık, 3: boş, 4: sütun başlıkları, 5: veri
    expect(sheet, contains('<pane ySplit="4" topLeftCell="A5"'));
    expect(sheet, contains('İsmail Çelik'));
    expect(sheet, contains('<c r="F5"><v>25</v></c>'));

    expect(
        exportFileName('Giriş-Çıkış Raporu_Işıl Şahin', 'xlsx',
            now: DateTime(2026, 12, 13, 9, 5)),
        'Giriş-Çıkış_Raporu_Işıl_Şahin_20261213_0905.xlsx');

    // Elle inceleme / dış araçla doğrulama için örnek dosya
    final out = Platform.environment['XLSX_SAMPLE_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });
}
