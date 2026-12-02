// Koyu temada beyaz kalan alanları önlemek için basit kaynak kodu kuralları.
// Zemin renkleri AppColors'taki temaya duyarlı getter'lardan gelmeli.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.replaceAll('\\', '/').contains('lib/constants/'))
      .toList();

  test('lib/constants dışında sabit opak renk yok', () {
    // Bildirim simgesi rengi Android bildirimine gider, temadan bağımsızdır.
    const allowed = ['notification_service.dart'];
    final hits = <String>[];
    for (final f in files) {
      if (allowed.any((a) => f.path.endsWith(a))) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].contains('Color(0xFF')) hits.add('${f.path}:${i + 1}');
      }
    }
    expect(hits, isEmpty, reason: 'AppColors kullanın');
  });

  test('beyaz zeminli kutu yok', () {
    final re = RegExp(
        r'(Container|Material|ColoredBox|Card)\(\s*color: (const )?(AppColors|Colors)\.white\b');
    final hits = <String>[];
    for (final f in files) {
      for (final m in re.allMatches(f.readAsStringSync())) {
        hits.add('${f.path}: ${m.group(0)!.replaceAll(RegExp(r'\s+'), ' ')}');
      }
    }
    expect(hits, isEmpty,
        reason: 'AppColors.cardBackground / surface kullanın');
  });
}
