import 'package:flutter_test/flutter_test.dart';
import 'package:online_pdks/utils/tr_text.dart';

void main() {
  group('TrText.contains', () {
    test('büyük/küçük harf Türkçe kurallarıyla eşlenir', () {
      expect(TrText.contains('IŞIK YILMAZ', 'ışık'), isTrue);
      expect(TrText.contains('İsmail Çelik', 'ismail'), isTrue);
      expect(TrText.contains('ismail çelik', 'İSMAİL'), isTrue);
      expect(TrText.contains('Şükrü Öztürk', 'ŞÜKRÜ'), isTrue);
    });

    test('Türkçe harfler ayırt edilir', () {
      expect(TrText.contains('Işık', 'isik'), isFalse);
      expect(TrText.contains('Şahin', 'sahin'), isFalse);
      expect(TrText.contains('Sahin', 'şahin'), isFalse);
      expect(TrText.contains('Gül', 'gul'), isFalse);
      expect(TrText.contains('Ismail', 'ismail'), isFalse); // I → ı
    });

    test('boşluklar sadeleştirilir, boş sorgu her şeyle eşleşir', () {
      expect(TrText.contains('Ayşe  Kaya', ' ayşe kaya '), isTrue);
      expect(TrText.contains('Ayşe', '   '), isTrue);
    });
  });

  test('TrText.compare Türk alfabesi sırası', () {
    final names = [
      'Zeynep',
      'Çağla',
      'Can',
      'Ömer',
      'Oya',
      'İlker',
      'Işıl',
      'Şule',
      'Sena',
      'Ümit',
      'Uğur'
    ];
    names.sort(TrText.compare);
    expect(names, [
      'Can',
      'Çağla',
      'Işıl',
      'İlker',
      'Oya',
      'Ömer',
      'Sena',
      'Şule',
      'Uğur',
      'Ümit',
      'Zeynep'
    ]);
  });

  test('TrText.upper', () {
    expect(TrText.upper('ismail ılgın'), 'İSMAİL ILGIN');
  });
}
