// Fazla mesai katılım anketi (v1.8). Tarihler: `date` yyyy-MM-dd,
// `start_time`/`end_time` HH:mm, `deadline_at` ve benzerleri ISO 8601 UTC.

import 'mobile_message.dart' show Audience;

DateTime? _utc(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

int _int(dynamic v, [int fallback = 0]) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? fallback;

String _str(dynamic v) => v?.toString().trim() ?? '';

class PollAnswer {
  static const yes = 'yes';
  static const no = 'no';

  static String? parse(dynamic v) {
    final s = v?.toString();
    return s == yes || s == no ? s : null;
  }
}

class OvertimePoll {
  final int id;
  final String title;

  /// Mesai günü (yerel gün; saat bilgisi yok)
  final DateTime? date;

  /// "HH:mm"
  final String startTime;
  final String endTime;
  final DateTime? deadlineAt;
  final int? quota;
  final String note;

  /// Sunucunun hesapladığı durum: süre dolmamış ve kapatılmamışsa açık
  final bool isOpenOnServer;
  final DateTime? createdAt;
  final DateTime? closedAt;

  // Patron listesi
  final int yesCount;
  final int noCount;
  final int unansweredCount;

  // Personel
  final String? answer;
  final String responseNote;
  final DateTime? answeredAt;
  final int changedCount;

  const OvertimePoll({
    required this.id,
    required this.title,
    this.date,
    this.startTime = '',
    this.endTime = '',
    this.deadlineAt,
    this.quota,
    this.note = '',
    this.isOpenOnServer = true,
    this.createdAt,
    this.closedAt,
    this.yesCount = 0,
    this.noCount = 0,
    this.unansweredCount = 0,
    this.answer,
    this.responseNote = '',
    this.answeredAt,
    this.changedCount = 0,
  });

  /// Şu an cevaplanabilir mi (sunucu açık dedi ve son cevap saati geçmedi)
  bool isOpenAt(DateTime now) =>
      isOpenOnServer && (deadlineAt == null || deadlineAt!.isAfter(now));

  bool get isAnswered => answer != null;
  int get totalCount => yesCount + noCount + unansweredCount;

  /// Kota dolu mu (kota tanımlıysa)
  bool get quotaFull => quota != null && yesCount >= quota!;

  String get timeRange =>
      startTime.isEmpty || endTime.isEmpty ? '' : '$startTime–$endTime';

  OvertimePoll answered(String answer, String note, DateTime at) =>
      OvertimePoll(
          id: id,
          title: title,
          date: date,
          startTime: startTime,
          endTime: endTime,
          deadlineAt: deadlineAt,
          quota: quota,
          note: this.note,
          isOpenOnServer: isOpenOnServer,
          createdAt: createdAt,
          closedAt: closedAt,
          yesCount: yesCount,
          noCount: noCount,
          unansweredCount: unansweredCount,
          answer: answer,
          responseNote: note,
          answeredAt: at,
          changedCount: this.answer == null ? changedCount : changedCount + 1);

  factory OvertimePoll.fromJson(Map<String, dynamic> j) {
    final day = DateTime.tryParse(_str(j['date']));
    final quota = j['quota'] == null ? null : _int(j['quota']);
    return OvertimePoll(
      id: _int(j['id']),
      title: _str(j['title']),
      date: day == null ? null : DateTime(day.year, day.month, day.day),
      startTime: _hm(j['start_time']),
      endTime: _hm(j['end_time']),
      deadlineAt: _utc(j['deadline_at']),
      quota: quota != null && quota > 0 ? quota : null,
      note: _str(j['note']),
      isOpenOnServer: _str(j['status']) != 'closed',
      createdAt: _utc(j['created_at']),
      closedAt: _utc(j['closed_at']),
      yesCount: _int(j['yes_count']),
      noCount: _int(j['no_count']),
      unansweredCount: _int(j['unanswered_count']),
      answer: PollAnswer.parse(j['answer']),
      responseNote: _str(j['response_note']),
      answeredAt: _utc(j['answered_at']),
      changedCount: _int(j['changed_count']),
    );
  }

  static String _hm(dynamic v) {
    final s = _str(v);
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  static List<OvertimePoll> listFromJson(dynamic data) => data is List
      ? [
          for (final e in data)
            if (e is Map) OvertimePoll.fromJson(Map<String, dynamic>.from(e))
        ].where((p) => p.id > 0).toList()
      : const [];
}

class PollMismatch {
  /// "Katılacağım" dedi ama mesai bitmeden çıktı
  static const yesLeftEarly = 'yes_left_early';

  /// "Katılamayacağım" dedi ama kaldı
  static const noStayed = 'no_stayed';
}

class PollRecipient {
  final int personnelId;
  final String name;
  final String? answer;
  final String note;
  final DateTime? answeredAt;
  final int changedCount;

  /// Mesai günü bittikten sonra sunucunun bulduğu son çıkış saati (yerel)
  final DateTime? actualCheckOut;

  /// Mesai bitişine kadar kaldı mı (henüz hesaplanmadıysa null)
  final bool? stayed;
  final String? mismatch;

  const PollRecipient({
    required this.personnelId,
    required this.name,
    this.answer,
    this.note = '',
    this.answeredAt,
    this.changedCount = 0,
    this.actualCheckOut,
    this.stayed,
    this.mismatch,
  });

  factory PollRecipient.fromJson(Map<String, dynamic> j) {
    final m = _str(j['mismatch']);
    final stayed = j['stayed'];
    return PollRecipient(
      personnelId: _int(j['personnel_id']),
      name: _str(j['personnel_name']),
      answer: PollAnswer.parse(j['answer']),
      note: _str(j['note']),
      answeredAt: _utc(j['answered_at']),
      changedCount: _int(j['changed_count']),
      // Saat dilimi bilgisi olmadan, Türkiye yerel saatiyle gelir
      actualCheckOut: j['actual_check_out'] == null
          ? null
          : DateTime.tryParse(j['actual_check_out'].toString()),
      stayed: stayed is bool ? stayed : (stayed is num ? stayed != 0 : null),
      mismatch: m == PollMismatch.yesLeftEarly || m == PollMismatch.noStayed
          ? m
          : null,
    );
  }
}

class PollDetail {
  final OvertimePoll poll;
  final List<PollRecipient> recipients;
  const PollDetail({required this.poll, required this.recipients});

  int get mismatchCount => recipients.where((r) => r.mismatch != null).length;

  factory PollDetail.fromJson(Map<String, dynamic> j) {
    final p = j['poll'];
    final map = <String, dynamic>{
      if (p is Map) ...Map<String, dynamic>.from(p),
      'yes_count': j['yes_count'],
      'no_count': j['no_count'],
      'unanswered_count': j['unanswered_count'],
    };
    final r = j['recipients'];
    return PollDetail(
      poll: OvertimePoll.fromJson(map),
      recipients: r is List
          ? [
              for (final e in r)
                if (e is Map)
                  PollRecipient.fromJson(Map<String, dynamic>.from(e))
            ]
          : const [],
    );
  }
}

/// Yeni anket girdisi
class PollDraft {
  final String title;
  final DateTime date;

  /// Dakika cinsinden gün içi saatler (0–1439)
  final int startMinutes;
  final int endMinutes;
  final DateTime deadlineAt;
  final int? quota;
  final String note;
  final Audience target;

  const PollDraft({
    required this.title,
    required this.date,
    required this.startMinutes,
    required this.endMinutes,
    required this.deadlineAt,
    required this.target,
    this.quota,
    this.note = '',
  });

  static String two(int n) => n.toString().padLeft(2, '0');
  static String hm(int minutes) => '${two(minutes ~/ 60)}:${two(minutes % 60)}';

  /// Mesainin başladığı an (yerel)
  DateTime get startsAt => DateTime(
      date.year, date.month, date.day, startMinutes ~/ 60, startMinutes % 60);

  /// Formdaki hatanın anahtarı; geçerliyse null
  String? validate(DateTime now) {
    if (title.trim().isEmpty) return 'title';
    if (startMinutes == endMinutes) return 'time';
    if (!deadlineAt.isAfter(now)) return 'deadline_past';
    if (deadlineAt.isAfter(startsAt)) return 'deadline_after_start';
    if (quota != null && quota! < 1) return 'quota';
    if (target.isEmpty) return 'target';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'date':
            '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-${two(date.day)}',
        // Sunucu TimeOnly bekler; saniyesiz biçim kabul edilmeyebilir
        'start_time': '${hm(startMinutes)}:00',
        'end_time': '${hm(endMinutes)}:00',
        'deadline_at': deadlineAt.toUtc().toIso8601String(),
        if (quota != null) 'quota': quota,
        if (note.trim().isNotEmpty) 'note': note.trim(),
        'target': target.toJson(),
      };
}
