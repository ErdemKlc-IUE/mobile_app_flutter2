import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../constants/app_strings.dart';
import 'report_export.dart';

/// Raporları PDF'e dönüştürüp paylaşım menüsünü açar.
/// Türkçe karakterler için DejaVu Sans fontu gömülür.
class PdfExport {
  static pw.Font? _regular, _bold;

  static Future<pw.ThemeData> _theme() async {
    _regular ??=
        pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    _bold ??=
        pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    return pw.ThemeData.withFont(base: _regular!, bold: _bold!);
  }

  static const _orange = PdfColor.fromInt(0xFFFF6D00);

  static pw.Widget _header(String title, String? subtitle) {
    final now = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());
    return pw
        .Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text('OnlinePDKS',
            style: pw.TextStyle(
                color: _orange, fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.Text('${AppStrings.pdfCreatedAt}: $now',
            style: const pw.TextStyle(fontSize: 9)),
      ]),
      pw.SizedBox(height: 8),
      pw.Text(title,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      if (subtitle != null && subtitle.isNotEmpty)
        pw.Text(subtitle, style: const pw.TextStyle(fontSize: 11)),
      pw.Divider(color: _orange),
    ]);
  }

  static pw.Widget _table(List<String> headers, List<List<String>> rows) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(
          fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
      headerDecoration: const pw.BoxDecoration(color: _orange),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellAlignment: pw.Alignment.centerLeft,
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    );
  }

  static Future<pw.Document> _doc(
      String title, String? subtitle, List<pw.Widget> body) async {
    final theme = await _theme();
    final doc = pw.Document(theme: theme, title: title, author: 'OnlinePDKS');
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      header: (_) => _header(title, subtitle),
      footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 9))),
      build: (_) => body,
    ));
    return doc;
  }

  /// Raporu PDF olarak üretir ve paylaşır.
  static Future<void> share(ReportTable t) async {
    final doc = await _doc(t.title, t.subtitle, [
      _table(t.headers, [
        for (final r in t.rows) [for (final c in r) _cell(c)]
      ]),
    ]);
    await shareExportFile(
        bytes: await doc.save(),
        fileBase: t.fileBase,
        extension: 'pdf',
        mimeType: 'application/pdf');
  }

  static String _cell(Object v) =>
      v is double ? v.toStringAsFixed(1) : v.toString();
}
