import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/models/mobile_message.dart';
import 'package:online_pdks/models/overtime_poll.dart';
import 'package:online_pdks/services/notification_service.dart';
import 'package:online_pdks/services/poll_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_env.dart';

void main() {
  group('anket modeli', () {
    test('personel anketi: sunucu alanları', () {
      final p = OvertimePoll.fromJson({
        'id': 5,
        'title': ' Sevkiyat mesaisi ',
        'date': '2026-12-14',
        'start_time': '18:00',
        'end_time': '21:00',
        'deadline_at': '2026-12-14T13:00:00+00:00',
        'quota': 12,
        'note': null,
        'status': 'open',
        'answer': 'yes',
        'response_note': 'Gelirim',
        'answered_at': '2026-12-13T08:00:00+00:00',
        'changed_count': 2,
      });
      expect(p.title, 'Sevkiyat mesaisi');
      expect(p.date, DateTime(2026, 12, 14));
      expect(p.timeRange, '18:00–21:00');
      expect(p.deadlineAt!.toUtc(), DateTime.utc(2026, 12, 14, 13));
      expect(p.quota, 12);
      expect(p.answer, PollAnswer.yes);
      expect(p.changedCount, 2);
      expect(p.isOpenAt(p.deadlineAt!.subtract(const Duration(minutes: 1))),
          isTrue);
      // Son cevap saati geçtiyse sunucu "open" dese de cevaplanamaz
      expect(p.isOpenAt(p.deadlineAt!), isFalse);
    });

    test('kapalı anket, tanınmayan cevap, kotasız', () {
      final p = OvertimePoll.fromJson({
        'id': 1,
        'title': 't',
        'status': 'closed',
        'answer': 'maybe',
        'quota': 0
      });
      expect(p.isOpenAt(DateTime(2000)), isFalse);
      expect(p.answer, isNull);
      expect(p.quota, isNull);
      expect(
          OvertimePoll.listFromJson([
            {'title': 'kimliksiz'},
            3
          ]),
          isEmpty);
    });

    test('ayrıntı: sayılar, gerçekleşen çıkış ve uyuşmazlık', () {
      final d = PollDetail.fromJson({
        'poll': {'id': 2, 'title': 't', 'quota': 2, 'status': 'closed'},
        'yes_count': 2,
        'no_count': 1,
        'unanswered_count': 0,
        'recipients': [
          {
            'personnel_id': 1,
            'personnel_name': 'A',
            'answer': 'yes',
            'actual_check_out': '2026-11-27T18:10:00',
            'stayed': false,
            'mismatch': 'yes_left_early'
          },
          {
            'personnel_id': 2,
            'personnel_name': 'B',
            'answer': 'no',
            'stayed': true,
            'mismatch': 'no_stayed'
          },
          {
            'personnel_id': 3,
            'personnel_name': 'C',
            'answer': 'yes',
            'mismatch': 'bilinmeyen'
          },
        ],
      });
      expect(d.poll.yesCount, 2);
      expect(d.poll.quotaFull, isTrue);
      expect(d.mismatchCount, 2);
      // Saat dilimi bilgisi olmayan çıkış saati yerel saat olarak okunur
      expect(d.recipients.first.actualCheckOut, DateTime(2026, 11, 27, 18, 10));
      expect(d.recipients.first.stayed, isFalse);
      expect(d.recipients[2].mismatch, isNull);
    });
  });

  group('yeni anket girdisi', () {
    final now = DateTime(2026, 12, 14, 10);
    PollDraft draft(
            {String title = 'Mesai',
            int start = 18 * 60,
            int end = 21 * 60,
            DateTime? deadline,
            int? quota,
            Audience target = Audience.everyone}) =>
        PollDraft(
            title: title,
            date: DateTime(2026, 12, 14),
            startMinutes: start,
            endMinutes: end,
            deadlineAt: deadline ?? DateTime(2026, 12, 14, 16),
            quota: quota,
            target: target);

    test('doğrulama', () {
      expect(draft().validate(now), isNull);
      expect(draft(title: '  ').validate(now), 'title');
      expect(draft(end: 18 * 60).validate(now), 'time');
      expect(draft(deadline: now).validate(now), 'deadline_past');
      expect(draft(deadline: DateTime(2026, 12, 14, 18, 1)).validate(now),
          'deadline_after_start');
      expect(draft(deadline: DateTime(2026, 12, 14, 18)).validate(now), isNull);
      expect(draft(quota: 0).validate(now), 'quota');
      expect(draft(target: const Audience()).validate(now), 'target');
      // Gece yarısını aşan mesai (22:00–02:00) geçerlidir
      expect(draft(start: 22 * 60, end: 2 * 60).validate(now), isNull);
    });

    test('sunucu gövdesi: saniyeli saat, UTC son cevap zamanı', () {
      final j = draft(quota: 5).toJson();
      expect(j['date'], '2026-12-14');
      expect(j['start_time'], '18:00:00');
      expect(j['end_time'], '21:00:00');
      expect(j['deadline_at'],
          DateTime(2026, 12, 14, 16).toUtc().toIso8601String());
      expect((j['deadline_at'] as String).endsWith('Z'), isTrue);
      expect(j['quota'], 5);
      expect(j.containsKey('note'), isFalse);
      expect(j['target'], {'all': true});
      expect(draft().toJson().containsKey('quota'), isFalse);
    });
  });

  test('anket bildirimi yükü', () {
    expect(NotifPayload.poll(12), 'poll:12');
    expect(NotifPayload.parsePoll('poll:12'), (12, null));
    expect(NotifPayload.parsePoll('poll:12#yes'), (12, 'yes'));
    expect(NotifPayload.parsePoll('poll:12#no'), (12, 'no'));
    expect(NotifPayload.parsePoll('poll:12#sil'), (12, null));
    expect(NotifPayload.parsePoll('poll:x'), isNull);
    expect(NotifPayload.parsePoll('messages'), isNull);
    expect(NotifPayload.parsePoll(null), isNull);
  });

  group('PollService', () {
    late FakeApiService api;
    late SharedPreferences prefs;
    late List<String> shown;
    late DateTime now;
    late bool allowed;

    PollService make() => PollService(prefs, FakeSession(patron: false), api,
        screenAllowed: () => allowed,
        notifier: (p, title, body) async => shown.add('${p.id}:$title'),
        now: () => now);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      api = FakeApiService(FakeSession(patron: false));
      shown = [];
      allowed = true;
      now = DateTime(2026, 12, 14, 10); // anket 5: son cevap 16:00
    });

    test('açık anketler son cevap saatine göre sıralanır; kapalılar gelmez',
        () async {
      final s = make();
      final list = await s.sync();
      expect(list!.map((p) => p.id), [5, 4]);
      expect(s.open.value.length, 2);
    });

    test('arka planda yeni, cevaplanmamış anket bir kez bildirilir', () async {
      final s = make();
      await s.sync(notify: true);
      expect(shown, ['5:Fazla mesai anketi']); // 4 cevaplı: bildirilmez
      await s.sync(notify: true);
      await make().sync(notify: true);
      expect(shown.length, 1);
    });

    test('uygulama açıkken görülen anket sonradan bildirilmez', () async {
      await make().sync();
      await make().sync(notify: true);
      expect(shown, isEmpty);
    });

    test('son cevap saatine 1 saat kala bir kez hatırlatılır', () async {
      final s = make();
      await s.sync(notify: true);
      shown.clear();
      now = DateTime(2026, 12, 14, 14, 59);
      await s.sync(notify: true);
      expect(shown, isEmpty);
      now = DateTime(2026, 12, 14, 15, 0);
      await s.sync(notify: true);
      expect(shown, ['5:Fazla mesai anketi: cevabınız bekleniyor']);
      now = DateTime(2026, 12, 14, 15, 30);
      await s.sync(notify: true);
      expect(shown.length, 1);
    });

    test('son saatinde ilk kez görülen anket için tek bildirim', () async {
      now = DateTime(2026, 12, 14, 15, 30);
      final s = make();
      await s.sync(notify: true);
      await s.sync(notify: true);
      expect(shown, ['5:Fazla mesai anketi']);
    });

    test('cevaplanan anket için hatırlatma gönderilmez', () async {
      final s = make();
      final list = await s.sync(notify: true);
      shown.clear();
      await s.answer(list!.first, PollAnswer.no, note: ' gelemem ');
      expect(api.pollAnswers, [(5, 'no', ' gelemem ')]);
      expect(s.open.value.first.answer, PollAnswer.no);
      expect(s.open.value.first.responseNote, 'gelemem');
      now = DateTime(2026, 12, 14, 15, 30);
      await s.sync(notify: true);
      expect(shown, isEmpty);
    });

    test('son cevap saati geçen anket listeden düşer', () async {
      final s = make();
      await s.sync();
      now = DateTime(2026, 12, 14, 16, 0);
      await s.sync(notify: true);
      expect(s.open.value.map((p) => p.id), [4]);
      expect(shown, isEmpty);
    });

    test('find: listede yoksa sunucudan okur; kapalı anket bulunmaz', () async {
      final s = make();
      expect((await s.find(5))!.id, 5);
      expect(await s.find(2), isNull);
    });

    test('kapalı ankete cevap hata fırlatır', () async {
      final s = make();
      await expectLater(
          s.answer(api.polls.last, PollAnswer.yes), throwsA(anything));
      expect(api.pollAnswers, isEmpty);
    });

    test('yetki kapalıysa ya da sunucu desteklemiyorsa çalışmaz', () async {
      final s = make();
      await s.sync();
      allowed = false;
      expect(await s.sync(notify: true), isNull);
      expect(s.open.value, isEmpty);
      allowed = true;
      api.config = null;
      expect(await s.sync(notify: true), isNull);
      expect(s.supported, isFalse);
      expect(shown, isEmpty);
    });

    test('bildirim metni', () {
      expect(PollService.describe(api.polls.first),
          'Yıl sonu sevkiyatı için fazla mesai · 14.12.2026 18:00–21:00');
    });
  });
}
