# OnlinePDKS v1.7.0 (build 13) sürüm notları

Personele mesaj. Firebase/FCM kullanılmaz; yeni mesajlar periyodik kontrolle bulunur. Sunucuda mesaj uç noktaları yoksa (404) yeni kartlar ve ekranlar görünmez.

## Değişiklikler

1. Patron: Personele Mesaj (Patron Paneli > Personele Mesaj)
   - Gönderilenler listesi: başlık, tarih, "okuyan / toplam", önemli etiketi; web panelinden gönderilenler "Web paneli" notuyla görünür.
   - Yeni mesaj: hazır mesajlar (sunucudaki şablonlar; yoksa yerleşik üç şablon), başlık (120), metin (4000), alıcılar (Tüm personel ya da seçerek: departman ve kişi çoklu seçimi, Türkçe arama), "Önemli mesaj" anahtarı.
   - Göndermeden önce sunucu önizlemesiyle alıcı sayısı gösterilir; alıcı yoksa Gönder kapalıdır. Gönderimden önce onay sorulur.
   - Mesaj ayrıntısı: metin, okunma çubuğu, kişi listesi (Tümü / Okuyanlar / Okumayanlar) ve okunma zamanı.
   - Personel Profili'nde "Mesaj gönder" kısayolu (kişi seçili gelir).
   - Sunucunun `no_push_count` değeri FCM olmadığı için tüm alıcıları kapsar; uyarı olarak gösterilmez. Yerine gecikme notu yazılır: bildirim Android'de yaklaşık 15 dakika içinde, iPhone'da uygulama açıldığında ulaşır.
2. Personel: Mesajlar
   - Zil simgesi artık Mesajlar ekranını açar ve okunmamış mesaj sayısını gösterir. Yerel bildirim geçmişi Ayarlar > Bildirimler altında.
   - Liste (okunmamış noktası, önemli etiketi, 50'şer sayfa), mesaj ayrıntısı. Açılan mesaj okundu sayılır; bağlantı yoksa okundu bilgisi kuyruğa alınır ve sonraki kontrolde gönderilir.
   - Okunmamış önemli mesaj varsa Personel Paneli'nin üstünde kart olarak görünür.
   - Ayarlar > Bildirimler > "Yönetici mesajları": yeni mesaj bildirimini açar/kapatır.
   - `messages` ekran yetkisi kapalıysa zil eski davranışına döner, kart ve bildirim üretilmez, sunucuya sorulmaz. Yetki ekranına "Mesajlar" anahtarı eklendi.
3. Yeni mesaj kontrolü (`lib/services/message_service.dart`)
   - Uygulama açıldığında, öne geldiğinde, Mesajlar ekranında ve arka plan kontrolünde `personel/messages` okunur.
   - Arka planda bulunan yeni mesaj için "Yönetici mesajları" kanalında yerel bildirim; üçten fazla yeni mesajda tek özet bildirimi. Aynı mesaj iki kez bildirilmez; ilk kurulumda eski mesajlar bildirim üretmez. Uygulama açıkken gelen mesaj bildirim yerine rozet ve kartla gösterilir.
4. Cihaz kaydı (`personel/device-token`, `patron/device-token`)
   - Her girişte ve en fazla günde bir gönderilir: `push_provider: none`, sürüm, Google Play Hizmetleri, kurulum kaynağı, üretici, model, işletim sistemi. Patron çıkışında kayıt silinir. Web panelindeki cihaz listesini besler.
5. iOS: arka plan yenilemesi (BGAppRefreshTask)
   - `Info.plist`: `BGTaskSchedulerPermittedIdentifiers` (`tr.com.onlinepdks.mobile.refresh`), `UIBackgroundModes: fetch`. `AppDelegate.swift`: `WorkmanagerPlugin` kaydı.
   - Zamanı iOS belirler; 15 dakika yalnız alt sınırdır ve çalışma garanti değildir. Uygulama öne geldiğinde kontrol sürer.

## Sınırlar

- Anlık bildirim yok. Android'de üretici pil yönetimi arka plan kontrolünü durdurabilir (Ayarlar > Cihaz > "Bildirimler gecikiyor mu?"). Acil duyuru için tek kanal olarak kullanılmamalı.
- Okunmamış sayısı son 50 mesaj üzerinden hesaplanır.
- iOS tarafındaki değişiklikler derlenip denenmedi (bkz. aşağıdaki liste).

## Testler

- `test/messages_test.dart`: mesaj modelleri, alıcı gövdesi, yeni mesaj bildirimi kuralları (ilk çalışma, tekrar bildirmeme, özet bildirimi), okundu kuyruğu, yetki ve 404 davranışı, cihaz kaydı gövdesi.
- `test/screens_test.dart`: Mesajlar, mesaj ayrıntısı, gönderilenler, yeni mesaj, alıcı seçici, mesaj ayrıntısı (patron) açık/koyu tema ve büyük yazıda.

## Cihazda kontrol edilecekler (test tüneli)

- Patrondan tek kişiye ve departmana mesaj; alıcı sayısı önizlemesi ve gönderim.
- Personelde: uygulama açıkken rozet ve önemli mesaj kartı; uygulama arka plandayken en geç bir sonraki kontrolde bildirim; bildirime dokununca Mesajlar ekranı.
- Mesaj açılınca patron ayrıntısında "Okundu" görünmesi.
- Web panelinden gönderilen mesajın personelde ve patron listesinde görünmesi.
- Yetki ekranından bir personelin "Mesajlar" yetkisini kapatınca zil ve kartın eski hâline dönmesi; o kişinin alıcı sayısından düşmesi.
- Web panelindeki cihaz listesinde cihazın görünmesi.
- iOS: Xcode derlemesi (`import workmanager_apple`, AppDelegate değişikliği), Signing & Capabilities altında Background Modes > Background fetch; uygulama açılınca mesajın gelmesi.
