# OnlinePDKS v1.0.4 – v1.5.0 sürüm notları ve test listesi

Her sürüm ayrı commit'tir (`git log --oneline`), istenirse sürüm sürüm yayınlanabilir.
Kod Flutter 3.47.9 ile `flutter analyze` (sorunsuz), `flutter test` (13 test) ve
`flutter build apk` (debug + release) ile doğrulandı. Fiziksel cihaz ve iOS testi yapılmadı.

## Sürümler

| Sürüm | Build | İçerik |
|---|---|---|
| 1.0.4 | 5 | AGP 9.1.1, Gradle 9.3.1, Kotlin 2.4.0, compileSdk 37; device_info_plus 13, connectivity_plus 7, permission_handler 13, geolocator 14 |
| 1.1.0 | 6 | Giriş/çıkış sonuç pop-up'ı, mükerrer kayıt koruması, hata durumları, Bugün kartı, dinamik sürüm, Crashlytics (pasif), iOS hedefi 15.0 |
| 1.2.0 | 7 | Geç/erken tarih seçici, onay/ret notu, personel arama/sıralama, personel detay ekranı, bekleyen talepler tek ekran, izin takvimi |
| 1.3.0 | 8 | Kalan izin hakkı, grafikler, PDF dışa aktarma, konum haritası |
| 1.4.0 | 9 | Ayarlar, yerel bildirimler, giriş/çıkış hatırlatıcıları, arka plan talep kontrolü (Android), bildirim geçmişi |
| 1.5.0 | 10 | Biyometrik kilit, koyu tema, İngilizce, kısayollar, ana ekran widget'ı, uygulama içi güncelleme, çevrimdışı önbellek |

## Mükerrer kayıt koruması (v1.1.0)

`lib/services/check_in_guard.dart`, süreler `CheckInGuardConfig` (app_constants.dart):

1. Okuma kilidi: ilk geçerli QR okumasında kamera durur, pop-up kapanana kadar yeni kare işlenmez.
2. Kesin bekleme: başarılı kayıttan sonra 60 sn QR ve konum ile işlem yapılamaz (geri sayım gösterilir).
3. Aynı QR: aynı içerik 2 dk içinde tekrar okutulursa istek gönderilmez.
4. Onay: 60 sn – 10 dk arasında yeni işlem için "Son işleminiz 08:57 Giriş. Yeni işlem Çıkış olarak kaydedilebilir" onayı.
5. Belirsiz sonuç: yanıt gelmezse (zaman aşımı) günlük rapor çekilip kaydın oluşup oluşmadığı kontrol edilir; tekrar denemede onay istenir.

Sınır: koruma kazara tekrarlara karşıdır. Cihaz saatini değiştirmek veya uygulama verisini silmek aşar; kesin çözüm sunucuda.
Not: plandaki `DetectionSpeed.noDuplicates` yerine okuma kilidi kullanıldı; noDuplicates başarısız bir okumadan sonra aynı QR'ın tekrar okutulmasını da engelliyordu.

## Sizin yapmanız gerekenler

1. API kontrolleri (2 Aralık 2026, `tool/api_probe.dart`, test hesabı ercank):
   - A1 (giriş/çıkış `action` değerleri): bilinmiyor; gerçek bir giriş/çıkış gerekiyor. Telefonda test hesabıyla ilk QR okutmada pop-up "Kaydınız alındı" derse değer tanınmamıştır, sunucu yanıtı iletilmeli.
   - A2 (geç/erken `date` biçimi): her iki biçim de HTTP 200 döndü ama test şirketinde son 14 günde kayıt yok. Uygulama önce `yyyy-MM-dd`, boş dönerse `dd.MM.yyyy` deniyor; kayıt dönen biçimi cihazda saklayıp sonra yalnızca onu kullanıyor.
   - A3 (patron token'ıyla başka personelin raporları): erişim var (HTTP 200).
   - A4 (`remaining_days`): alan var ama yıllık izinlerde 0 geliyor, hesaplanmıyor olabilir. Personel ekranında değer 0 ise kalan izin kartı gizleniyor.
   - Sunucu tarih biçimi `dd.MM.yyyy` (izin tarihleri, talep tarihi); yıllık izinlerde de 07:00–17:00 saat geliyor (takvimde saat yalnızca saatlik izinde gösteriliyor).
   - Probe giriş isteği "API_PROBE_PC" cihaz kimliği gönderdi; test hesabı telefonda "Cihaz Kısıtlaması" verirse patron panelinden cihaz kaydı sıfırlanmalı.
2. Crashlytics: Firebase konsolunda proje oluşturup `android/app/google-services.json` ve `ios/Runner/GoogleService-Info.plist` (Xcode'da Runner hedefine ekleyerek) koyun. Dosyalar yokken Crashlytics kapalıdır, uygulama normal çalışır.
3. iOS: Mac'te `cd ios && pod install` ve derleme. Minimum iOS 15.0'a çıktı (Firebase şartı). iOS'ta arka plan talep kontrolü yok; talepler uygulama açılınca kontrol edilir. Ana ekran widget'ı ve uygulama içi güncelleme yalnızca Android.
4. Play Console: Veri Güvenliği formuna Crashlytics (çökme kayıtları) ve uygulama içi önbellek eklenmeli; bildirim izni yeni. Gizlilik politikası (`privacy_policy.html`) buna göre güncellenmeli.
5. Release imzası: `android/key.properties` ve `onlinepdks-release.jks` bu klasöre kopyalandı (git'e girmez).

## Cihaz test listesi

### Giriş-çıkış (en kritik)
- [ ] QR okut → pop-up: Giriş/Çıkış, saat, tarih, ad soyad; Tamam → ana ekran
- [ ] Aynı QR'ı hemen tekrar okut → "Lütfen bekleyin" (60 sn geri sayım)
- [ ] 1–2 dk sonra aynı QR → "Bu QR az önce okutuldu"
- [ ] 2–10 dk arası → onay pop-up'ı; İptal ile kayıt gönderilmez
- [ ] Konum ile giriş → aynı pop-up ve korumalar
- [ ] İnternet kapalıyken → "İnternet bağlantısı yok", kayıt yok
- [ ] Zayıf bağlantıda zaman aşımı → "Kaydınız kontrol ediliyor…" → sonuç
- [ ] Bugün kartı giriş sonrası güncelleniyor, içerideyken süre artıyor
- [ ] Sahte konum uygulaması açıkken giriş engelleniyor

### Patron
- [ ] Geç/erken raporu: tarih seçici, önceki/sonraki gün
- [ ] Onay/ret notu sunucuya gidiyor (web panelinde görünüyor mu)
- [ ] Personel arama (Türkçe karakter: "ışık" → "Işık"), sıralama
- [ ] Personel detay → raporlar (A3)
- [ ] Bekleyen talepler tek ekran, filtre, onay/ret sonrası sayılar
- [ ] İzin takvimi

### Raporlar
- [ ] Aylık mesai grafiği, haftalık grafik
- [ ] PDF: giriş-çıkış raporu, aylık özet, personel listesi, geç/erken; Türkçe karakterler doğru
- [ ] Konum ekranında harita

### Bildirimler (Android 13+ dahil)
- [ ] İlk açılışta bildirim izni soruluyor
- [ ] Giriş hatırlatıcısı belirtilen saatte geliyor; o gün giriş yapıldıysa gelmiyor
- [ ] Telefon yeniden başlatıldıktan sonra hatırlatıcılar duruyor
- [ ] Patron: yeni talep ~15 dk içinde bildirim; bildirime dokununca Bekleyen Talepler
- [ ] Personel: talep onaylanınca/reddedilince bildirim
- [ ] Bildirim geçmişi ve zil rozeti

### v1.5
- [ ] Biyometrik kilit: açılışta ve 5 dk arka plandan sonra
- [ ] Koyu tema: tüm ekranlar okunaklı (özellikle diyaloglar, takvim, grafikler)
- [ ] İngilizce: ayarlardan değişince tüm ekranlar ve tarih biçimleri
- [ ] Kısayollar: ikona uzun bas → QR / konum / bekleyen talepler
- [ ] Ana ekran widget'ı ekleme ve güncellenme
- [ ] Uçak modunda dashboard: alt bantta "Çevrimdışı — HH:mm itibarıyla"
- [ ] Oturum kapatınca widget "Oturum açın", kısayollar kalkıyor

### Geçiş
- [ ] 1.0.3 kurulu cihaza üzerine kurulum: oturum korunuyor (flutter_secure_storage 10)
