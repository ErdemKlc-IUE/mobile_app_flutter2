import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Tek sayfalı, sade biçimli Excel (.xlsx) dosyası üretir.
///
/// Destek: metin ve sayı hücreleri, kalın satırlar, sütun genişlikleri,
/// dondurulmuş başlık satırı. Formül, birleşik hücre ve grafik yoktur.
/// Metinler "inline string" olarak yazılır; Excel, LibreOffice ve
/// Google E-Tablolar bu biçimi açar.
class XlsxWriter {
  XlsxWriter({String sheetName = 'Sheet1'}) : sheetName = _safeSheet(sheetName);

  final String sheetName;
  final List<_Row> _rows = [];

  /// Bu satır numarasına (1'den başlar) kadar olan satırlar kaydırırken sabit
  /// kalır. 0: dondurma yok.
  int freezeRows = 0;

  /// Sütun genişlikleri (karakter). Verilmezse içeriğe göre hesaplanır.
  List<double>? columnWidths;

  /// [cells]: String ya da num; null boş hücre. Diğer türler metne çevrilir.
  void addRow(List<Object?> cells, {bool bold = false}) =>
      _rows.add(_Row(List.of(cells), bold));

  int get rowCount => _rows.length;

  Uint8List encode() {
    final archive = Archive()
      ..addFile(_file('[Content_Types].xml', _contentTypes))
      ..addFile(_file('_rels/.rels', _rootRels))
      ..addFile(_file('xl/workbook.xml', _workbook()))
      ..addFile(_file('xl/_rels/workbook.xml.rels', _workbookRels))
      ..addFile(_file('xl/styles.xml', _styles))
      ..addFile(_file('xl/worksheets/sheet1.xml', _sheet()));
    return ZipEncoder().encodeBytes(archive);
  }

  static ArchiveFile _file(String name, String xml) =>
      ArchiveFile.bytes(name, utf8.encode(xml));

  // ── Sayfa ──

  String _sheet() {
    final b = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write('<worksheet xmlns="http://schemas.openxmlformats.org/'
          'spreadsheetml/2006/main">');
    if (freezeRows > 0) {
      b.write('<sheetViews><sheetView workbookViewId="0">'
          '<pane ySplit="$freezeRows" topLeftCell="A${freezeRows + 1}" '
          'activePane="bottomLeft" state="frozen"/>'
          '</sheetView></sheetViews>');
    }
    final widths = columnWidths ?? _autoWidths();
    if (widths.isNotEmpty) {
      b.write('<cols>');
      for (var i = 0; i < widths.length; i++) {
        b.write('<col min="${i + 1}" max="${i + 1}" '
            'width="${widths[i].toStringAsFixed(2)}" customWidth="1"/>');
      }
      b.write('</cols>');
    }
    b.write('<sheetData>');
    for (var r = 0; r < _rows.length; r++) {
      final row = _rows[r];
      b.write('<row r="${r + 1}">');
      for (var c = 0; c < row.cells.length; c++) {
        final v = row.cells[c];
        if (v == null) continue;
        final ref = '${columnName(c)}${r + 1}';
        final style = row.bold ? ' s="1"' : '';
        if (v is num && v.isFinite) {
          b.write('<c r="$ref"$style><v>$v</v></c>');
        } else {
          final text = escapeXml(v.toString());
          if (text.isEmpty) continue;
          b.write('<c r="$ref"$style t="inlineStr">'
              '<is><t xml:space="preserve">$text</t></is></c>');
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData></worksheet>');
    return b.toString();
  }

  /// İçeriğe göre sütun genişliği (8–50 karakter arası)
  List<double> _autoWidths() {
    final out = <double>[];
    for (final row in _rows) {
      // Tek hücreli satırlar (başlık, alt başlık) genişliği belirlemesin
      if (row.cells.where((c) => c != null).length < 2) continue;
      for (var c = 0; c < row.cells.length; c++) {
        final len = (row.cells[c]?.toString().length ?? 0) + 2.0;
        if (c >= out.length) {
          out.add(len);
        } else if (len > out[c]) {
          out[c] = len;
        }
      }
    }
    return [for (final w in out) w.clamp(8.0, 50.0)];
  }

  /// 0 → A, 25 → Z, 26 → AA
  static String columnName(int index) {
    var n = index + 1;
    final b = StringBuffer();
    while (n > 0) {
      final rem = (n - 1) % 26;
      b.write(String.fromCharCode(65 + rem));
      n = (n - 1) ~/ 26;
    }
    return b.toString().split('').reversed.join();
  }

  /// XML özel karakterlerini kaçırır, XML'de geçersiz denetim karakterlerini atar.
  static String escapeXml(String s) {
    final b = StringBuffer();
    for (final rune in s.runes) {
      switch (rune) {
        case 0x26:
          b.write('&amp;');
        case 0x3C:
          b.write('&lt;');
        case 0x3E:
          b.write('&gt;');
        case 0x22:
          b.write('&quot;');
        default:
          final valid = rune == 0x9 ||
              rune == 0xA ||
              rune == 0xD ||
              (rune >= 0x20 && rune <= 0xD7FF) ||
              (rune >= 0xE000 && rune <= 0xFFFD) ||
              rune >= 0x10000;
          if (valid) b.writeCharCode(rune);
      }
    }
    return b.toString();
  }

  /// Excel sayfa adı: en çok 31 karakter, [ ] : * ? / \ içeremez.
  static String _safeSheet(String name) {
    var s = name
        .replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (s.isEmpty) s = 'Sheet1';
    return s.length > 31 ? s.substring(0, 31) : s;
  }

  String _workbook() =>
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="${escapeXml(sheetName)}" sheetId="1" r:id="rId1"/></sheets>'
      '</workbook>';

  static const _contentTypes =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '</Types>';

  static const _rootRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';

  static const _workbookRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>';

  /// Stil 0: normal, stil 1: kalın
  static const _styles =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<fonts count="2">'
      '<font><sz val="11"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><name val="Calibri"/></font>'
      '</fonts>'
      '<fills count="2">'
      '<fill><patternFill patternType="none"/></fill>'
      '<fill><patternFill patternType="gray125"/></fill>'
      '</fills>'
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="2">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
      '</cellXfs>'
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
      '</styleSheet>';
}

class _Row {
  final List<Object?> cells;
  final bool bold;
  _Row(this.cells, this.bold);
}
