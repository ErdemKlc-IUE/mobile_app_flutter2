import 'package:intl/intl.dart';

import '../constants/app_strings.dart';

/// Sunucudan farklı biçimlerde gelebilen tarih/saat metinlerini çözer.
class PdksDate {
  static final _formats = [
    DateFormat('dd.MM.yyyy'),
    DateFormat('d.M.yyyy'),
    DateFormat('yyyy-MM-dd'),
    DateFormat('dd/MM/yyyy'),
    DateFormat('dd-MM-yyyy'),
  ];

  /// "dd.MM.yyyy", "yyyy-MM-dd", ISO 8601 vb. → yalnızca gün (saat 00:00)
  static DateTime? parseDay(String? s) {
    if (s == null) return null;
    final t = s.trim();
    if (t.isEmpty) return null;
    final iso = DateTime.tryParse(t);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    final datePart = t.split(' ').first;
    for (final f in _formats) {
      try {
        final d = f.parseStrict(datePart);
        return DateTime(d.year, d.month, d.day);
      } catch (_) {}
    }
    return null;
  }

  /// Tarih + saat birlikte geliyorsa (ör. "01.12.2026 08:57") tam zamanı döndürür.
  static DateTime? parseDateTime(String? s) {
    if (s == null) return null;
    final t = s.trim();
    final iso = DateTime.tryParse(t);
    if (iso != null) return iso;
    final parts = t.split(' ');
    final day = parseDay(parts.first);
    if (day == null) return null;
    if (parts.length > 1) {
      final hm = parseMinutes(parts[1]);
      if (hm != null) return day.add(Duration(minutes: hm));
    }
    return day;
  }

  /// "08:57" veya "08:57:12" → gün başından itibaren dakika
  static int? parseMinutes(String? s) {
    if (s == null) return null;
    final t = s.trim();
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(t);
    if (m == null) {
      final dt = DateTime.tryParse(t);
      return dt == null ? null : dt.hour * 60 + dt.minute;
    }
    final h = int.parse(m.group(1)!), mi = int.parse(m.group(2)!);
    if (h > 23 || mi > 59) return null;
    return h * 60 + mi;
  }

  /// Verilen günün belirtilen saatini DateTime olarak verir.
  static DateTime? atTime(DateTime day, String? hm) {
    final m = parseMinutes(hm);
    if (m == null) return null;
    return DateTime(day.year, day.month, day.day).add(Duration(minutes: m));
  }

  /// "7:30", "07:30", "7.5", "7,5" → saat (double)
  static double? parseHours(String? s) {
    if (s == null) return null;
    final t = s.trim();
    if (t.isEmpty || t == '-') return null;
    final m = RegExp(r'^(\d{1,3}):(\d{2})').firstMatch(t);
    if (m != null) {
      return int.parse(m.group(1)!) + int.parse(m.group(2)!) / 60.0;
    }
    return double.tryParse(
        t.replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.]'), ''));
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static String hm(DateTime d) => DateFormat('HH:mm').format(d);
  static String dmy(DateTime d) => DateFormat('dd.MM.yyyy').format(d);

  /// "3 sa 25 dk" biçiminde süre
  static String duration(Duration d) {
    final h = d.inHours, m = d.inMinutes.remainder(60);
    if (h == 0) return '$m ${AppStrings.minuteShort}';
    return '$h ${AppStrings.hourShort} $m ${AppStrings.minuteShort}';
  }
}
