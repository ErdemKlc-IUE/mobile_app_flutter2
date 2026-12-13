# OnlinePDKS v1.6.0 (build 12) sürüm notları

Sunucudaki yeni mobil API'lerin (app-config, screen-policy, tekrar koruması) uygulama tarafı. Yeni uç noktaları olmayan sunucuda (firma veritabanında `MobileApiConfig` tablosu yoksa 404 döner) uygulama v1.5.1 gibi davranır; yeni kartlar görünmez.

## Değişiklikler

1. Sunucu ayarları (`personel/app-config`, `patron/app-config`)
   - Girişte, uygulama öne geldiğinde ve en fazla 5 dakikada bir okunur; son başarılı yanıt cihazda saklanır (firma + rol + personel bazında). Sunucuya ulaşılamazsa son bilinen ayarlar kullanılır.
   - `lib/models/app_config.dart`, `lib/services/app_config_service.dart`.
2. Personel ekran yetkileri
   - Yöneticinin kapattığı ekranlar Personel Paneli'nde görünmez: konum ile giriş, QR ile giriş, giriş-çıkış raporu (Bugün kartı dahil), izin talebi, avans talebi, aylık mesai. İki giriş yöntemi de kapalıysa "giriş-çıkışınız cihazdan yapılır" bilgisi gösterilir.
   - Kısayollar, ana ekran widget'ı, bildirim tıklamaları ve arka plan kontrolü de yetkiye uyar. Ekran açıkken yetki kapanırsa ekran kapanır. Sunucu `SCREEN_DISABLED` dönerse ayarlar hemen yenilenir.
3. Patron: Personel Yetkileri ekranı (Patron Paneli > Personel Yetkileri)
   - Firma, departman ve personel kapsamında ekranları ve PDF/Excel dışa aktarmayı aç/kapat. Her satırda değerin nereden geldiği (varsayılan, firma, departman, personel) yazar; "Varsayılana dön" ile üst kapsamdaki değere dönülür. Kaydetmeden önce değişiklik özeti gösterilir; kaydedince etkilenen personel sayısı bildirilir.
   - Personel Profili'nde "Ekran yetkileri" kartı ve "Düzenle" kısayolu. Profildeki rapor kısayolları kaldırıldı: sunucu `personel/*` raporlarını yalnız personelin kendi oturumuna veriyor (patron 403 alıyor).
   - Mesaj ve mesai anketi anahtarları (v1.7, v1.8) bu ekranda henüz gösterilmiyor.
4. Tekrar koruması süreleri sunucudan
   - 60 sn / 2 dk / 10 dk sabitleri kaldırıldı; `checkin_guard` değerleri kullanılır (sunucu ayarı yoksa aynı varsayılanlar). Personel değiştiremez.
   - Sunucu `409 DUPLICATE_CHECKIN` dönerse: `retry_after_sec` varsa bekleme bilgisi, `requires_confirmation` varsa onay sorusu gösterilir; onayda istek `confirmed_last_at` ile yeniden gönderilir.
5. Dışa aktarma: PDF yanında Excel (.xlsx)
   - Giriş-Çıkış Raporu, Aylık Mesai, Personel Detay listesi, Geç/Erken listesi. Yönetici izin verdiyse PDF/Excel menüsü, yalnız biri açıksa tek düğme, ikisi de kapalıysa düğme yok.
   - `excel` paketi `archive` 4.x ile uyumsuz olduğu için XLSX dosyası uygulama içinde yazılıyor (`lib/utils/xlsx_writer.dart`): başlık satırı kalın ve sabit, dakika/saat sütunları sayı, Türkçe karakterler korunur.
6. Güncelleme: zorunlu güncelleme yok, bilgilendirme kartı var
   - Sunucu `update.latest_build` bildirir ve değer kurulu derlemeden büyükse ana ekranlarda "Yeni sürüm hazır" kartı çıkar. Kapatılabilir; aynı sürüm için 24 saat gizlenir. Hiçbir ekranı engellemez.
   - "Güncelle" kurulum kaynağına göre yönlendirir: Google Play (uygulama içi esnek güncelleme, olmazsa mağaza sayfası), Huawei AppGallery, App Store, elle kurulum (sunucunun verdiği `apk_url`, yalnız https). Elle kurulumda `apk_url` yoksa düğme gösterilmez.
   - Play dışından kurulan sürümde Play Core çağrılmaz (önceden "uygulamayı Play'den edinin" ekranı açılabiliyordu).
7. Google Play Hizmetleri olmayan cihazlar
   - Konum: bu cihazlarda doğrudan cihazın konum yöneticisi kullanılır. Canlı konum 20 sn içinde gelmezse en fazla 2 dakikalık son bilinen konum kullanılır (sahte konum kabul edilmez); ekranda "Son bilinen konum kullanılıyor" yazar.
   - Ayarlar > Cihaz > "Cihaz uyumluluğu": Google Play Hizmetleri, kurulum kaynağı, cihaz, işletim sistemi, sürüm, sunucu ayarları, son arka plan kontrolü. Sağ üstteki düğme bu bilgileri metin olarak paylaşır (destek için).
   - Ayarlar > Cihaz > "Bildirimler gecikiyor mu?": pil optimizasyonu ve otomatik başlatma adımları, ilgili sistem ayarlarını açan düğmeler. Android'de arka plan kontrolü 24 saatten uzun süredir çalışmadıysa ana ekranda uyarı kartı çıkar.
8. Devam durumu rozetleri
   - Sunucu `status` alanını veritabanındaki metinle gönderiyor ("OK", "Çıkış Eksik", "DEVAMSIZLIK", "HAFTA TATILI" ...). Bunlar artık tanınıp çevriliyor ve renkleniyor; tanınmayan metin gri rozetle olduğu gibi gösterilir. PDF/Excel çıktılarında da aynı adlar kullanılır.
9. Hata mesajları: sunucunun `{code, message}` gövdesi okunur; bilinen kodlar için uygulamanın kendi metni, diğerlerinde sunucu mesajı gösterilir.

## Android tarafı

- `AndroidManifest.xml`: `<queries>` (Google Play Hizmetleri paketi; https, market, appmarket bağlantıları).
- `MainActivity.kt`: `isGmsAvailable`, `openBatterySettings`, `openAppSettings`.
- Yeni doğrudan bağımlılıklar: `archive`, `url_launcher` (ikisi de zaten dolaylı olarak projedeydi).

## Bu sürümde olmayanlar

- Firebase/FCM anlık bildirim yok (kapsam dışı). Bildirimler Android'de yaklaşık 15 dakikalık arka plan kontrolüyle, iOS'ta uygulama açıldığında üretilir.
- iOS'ta arka planda periyodik kontrol eklenmedi (v1.7 ile değerlendirilecek).
- Mesajlar (v1.7) ve mesai anketleri (v1.8).

## Testler

- `test/app_config_test.dart`: ayar ayrıştırma, önbellek, 404 davranışı, yetki çözümleme.
- `test/check_in_guard_test.dart`: sunucudan gelen sürelerle koruma.
- `test/xlsx_writer_test.dart`: XLSX yapısı, kaçış karakterleri, Türkçe; üretilen dosya ayrıca openpyxl ile açılıp doğrulandı.
- `test/v16_units_test.dart`: durum eşlemesi, güncelleme kartı kuralları, kurulum kaynağı, son bilinen konum, arka plan uyarısı.
- `test/screens_test.dart`: yeni ekranlar ve durumlar (yetki ekranı, kısıtlı personel paneli, eski sunucu, güncelleme kartı, dışa aktarma kapalı, pil yardımı, cihaz uyumluluğu) açık/koyu tema ve büyük yazıda.

## Cihazda kontrol edilecekler (test tüneli)

Otomatik testler sahte veriyle çalışır; aşağıdakiler gerçek cihaz ve sunucu ister.

- Patron: Personel Yetkileri'nde bir personelin QR girişini kapat; personel hesabında kart kayboluyor mu (uygulamayı öne getirince).
- Personel: art arda iki giriş denemesi; sunucunun 409 yanıtında bekleme/onay diyaloğu ve onaydan sonra kaydın oluşması. (Onay isteğindeki alan adı sunucu modelinde doğrulanamadı; uygulama `confirmed_last_at` ve `confirmedLastAt` alanlarını birlikte gönderiyor.)
- PDF ve Excel paylaşımı; Excel dosyasının telefonda ve bilgisayarda açılması.
- Sunucuda `LatestBuild` 12'den büyük yapılınca güncelleme kartı ve "Güncelle" yönlendirmesi (APK kurulumunda `apk_url`).
- Google Play Hizmetleri olmayan bir cihazda konum ile giriş ve "Cihaz uyumluluğu" ekranı.
- "Pil ayarlarını aç" düğmesi (Xiaomi/Huawei gibi cihazlarda farklı ekran açılabilir).
