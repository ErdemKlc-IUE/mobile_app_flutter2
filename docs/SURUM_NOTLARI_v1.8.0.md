# OnlinePDKS v1.8.0 (build 14) sürüm notları

Fazla mesai katılım anketi. Firebase/FCM kullanılmaz; anketler periyodik kontrolle bulunur. Sunucuda anket uç noktaları yoksa (404) yeni kartlar ve ekranlar görünmez.

## Değişiklikler

1. Patron: Fazla Mesai Anketleri (Patron Paneli > Fazla Mesai Anketleri)
   - Liste: Açık / Kapanan; her satırda mesai günü ve saati, son cevap zamanı, kontenjan, "Katılacak · Katılamayacak · Yanıtsız" sayıları.
   - Yeni anket: başlık, mesai günü, başlangıç ve bitiş saati, son cevap zamanı, kontenjan (isteğe bağlı), açıklama (isteğe bağlı), alıcılar (Tüm personel ya da departman/kişi seçimi; sunucu önizlemesinden alıcı sayısı).
   - Doğrulamalar: başlık boş olamaz; başlangıç ve bitiş aynı olamaz (gece yarısını aşan mesai geçerlidir); son cevap zamanı gelecekte ve en geç mesai başlangıcında olmalı; kontenjan en az 1. Son cevap zamanına 1 saatten az varsa uyarı gösterilir. Mesai günü ya da başlangıç saati değişince son cevap zamanı aynı uzaklıkta kayar.
   - Ayrıntı: sayılar, kontenjan çubuğu, kişi listesi (Tümü / Katılacak / Katılamayacak / Yanıtsız / Uyuşmazlık), cevap zamanı, kaç kez değiştirdiği, notu. Mesai günü bittikten sonra sunucunun hesapladığı gerçekleşen çıkış saati ve uyuşmazlık ("Katılacağım dedi, erken çıktı" / "Katılamayacağım dedi, kaldı") gösterilir.
   - "Anketi kapat" (onaylı). PDF/Excel dışa aktarma (dışa aktarma izinlerine uyar).
   - "Yanıtsızlara hatırlat": sunucu hatırlatmayı anlık bildirimle gönderir. Sunucuda anlık bildirim tanımlı değilse (`PUSH_UNAVAILABLE`) açıklama gösterilir ve düğme o cihazda bir daha görünmez; hatırlatmayı personelin uygulaması kendiliğinden yapar (madde 3).
2. Personel
   - Cevaplanabilir anketler Personel Paneli'nin üstünde kart olarak görünür (cevaplanmamış sarı, cevaplanmış mavi; mesai zamanı, son cevap ve kalan süre).
   - Cevap ekranı: Katılacağım / Katılamayacağım, isteğe bağlı not. Son cevap saatine kadar cevap değiştirilebilir. Anket kapandıysa cevap verilemez (`POLL_CLOSED`).
   - Personel Paneli > Mesai Anketleri: açık ve kapanan tüm anketler ve verilen cevaplar.
   - `overtime_polls` ekran yetkisi kapalıysa kart, menü ve bildirim üretilmez, sunucuya sorulmaz. Yetki ekranına "Fazla mesai anketleri" anahtarı eklendi.
3. Bildirimler (`lib/services/poll_service.dart`)
   - Arka plan kontrolü yeni, cevaplanmamış anketi görünce bir kez bildirir. Android'de bildirimde "Katılacağım" ve "Katılamayacağım" düğmeleri vardır: düğme uygulamayı açar, cevabı gönderir ve sonucu gösterir; gönderilemezse cevap ekranı açılır. Bildirimin kendisine dokunmak cevap ekranını açar. iOS'ta düğme yoktur.
   - Son cevap saatine 1 saat kala anket hâlâ cevaplanmamışsa bir kez hatırlatılır.
   - Uygulama açıkken görülen anket için bildirim yerine kart gösterilir. Ayarlar > Bildirimler > "Yönetici mesajları" anahtarı anket bildirimlerini de kapatır.

## Sınırlar

- Bildirim Android'de yaklaşık 15 dakika içinde (üretici pil yönetimi geciktirebilir), iPhone'da uygulama açıldığında ya da iOS arka plan yenilemesi çalıştığında gelir. Son cevap zamanı buna göre seçilmeli.
- Karttaki kalan süre ekran çizildiğinde hesaplanır; saniye saniye güncellenmez.
- Patron ana ekranındaki kartta açık anket sayısı rozeti yok.

## Testler

- `test/polls_test.dart`: anket ve ayrıntı modelleri, yeni anket doğrulaması ve sunucu gövdesi, bildirim yükü, bildirim kuralları (yeni anket bir kez, ön planda görülen bildirilmez, 1 saat kala tek hatırlatma, cevaplanana hatırlatma yok), süre dolunca listeden düşme, yetki ve 404 davranışı.
- `test/screens_test.dart`: anket listesi, yeni anket, anket ayrıntısı (patron), anketlerim, cevap ekranı (cevapsız ve cevaplı), kartlı Personel Paneli; açık/koyu tema ve büyük yazıda.

## Cihazda kontrol edilecekler (test tüneli)

- Patron: anket oluştur (tek kişiye, departmana, kontenjanlı). Sunucu yeni anketi 400 ile reddederse ilk bakılacak yer saat biçimi: uygulama `start_time` ve `end_time` alanlarını `HH:mm:ss` gönderiyor.
- Personel: kartın çıkması, cevap verme, cevabı değiştirme, not; patron ayrıntısında cevabın ve "kez değiştirdi" bilgisinin görünmesi.
- Uygulama arka plandayken anket bildirimi; bildirimdeki "Katılacağım" düğmesiyle cevabın kaydedilmesi.
- Son cevap saatine 1 saatten az kala hatırlatma bildirimi.
- "Anketi kapat" sonrası personelin cevap verememesi; son cevap saati geçince anketin Kapanan listesine düşmesi.
- "Yanıtsızlara hatırlat": beklenen sonuç "anlık bildirim tanımlı değil" açıklaması.
- Mesai gününün ertesi günü ayrıntıda gerçekleşen çıkış saatleri ve uyuşmazlık işaretleri.
- PDF ve Excel çıktısı.
