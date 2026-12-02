/// Türkçe kurallarla metin karşılaştırma yardımcıları.
///
/// Arama büyük/küçük harf duyarsızdır (I↔ı, İ↔i Türkçe kurallarıyla eşlenir)
/// ama Türkçe harfleri ayırt eder: "ş" yalnızca "ş"yi, "ı" yalnızca "ı"yı bulur.
class TrText {
  TrText._();

  /// Türkçe küçük harfe çevirir. Dart'ın toLowerCase'i "İ" harfini
  /// "i̇" (i + birleşik nokta), "I" harfini "i" yapar; bu ikisi düzeltilir.
  static String lower(String s) =>
      s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  /// Türkçe büyük harfe çevirir (i → İ, ı → I).
  static String upper(String s) =>
      s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

  /// Baştaki/sondaki boşlukları atar, aradaki boşlukları teke indirir.
  static String _squeeze(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Aramada kullanılacak anahtar biçimi.
  static String key(String s) => lower(_squeeze(s));

  /// [text] içinde [query] geçiyor mu? Boş sorgu her metinle eşleşir.
  static bool contains(String text, String query) {
    final q = key(query);
    if (q.isEmpty) return true;
    return key(text).contains(q);
  }

  static const _order = 'abcçdefgğhıijklmnoöprsştuüvyz';

  /// Türk alfabesi sırasına göre karşılaştırma (Ç, Ğ, I, İ, Ö, Ş, Ü doğru yerde).
  static int compare(String a, String b) {
    final x = key(a), y = key(b);
    final n = x.length < y.length ? x.length : y.length;
    for (var i = 0; i < n; i++) {
      final ca = x[i], cb = y[i];
      if (ca == cb) continue;
      final ia = _order.indexOf(ca), ib = _order.indexOf(cb);
      if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
      if (ia >= 0) return 1; // harf olmayan karakterler (rakam vb.) önce
      if (ib >= 0) return -1;
      return ca.compareTo(cb);
    }
    return x.length.compareTo(y.length);
  }
}
