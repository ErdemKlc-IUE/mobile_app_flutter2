class AppStrings {
  // Ortak
  static const String appName = 'OnlinePDKS';
  static String welcome(String name) => 'Hoş geldiniz, $name';
  static const String errorConnection = 'Bağlantı hatası';
  static const String errorNoInternet = 'İnternet bağlantısı yok';
  static const String errorNoInternetLong =
      'İnternet bağlantısı yok. Lütfen bağlantınızı kontrol edin.';
  static String errorServer(int code) => 'Sunucu hatası (HTTP $code)';
  static const String errorSubmitFailed = 'Talep gönderilemedi';
  static const String errorSessionExpired =
      'Oturumunuz sona erdi, lütfen tekrar giriş yapın';
  static const String checkinSuccess = 'Giriş / Çıkış Kaydı Gönderildi.';
  static const String tabNewRequest = 'Yeni Talep';
  static const String tabHistory = 'Geçmiş Talepler';

  // Durum
  static const String statusApproved = 'Onaylandı';
  static const String statusRejected = 'Reddedildi';
  static const String statusPending = 'Bekliyor';

  // Login
  static const String modulePatron = 'Patron Modülü';
  static const String modulePersonel = 'Personel Modülü';
  static const String errorCompanyCodeRequired = 'Şirket kodu gerekli';
  static const String errorCardNoRequired = 'Personel kart no gerekli';
  static const String deviceRestrictionTitle = 'Cihaz Kısıtlaması';
  static const String deviceRestrictionMessage =
      'Bu cihaz başka bir personele kayıtlıdır veya bu hesap başka bir cihaza bağlıdır. Lütfen yöneticinize başvurun.';

  // Toolbar
  static const String titleLocationCheckin = 'Konum ile Giriş/Çıkış';
  static const String titleQrCheckin = 'QR + Konum Giriş/Çıkış';
  static const String titleAttendanceReport = 'Giriş-Çıkış Raporu';
  static const String titleLeaveRequest = 'İzin Talebi';
  static const String titleAdvanceRequest = 'Avans Talebi';
  static const String titleMonthlyOvertime = 'Aylık Mesai Bilgisi';
  static const String titlePersonnelDetail = 'Personel Bilgi Kartı';
  static const String titleLateEarly = 'Fazla Mesai / Eksik Mesai';
  static const String titleAnnualLeave = 'Yıllık İzin Talepleri';
  static const String titleDailyLeave = 'Günlük İzin Talepleri';
  static const String titleHourlyLeave = 'Saatlik İzin Talepleri';
  static const String titleAdvanceApproval = 'Avans Talepleri';

  // Konum
  static const String locationReady = 'Konum hazır';
  static const String locationNotReady = 'Konum henüz alınamadı';
  static const String locationPermissionRequired = 'Konum izni gerekli';
  static const String locationWaiting = 'Konum bekleniyor…';
  static const String locationMockDetected = 'Sahte konum tespit edildi!';

  // QR
  static const String tabQrScan = 'QR Okut';
  static const String tabQrGenerate = 'QR Oluştur';
  static const String qrScannedProcessing = 'QR okundu — işleniyor…';
  static const String qrOperationComplete = 'İşlem tamamlandı';
  static const String qrGenerateFailed = 'QR oluşturulamadı';
  static String qrTimerValidity(int sec) => 'Geçerlilik: $sec sn';
  static const String qrTimerExpired = 'Süre doldu — yeniden oluşturun';
  static const String cameraStartFailed = 'Kamera başlatılamadı';
  static const String cameraLocationPermRequired =
      'Kamera ve konum izni gerekli';

  // İzin
  static const String leaveRequestSent = 'İzin talebi gönderildi';
  static const String errorStartDateRequired = 'Başlangıç tarihi seçin';
  static const String errorEndDateRequired = 'Bitiş tarihi seçin';
  static const String errorTimeRangeRequired = 'Saat aralığı seçin';

  // Avans
  static const String advanceRequestSent = 'Avans talebi gönderildi';
  static const String errorAmountRequired = 'Tutar girin';
  static const String errorAmountInvalid = 'Geçerli bir tutar girin';
  static const String errorAmountPositive = 'Tutar sıfırdan büyük olmalı';
  static const String advanceHistoryEmpty = 'Henüz avans talebi bulunmuyor';

  // Rapor
  static const String tabDaily = 'Günlük';
  static const String tabWeekly = 'Haftalık';

  // Onay
  static const String tabPending = 'Bekleyen';
  static const String tabApproved = 'Onaylanan';
  static const String tabRejected = 'Reddedilen';
  static const String emptyPending = 'Bekleyen talep bulunmuyor';
  static const String emptyApproved = 'Onaylanan talep bulunmuyor';
  static const String emptyRejected = 'Reddedilen talep bulunmuyor';
  static const String confirmApproveTitle = 'Onay';
  static const String confirmRejectTitle = 'Red';
  static const String confirmApproveLeave =
      'Bu izin talebini onaylamak istiyor musunuz?';
  static const String confirmRejectLeave =
      'Bu izin talebini reddetmek istiyor musunuz?';
  static const String confirmApproveAdvance =
      'Bu avans talebini onaylamak istiyor musunuz?';
  static const String confirmRejectAdvance =
      'Bu avans talebini reddetmek istiyor musunuz?';
  static const String tabOvertime = 'Fazla Mesai';
  static const String tabUndertime = 'Eksik Mesai';
  static const String emptyOvertime = 'Dün fazla mesai yapan personel yok';
  static const String emptyUndertime = 'Dün eksik mesaisi olan personel yok';

  // Dashboard
  static const String allDepartments = 'Tüm Departmanlar';
  static const String logoutTitle = 'Çıkış';
  static const String logoutMessage =
      'Oturumu kapatmak istediğinize emin misiniz?';
  static const String btnYes = 'Evet';
  static const String btnCancel = 'İptal';
  static const String btnOk = 'Tamam';

  // Puantaj
  static const String puantajTitle = 'Puantaj Hesapla';
  static const String puantajCalculating = 'Puantaj hesaplanıyor…';
  static const String puantajSuccess = 'Puantaj başarıyla hesaplandı';
  static const String puantajFailed = 'Puantaj hesaplanamadı';

  // Personel Detay
  static const String personnelListTitle = 'Personel Listesi';
  static const String deviceResetOption = 'Cihaz Kaydını Sıfırla';
  static String deviceResetMessage(String name) =>
      '$name adlı personelin cihaz kaydı silinecek.\n\nPersonel bir sonraki girişte yeni cihazına otomatik kaydedilecektir.\n\nDevam etmek istiyor musunuz?';
  static String deviceResetSuccess(String name) =>
      '$name — cihaz kaydı sıfırlandı';
  static const String deviceResetFailed = 'İşlem başarısız';

  // Değerlendirme Pop-up
  static const String ratingTitle = 'Bizi Değerlendirin';
  static const String ratingMessage =
      'OnlinePDKS\'i beğendiyseniz mağazada kısa bir değerlendirme bırakır mısınız? Görüşleriniz uygulamayı geliştirmemize yardımcı oluyor.';
  static const String ratingRate = 'Değerlendir';
  static const String ratingClose = 'Kapat';
  static const String ratingStoreOpenFailed = 'Mağaza sayfası açılamadı';

  // İzin tarih doğrulama
  static const String errorPastDate =
      'Geçmiş tarihli izin talebi oluşturulamaz';
  static const String errorPastTime = 'Geçmiş saat seçilemez';
  static const String errorEndBeforeStart =
      'Bitiş tarihi başlangıç tarihinden önce olamaz';
  static const String errorEndTimeBeforeStart =
      'Bitiş saati başlangıç saatinden sonra olmalıdır';

  // İçerideki personel
  static const String insideNowLabel = 'Şu an içeride';
  static const String insidePersonSuffix = 'kişi';
  static const String insideOnlyFilter = 'Sadece içeridekiler';
  static const String insideBadge = 'İçeride';
  static const String emptyInsideList = 'Şu an içeride personel yok';

  // ══════ v1.1: Giriş-çıkış sonucu ve mükerrer kayıt koruması ══════
  static const String checkinInRecorded = 'Giriş kaydedildi';
  static const String checkinOutRecorded = 'Çıkış kaydedildi';
  static const String checkinRecorded = 'Kaydınız alındı';
  static const String checkinFailedTitle = 'İşlem başarısız';
  static const String checkinFailedGeneric =
      'Giriş/çıkış kaydı oluşturulamadı. Lütfen tekrar deneyin.';
  static const String checkinVerifiedNote =
      'Bağlantı kesildi ancak kaydınızın sunucuya ulaştığı doğrulandı.';
  static const String checkinVerifying =
      'Bağlantı kesildi. Kaydınız kontrol ediliyor…';
  static const String checkinNotVerified =
      'Yanıt alınamadı ve kaydınız raporda görünmüyor. Tekrar deneyebilirsiniz; '
      'önce Giriş-Çıkış Raporu\'nu kontrol etmeniz önerilir.';
  static const String checkinVerifyFailed =
      'Yanıt alınamadı ve kaydın sunucuya ulaşıp ulaşmadığı doğrulanamadı. '
      'Tekrar denemeden önce Giriş-Çıkış Raporu\'nu kontrol edin.';
  static const String checkinOpenReport = 'Raporu aç';
  static const String checkinWaitTitle = 'Lütfen bekleyin';
  static String checkinWaitMessage(String at, int seconds) =>
      'Son işleminiz $at\'de kaydedildi. Yeni işlem için $seconds sn bekleyin.';
  static const String checkinDuplicateQrTitle = 'Bu QR az önce okutuldu';
  static String checkinDuplicateQrMessage(String at, int seconds) =>
      'Bu QR kod ile $at\'de işlem yapıldı. Aynı kodu tekrar okutmak için '
      '$seconds sn bekleyin.';
  static const String checkinConfirmTitle = 'Yeni işlem onayı';
  static String checkinConfirmRecent(String at, String? direction) {
    final last = direction == 'in'
        ? 'Giriş'
        : direction == 'out'
            ? 'Çıkış'
            : 'giriş/çıkış';
    final next = direction == 'in'
        ? 'Çıkış'
        : direction == 'out'
            ? 'Giriş'
            : 'yeni bir kayıt';
    return 'Son işleminiz $at $last. Yeni işlem $next olarak kaydedilebilir. '
        'Devam edilsin mi?';
  }

  static String checkinConfirmAmbiguous(String at) =>
      '$at\'deki işleminizin yanıtı alınamamıştı; kayıt oluşmuş olabilir. '
      'Tekrar göndermek mükerrer kayıt oluşturabilir. Devam edilsin mi?';
  static const String checkinConfirmProceed = 'Devam et';
  static const String btnRetry = 'Tekrar dene';
  static const String btnClose = 'Kapat';

  // ══════ v1.1: Bugün kartı ══════
  static const String todayTitle = 'Bugün';
  static const String todayInside = 'İçeride';
  static const String todayOutside = 'Dışarıda';
  static const String todayCheckIn = 'Giriş';
  static const String todayCheckOut = 'Çıkış';
  static const String todayWorked = 'Çalışma';
  static const String todayWorkingNow = 'Süre (devam ediyor)';
  static const String todayNoRecord = 'Bugün için henüz kayıt yok.';

  // ══════ v1.1: Hata durumları ══════
  static const String errorLoadFailed = 'Veriler yüklenemedi.';
  static const String errorGeneric =
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
  static String versionLabel(String v) => 'v$v © 2026 Online PDKS';

  // ══════ v1.2: Patron ekranları ══════
  static const String btnApprove = 'Onayla';
  static const String btnReject = 'Reddet';
  static const String btnReset = 'Sıfırla';
  static const String approvalNoteHint = 'Not (isteğe bağlı)';
  static const String rejectNoteHint = 'Red gerekçesi (isteğe bağlı)';
  static const String lateEarlyDefaultDay = 'Son gün (dün)';
  static const String previousDay = 'Önceki gün';
  static const String nextDay = 'Sonraki gün';
  static const String pickDate = 'Tarih seç';
  static const String emptyOvertimeDay =
      'Bu gün fazla mesai yapan personel yok';
  static const String emptyUndertimeDay =
      'Bu gün eksik mesaisi olan personel yok';
  static const String searchPersonnelHint = 'Personel ara';
  static const String sortTitle = 'Sırala';
  static const String sortByName = 'Ada göre';
  static const String sortByCheckIn = 'Giriş saatine göre';
  static const String sortByStatus = 'Duruma göre';
  static const String profileAttendanceSubtitle =
      'Günlük ve haftalık giriş-çıkışlar';
  static const String profileOvertimeSubtitle = 'Aylık çalışma ve mesai özeti';
  static const String profileLeaveHistory = 'İzin Geçmişi';
  static const String profileLeaveSubtitle = 'Personelin izin talepleri';
  static const String profileAccessNote =
      'Raporlar açılmazsa sunucu, patron hesabıyla diğer personelin '
      'raporlarına erişime izin vermiyor demektir.';
  static const String titlePendingRequests = 'Bekleyen Talepler';
  static String seeAllPending(int n) => 'Tümü ($n)';
  static const String kindAll = 'Tümü';
  static const String kindAnnual = 'Yıllık';
  static const String kindDaily = 'Günlük';
  static const String kindHourly = 'Saatlik';
  static const String kindAdvance = 'Avans';
  static const String titleLeaveCalendar = 'İzin Takvimi';
  static const String leaveCalendarSubtitle =
      'Onaylanmış izinler aylık görünümde';
  static const String today = 'Bugün';
  static String leaveCalendarDayTitle(String day, int n) =>
      '$day — $n kişi izinli';
  static const String leaveCalendarEmptyDay = 'Bu gün izinli personel yok.';

  // ══════ v1.3: Self-servis ve raporlar ══════
  static const String remainingLeaveLabel = 'Kalan yıllık izin hakkınız';
  static String daysValue(String v) => '$v gün';
  static const String exportPdf = 'PDF olarak paylaş';
  static const String pdfFailed = 'PDF oluşturulamadı';
  static const String pdfCreatedAt = 'Oluşturma';
  static const String pdfDate = 'Tarih';
  static const String pdfDay = 'Gün';
  static const String pdfWork = 'Çalışma';
  static const String pdfOvertime = 'Mesai';
  static const String pdfStatus = 'Durum';
  static const String pdfItem = 'Kalem';
  static const String pdfValue = 'Değer';
  static const String pdfName = 'Ad Soyad';
  static const String pdfDepartment = 'Departman';
  static const String pdfType = 'Tür';
  static const String pdfPlanned = 'Planlanan';
  static const String pdfActual = 'Gerçekleşen';
  static const String pdfDiffMin = 'Fark (dk)';
  static const String statTotalHours = 'Toplam Saat';
  static const String statOvertimeHours = 'Mesai Saat';
  static const String statWorkDays = 'İş Günü';
  static const String statAbsent = 'Devamsız';
  static const String statLate = 'Geç Gelme';
  static const String statEarly = 'Erken Çıkma';
  static const String chartSixMonths = 'Son 6 ay';
  static const String chartWeekHours = 'Bu hafta günlük çalışma (saat)';

  // ══════ v1.4: Bildirimler ve ayarlar ══════
  static const String titleSettings = 'Ayarlar';
  static const String settingsNotifications = 'BİLDİRİMLER';
  static const String settingsNewRequests = 'Yeni talep bildirimleri';
  static const String settingsRequestResults = 'Talep sonucu bildirimleri';
  static const String settingsRequestNotifNote =
      'Yaklaşık 15 dakikada bir kontrol edilir; anlık değildir.';
  static const String settingsRequestNotifNoteIos =
      'iOS\'ta talepler uygulama açıldığında kontrol edilir.';
  static const String settingsReminders = 'HATIRLATICILAR';
  static const String settingsReminderIn = 'Giriş hatırlatıcısı';
  static const String settingsReminderOut = 'Çıkış hatırlatıcısı';
  static const String settingsReminderTime = 'Saat';
  static const String settingsReminderNote =
      'O gün giriş/çıkış yaptıysanız hatırlatma gönderilmez. '
      'Pil tasarrufu nedeniyle birkaç dakika gecikebilir.';
  static const String settingsAbout = 'HAKKINDA';
  static const String settingsVersion = 'Sürüm';
  static const String dayMon = 'Pzt';
  static const String dayTue = 'Sal';
  static const String dayWed = 'Çar';
  static const String dayThu = 'Per';
  static const String dayFri = 'Cum';
  static const String daySat = 'Cmt';
  static const String daySun = 'Paz';
  static const String notifPermissionDenied =
      'Bildirim izni verilmedi. Telefon ayarlarından açabilirsiniz.';
  static const String titleNotificationHistory = 'Bildirimler';
  static const String notifHistoryEmpty = 'Henüz bildirim yok';
  static const String notifClear = 'Temizle';
  static const String notifClearConfirm = 'Bildirim geçmişi silinsin mi?';
  static const String notifChannelReminders = 'Hatırlatıcılar';
  static const String notifChannelRemindersDesc =
      'Giriş ve çıkış hatırlatmaları';
  static const String notifChannelRequests = 'Talepler';
  static const String notifChannelRequestsDesc =
      'İzin ve avans talebi bildirimleri';
  static const String reminderInTitle = 'Giriş yapmayı unutmayın';
  static const String reminderInBody = 'Bugün henüz giriş kaydınız görünmüyor.';
  static const String reminderOutTitle = 'Çıkış yapmayı unutmayın';
  static const String reminderOutBody =
      'Mesai bitiminde çıkış kaydı oluşturun.';
  static const String notifNewRequestsTitle = 'Yeni talep';
  static String notifNewRequestsBody(int fresh, int total) =>
      '$fresh yeni talep onay bekliyor (toplam $total).';
  static const String notifRequestApproved = 'Talebiniz onaylandı';
  static const String notifRequestRejected = 'Talebiniz reddedildi';
}
