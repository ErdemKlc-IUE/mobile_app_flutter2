import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../models/attendance_record.dart';
import '../models/late_early_record.dart';
import '../models/monthly_overtime.dart';
import '../models/personnel_info.dart';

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

  static Future<void> _shareDoc(pw.Document doc, String fileBase) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final safe = fileBase
        .replaceAll(RegExp(r'[^A-Za-z0-9ğüşöçıİĞÜŞÖÇ_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final f = File('${dir.path}/${safe}_$stamp.pdf');
    await f.writeAsBytes(await doc.save());
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path, mimeType: 'application/pdf')],
      subject: fileBase.replaceAll('_', ' '),
    ));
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

  /// Personelin günlük/haftalık giriş-çıkış raporu
  static Future<void> attendance(
      {required String personName,
      required String period,
      required List<AttendanceRecord> records}) async {
    final doc =
        await _doc(AppStrings.titleAttendanceReport, '$personName • $period', [
      _table([
        AppStrings.pdfDate,
        AppStrings.pdfDay,
        AppStrings.todayCheckIn,
        AppStrings.todayCheckOut,
        AppStrings.pdfWork,
        AppStrings.pdfOvertime,
        AppStrings.pdfStatus,
      ], [
        for (final r in records)
          [
            r.date ?? '',
            r.dayName ?? '',
            r.checkIn ?? '--:--',
            r.checkOut ?? '--:--',
            r.workHours ?? '-',
            r.overtimeHours ?? '-',
            r.statusDisplay,
          ]
      ]),
    ]);
    await _shareDoc(doc, '${AppStrings.titleAttendanceReport}_$personName');
  }

  /// Aylık mesai özeti
  static Future<void> monthlySummary(
      {required String personName,
      required String monthLabel,
      required MonthlyOvertime data}) async {
    final doc = await _doc(
        AppStrings.titleMonthlyOvertime, '$personName • $monthLabel', [
      _table([
        AppStrings.pdfItem,
        AppStrings.pdfValue
      ], [
        [AppStrings.statTotalHours, data.totalWorkHours.toStringAsFixed(1)],
        [
          AppStrings.statOvertimeHours,
          data.totalOvertimeHours.toStringAsFixed(1)
        ],
        [AppStrings.statWorkDays, '${data.totalWorkDays}'],
        [AppStrings.statAbsent, '${data.absentDays}'],
        [AppStrings.statLate, '${data.lateCount}'],
        [AppStrings.statEarly, '${data.earlyLeaveCount}'],
      ]),
    ]);
    await _shareDoc(doc, '${AppStrings.titleMonthlyOvertime}_$personName');
  }

  /// Patron: personel listesi (o anki filtreyle)
  static Future<void> personnelList(
      {required List<PersonnelInfo> people, String? filterLabel}) async {
    final doc = await _doc(
        AppStrings.personnelListTitle,
        filterLabel == null || filterLabel.isEmpty
            ? '${people.length} ${AppStrings.insidePersonSuffix}'
            : '$filterLabel • ${people.length} ${AppStrings.insidePersonSuffix}',
        [
          _table([
            AppStrings.pdfName,
            AppStrings.pdfDepartment,
            AppStrings.todayCheckIn,
            AppStrings.todayCheckOut,
            AppStrings.pdfStatus,
            AppStrings.insideBadge,
          ], [
            for (final p in people)
              [
                p.name,
                p.department ?? '',
                p.checkIn ?? '--:--',
                p.checkOut ?? '--:--',
                PersonnelStatus.display(p.status),
                p.isInside ? '✓' : '',
              ]
          ]),
        ]);
    await _shareDoc(doc, AppStrings.personnelListTitle);
  }

  /// Patron: fazla/eksik mesai listesi
  static Future<void> lateEarly(
      {required String dayLabel,
      required List<LateEarlyRecord> records}) async {
    final doc = await _doc(AppStrings.titleLateEarly, dayLabel, [
      _table([
        AppStrings.pdfName,
        AppStrings.pdfDepartment,
        AppStrings.pdfType,
        AppStrings.pdfPlanned,
        AppStrings.pdfActual,
        AppStrings.pdfDiffMin,
      ], [
        for (final r in records)
          [
            r.personnelName ?? '',
            r.department ?? '',
            r.typeDisplay,
            r.scheduledTime ?? '',
            r.actualTime ?? '',
            '${r.differenceMinutes}',
          ]
      ]),
    ]);
    await _shareDoc(doc, AppStrings.titleLateEarly);
  }
}
