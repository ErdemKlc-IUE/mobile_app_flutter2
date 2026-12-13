import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../models/attendance_record.dart';
import '../models/late_early_record.dart';
import '../models/monthly_overtime.dart';
import '../models/personnel_info.dart';
import '../utils/xlsx_writer.dart';

/// Dışa aktarılacak tek tablolu rapor. PDF ve Excel aynı içerikten üretilir.
class ReportTable {
  final String title;
  final String? subtitle;

  /// Dosya adının başı (tarih damgası ve uzantı eklenir)
  final String fileBase;
  final List<String> headers;

  /// Hücreler String ya da num (Excel'de sayı olarak yazılır)
  final List<List<Object>> rows;

  const ReportTable({
    required this.title,
    this.subtitle,
    required this.fileBase,
    required this.headers,
    required this.rows,
  });
}

/// Uygulamadaki raporların tablo içerikleri
class Reports {
  Reports._();

  /// Personelin günlük/haftalık giriş-çıkış raporu
  static ReportTable attendance(
          {required String personName,
          required String period,
          required List<AttendanceRecord> records}) =>
      ReportTable(
        title: AppStrings.titleAttendanceReport,
        subtitle: '$personName • $period',
        fileBase: '${AppStrings.titleAttendanceReport}_$personName',
        headers: [
          AppStrings.pdfDate,
          AppStrings.pdfDay,
          AppStrings.todayCheckIn,
          AppStrings.todayCheckOut,
          AppStrings.pdfWork,
          AppStrings.pdfOvertime,
          AppStrings.pdfStatus,
        ],
        rows: [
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
        ],
      );

  /// Aylık mesai özeti
  static ReportTable monthlySummary(
          {required String personName,
          required String monthLabel,
          required MonthlyOvertime data}) =>
      ReportTable(
        title: AppStrings.titleMonthlyOvertime,
        subtitle: '$personName • $monthLabel',
        fileBase: '${AppStrings.titleMonthlyOvertime}_$personName',
        headers: [AppStrings.pdfItem, AppStrings.pdfValue],
        rows: [
          [AppStrings.statTotalHours, _round1(data.totalWorkHours)],
          [AppStrings.statOvertimeHours, _round1(data.totalOvertimeHours)],
          [AppStrings.statWorkDays, data.totalWorkDays],
          [AppStrings.statAbsent, data.absentDays],
          [AppStrings.statLate, data.lateCount],
          [AppStrings.statEarly, data.earlyLeaveCount],
        ],
      );

  /// Patron: personel listesi (o anki filtreyle)
  static ReportTable personnelList(
          {required List<PersonnelInfo> people, String? filterLabel}) =>
      ReportTable(
        title: AppStrings.personnelListTitle,
        subtitle: filterLabel == null || filterLabel.isEmpty
            ? '${people.length} ${AppStrings.insidePersonSuffix}'
            : '$filterLabel • ${people.length} ${AppStrings.insidePersonSuffix}',
        fileBase: AppStrings.personnelListTitle,
        headers: [
          AppStrings.pdfName,
          AppStrings.pdfDepartment,
          AppStrings.todayCheckIn,
          AppStrings.todayCheckOut,
          AppStrings.pdfStatus,
          AppStrings.insideBadge,
        ],
        rows: [
          for (final p in people)
            [
              p.name,
              p.department ?? '',
              p.checkIn ?? '--:--',
              p.checkOut ?? '--:--',
              PersonnelStatus.display(p.status),
              p.isInside ? '✓' : '',
            ]
        ],
      );

  /// Patron: fazla/eksik mesai listesi
  static ReportTable lateEarly(
          {required String dayLabel, required List<LateEarlyRecord> records}) =>
      ReportTable(
        title: AppStrings.titleLateEarly,
        subtitle: dayLabel,
        fileBase: AppStrings.titleLateEarly,
        headers: [
          AppStrings.pdfName,
          AppStrings.pdfDepartment,
          AppStrings.pdfType,
          AppStrings.pdfPlanned,
          AppStrings.pdfActual,
          AppStrings.pdfDiffMin,
        ],
        rows: [
          for (final r in records)
            [
              r.personnelName ?? '',
              r.department ?? '',
              r.typeDisplay,
              r.scheduledTime ?? '',
              r.actualTime ?? '',
              r.differenceMinutes,
            ]
        ],
      );

  static num _round1(num v) => (v * 10).round() / 10;
}

/// Dosya adı: Türkçe harfler korunur, diğer özel karakterler alt çizgi olur.
String exportFileName(String fileBase, String extension, {DateTime? now}) {
  final stamp = DateFormat('yyyyMMdd_HHmm').format(now ?? DateTime.now());
  final safe = fileBase
      .replaceAll(RegExp(r'[^A-Za-z0-9ğüşöçıİĞÜŞÖÇ_-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');
  return '${safe}_$stamp.$extension';
}

Future<void> shareExportFile(
    {required List<int> bytes,
    required String fileBase,
    required String extension,
    required String mimeType}) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/${exportFileName(fileBase, extension)}');
  await f.writeAsBytes(bytes);
  await SharePlus.instance.share(ShareParams(
    files: [XFile(f.path, mimeType: mimeType)],
    subject: fileBase.replaceAll('_', ' '),
  ));
}

/// Raporu Excel (.xlsx) olarak üretir ve paylaşır.
class ExcelExport {
  ExcelExport._();

  static const mimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  /// Satır 1: başlık, 2: alt başlık, 4: sütun başlıkları (sabit), sonra veriler
  static List<int> build(ReportTable t) {
    final x = XlsxWriter(sheetName: t.title)
      ..addRow([t.title], bold: true)
      ..addRow([t.subtitle ?? ''])
      ..addRow(const [])
      ..addRow(t.headers, bold: true);
    x.freezeRows = x.rowCount;
    for (final r in t.rows) {
      x.addRow(r);
    }
    return x.encode();
  }

  static Future<void> share(ReportTable t) => shareExportFile(
      bytes: build(t),
      fileBase: t.fileBase,
      extension: 'xlsx',
      mimeType: mimeType);
}
