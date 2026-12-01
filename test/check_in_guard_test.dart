import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/models/check_in_out_response.dart';
import 'package:online_pdks/services/check_in_guard.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  late CheckInGuard guard;
  const pid = 7;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 12, 1, 8, 57);
    guard = CheckInGuard(await SharedPreferences.getInstance(), now: () => now);
  });

  test('ilk işlemde izin verilir', () {
    expect(guard.check(pid).decision, GuardDecision.allow);
  });

  test('başarılı kayıttan sonraki 60 sn kesin engel', () async {
    await guard.recordSuccess(pid, action: 'in');
    now = now.add(const Duration(seconds: 20));
    final c = guard.check(pid);
    expect(c.decision, GuardDecision.blocked);
    expect(c.remaining.inSeconds, 40);
  });

  test('60 sn – 10 dk arası onay istenir, son işlem bilgisi taşınır', () async {
    await guard.recordSuccess(pid, action: 'in');
    now = now.add(const Duration(minutes: 3));
    final c = guard.check(pid);
    expect(c.decision, GuardDecision.confirm);
    expect(c.lastAction, 'in');
    expect(c.lastAt, DateTime(2026, 12, 1, 8, 57));
  });

  test('aynı QR 2 dk içinde engellenir, farklı QR onaya düşer', () async {
    await guard.recordSuccess(pid, action: 'in', qr: 'KAPI-1');
    now = now.add(const Duration(seconds: 90));
    expect(guard.check(pid, qr: 'KAPI-1').decision, GuardDecision.duplicateQr);
    expect(guard.check(pid, qr: 'KAPI-2').decision, GuardDecision.confirm);
  });

  test('10 dk sonra serbest', () async {
    await guard.recordSuccess(pid, action: 'out');
    now = now.add(const Duration(minutes: 11));
    expect(guard.check(pid).decision, GuardDecision.allow);
  });

  test('belirsiz deneme onaya düşer, başarı sonrası temizlenir', () async {
    await guard.recordAmbiguous(pid);
    now = now.add(const Duration(minutes: 1));
    final c = guard.check(pid);
    expect(c.decision, GuardDecision.confirm);
    expect(c.ambiguous, isTrue);
    await guard.recordSuccess(pid, action: 'in');
    expect(guard.check(pid).ambiguous, isFalse);
  });

  test('cihaz saati geri alınırsa koruma uygulanmaz', () async {
    await guard.recordSuccess(pid, action: 'in');
    now = now.subtract(const Duration(minutes: 5));
    expect(guard.check(pid).decision, GuardDecision.allow);
  });

  test('personeller birbirini etkilemez', () async {
    await guard.recordSuccess(pid, action: 'in');
    expect(guard.check(pid + 1).decision, GuardDecision.allow);
  });

  test('action alanı yönü', () {
    expect(CheckInOutResponse.directionOf('check_in'), 'in');
    expect(CheckInOutResponse.directionOf('check_out'), 'out');
    expect(CheckInOutResponse.directionOf('Giriş'), 'in');
    expect(CheckInOutResponse.directionOf('ÇIKIŞ'), 'out');
    expect(CheckInOutResponse.directionOf('in'), 'in');
    expect(CheckInOutResponse.directionOf('out'), 'out');
    expect(CheckInOutResponse.directionOf('xyz'), isNull);
    expect(CheckInOutResponse.directionOf(null), isNull);
  });
}
