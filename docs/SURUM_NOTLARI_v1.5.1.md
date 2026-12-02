# OnlinePDKS v1.5.1 (build 11) sürüm notları

Yalnız uygulama tarafı düzeltmeleri; sunucu değişikliği gerekmez.

## Değişiklikler

1. Koyu mod
   - Personel Detay ekranındaki departman filtresi şeridi sabit beyazdı (`AppColors.white`); tema rengine alındı.
   - Durum rozetleri (Onaylandı, Geç, İzinli ...) 9 sabit açık renk zemin kullanıyordu; zemin artık durum renginden ve temadan türetiliyor (`AppColors.statusBg`).
   - Grafik ipucu yazısı koyu temada okunmuyordu; QR ekranındaki kamera çerçevesi beyazdı. İkisi de düzeltildi.
   - Ayarlar ekranındaki satırlar renkli kutu içindeydi; dokunma efekti görünmüyordu (Material'e alındı).
   - Durum ve navigasyon çubuğu renkleri temaya göre ayarlanıyor (önceden navigasyon çubuğu her zaman beyazdı).
2. Alt navigasyon çubuğu ve taşmalar
   - Android 15+ uygulamayı kenardan kenara çizdiği için 3 düğmeli navigasyonda son kartlar ve alt düğmeler çubuğun altında kalıyordu. Tüm ekranlara ortak alt güvenli alan eklendi (`lib/widgets/app_shell.dart`); çevrimdışı bandı da artık çubuğun üstünde.
   - Ana ekranlardaki özet ızgaraları sabit en-boy oranlıydı; büyük yazı boyutunda taşıyor, normalde boş alan bırakıyordu. İçeriğe göre boyutlanan `FitGrid` ile değiştirildi (Patron ana ekran, Personel Detay, Aylık Mesai).
   - Modül seçim ekranı küçük ekranda/büyük yazıda taşıyordu; kaydırılabilir yapıldı, küçük ekranda logo küçülüyor.
   - Giriş-Çıkış Raporu satırındaki saatler dar ekranda taşıyordu; satır kırılabilir yapıldı.
3. Varsayılan tema açık. Ayarlar'dan "Sistem" seçmiş kullanıcının tercihi korunur.
4. Personel araması Türkçe karakterleri ayırt eder, büyük/küçük harfi Türkçe kurallarla eşler ("ş" yalnız "ş"yi bulur; "ismail" "İsmail"i bulur). Sıralama Türk alfabesine göre. Profil baş harfleri Türkçe büyük harfle (`lib/utils/tr_text.dart`).
5. Tema `AppTheme.build()` olarak `app_theme.dart`'a taşındı (testlerde aynı tema kullanılsın diye).

## Testler

- `test/screens_test.dart`: 18 ekran + 3 diyalog; açık/koyu tema, 360x640 ve 412x915, yazı ölçeği 1.0/1.3/1.5, alt çubuk payı 0/24/48 ile 150 senaryo. Taşma veya çizim hatası testi düşürür. Sahte veri: `test/support/fake_env.dart` (giriş bilgisi gerekmez).
- Ekran görüntüsü üretmek için: `flutter test test/screens_test.dart --update-goldens --dart-define=SCREENSHOTS=true` → `test/screenshots/` (repoya girmez). Testte başlık ve düğme yazıları kutu olarak görünebilir; bu test yazı tipinden kaynaklanır, cihazda olmaz.
- `test/theme_rules_test.dart`: `lib/constants` dışında sabit opak renk ve beyaz zeminli kutu kullanımını yakalar.
- `test/tr_text_test.dart`: Türkçe arama/sıralama.

## Cihazda kontrol edilecekler

- Android 15+ cihazda 3 düğmeli navigasyon ve hareketle navigasyon: ana ekranların ve formların en alt öğesi çubuğun üstünde mi.
- Ayarlar > Görünüm > Koyu: Patron ana ekran, Personel Detay (departman filtresi), Personel Profili, onay listeleri.
- Personel Detay araması: "ş", "ı", "İ" içeren adlar.
- QR ve konum ekranları (testte kamera/konum olmadığı için otomatik test dışında).
