import 'package:flutter/widgets.dart';

/// Uygulama metinleri (Türkçe / İngilizce).
///
/// Dil [AppStrings.isEnglish] ile seçilir; değişince uygulama yeniden çizilir.
/// Metinler getter olduğu için `const` ifadelerde kullanılamaz.
class AppStrings {
  /// true: İngilizce, false: Türkçe
  static bool isEnglish = false;

  static String _t(String tr, String en) => isEnglish ? en : tr;

  /// intl / tarih biçimleri için yerel ayar
  static String get dateLocale => isEnglish ? 'en_US' : 'tr_TR';
  static Locale get locale =>
      isEnglish ? const Locale('en', 'US') : const Locale('tr', 'TR');

  // Ortak
  static String get appName => _t('OnlinePDKS', 'OnlinePDKS');
  static String get errorConnection =>
      _t('Bağlantı hatası', 'Connection error');
  static String get errorNoInternet =>
      _t('İnternet bağlantısı yok', 'No internet connection');
  static String get errorNoInternetLong => _t(
      'İnternet bağlantısı yok. Lütfen bağlantınızı kontrol edin.',
      'No internet connection. Please check your connection.');
  static String get errorSubmitFailed =>
      _t('Talep gönderilemedi', 'Request could not be sent');
  static String get errorSessionExpired => _t(
      'Oturumunuz sona erdi, lütfen tekrar giriş yapın',
      'Your session has expired, please sign in again');
  static String get checkinSuccess =>
      _t('Giriş / Çıkış Kaydı Gönderildi.', 'Check-in / check-out sent.');
  static String get tabNewRequest => _t('Yeni Talep', 'New Request');
  static String get tabHistory => _t('Geçmiş Talepler', 'Past Requests');

  // Durum
  static String get statusApproved => _t('Onaylandı', 'Approved');
  static String get statusRejected => _t('Reddedildi', 'Rejected');
  static String get statusPending => _t('Bekliyor', 'Pending');

  // Login
  static String get modulePatron => _t('Patron Modülü', 'Manager Module');
  static String get modulePersonel => _t('Personel Modülü', 'Employee Module');
  static String get errorCompanyCodeRequired =>
      _t('Şirket kodu gerekli', 'Company code is required');
  static String get errorCardNoRequired =>
      _t('Personel kart no gerekli', 'Employee card number is required');
  static String get deviceRestrictionTitle =>
      _t('Cihaz Kısıtlaması', 'Device Restriction');
  static String get deviceRestrictionMessage => _t(
      'Bu cihaz başka bir personele kayıtlıdır veya bu hesap başka bir cihaza bağlıdır. Lütfen yöneticinize başvurun.',
      'This device is registered to another employee or this account is linked to another device. Please contact your manager.');

  // Toolbar
  static String get titleLocationCheckin =>
      _t('Konum ile Giriş/Çıkış', 'Check In/Out by Location');
  static String get titleQrCheckin =>
      _t('QR + Konum Giriş/Çıkış', 'Check In/Out by QR + Location');
  static String get titleAttendanceReport =>
      _t('Giriş-Çıkış Raporu', 'Attendance Report');
  static String get titleLeaveRequest => _t('İzin Talebi', 'Leave Request');
  static String get titleAdvanceRequest =>
      _t('Avans Talebi', 'Advance Request');
  static String get titleMonthlyOvertime =>
      _t('Aylık Mesai Bilgisi', 'Monthly Hours');
  static String get titlePersonnelDetail =>
      _t('Personel Bilgi Kartı', 'Employee Overview');
  static String get titleLateEarly =>
      _t('Fazla Mesai / Eksik Mesai', 'Overtime / Undertime');
  static String get titleAnnualLeave =>
      _t('Yıllık İzin Talepleri', 'Annual Leave Requests');
  static String get titleDailyLeave =>
      _t('Günlük İzin Talepleri', 'Daily Leave Requests');
  static String get titleHourlyLeave =>
      _t('Saatlik İzin Talepleri', 'Hourly Leave Requests');
  static String get titleAdvanceApproval =>
      _t('Avans Talepleri', 'Advance Requests');

  // Konum
  static String get locationReady => _t('Konum hazır', 'Location ready');
  static String get locationNotReady =>
      _t('Konum henüz alınamadı', 'Location not available yet');
  static String get locationPermissionRequired =>
      _t('Konum izni gerekli', 'Location permission required');
  static String get locationWaiting =>
      _t('Konum bekleniyor…', 'Waiting for location…');
  static String get locationMockDetected =>
      _t('Sahte konum tespit edildi!', 'Fake location detected!');

  // QR
  static String get tabQrScan => _t('QR Okut', 'Scan QR');
  static String get tabQrGenerate => _t('QR Oluştur', 'Create QR');
  static String get qrScannedProcessing =>
      _t('QR okundu — işleniyor…', 'QR read — processing…');
  static String get qrOperationComplete => _t('İşlem tamamlandı', 'Done');
  static String get qrGenerateFailed =>
      _t('QR oluşturulamadı', 'QR could not be created');
  static String get qrTimerExpired =>
      _t('Süre doldu — yeniden oluşturun', 'Expired — create a new one');
  static String get cameraStartFailed =>
      _t('Kamera başlatılamadı', 'Camera could not be started');
  static String get cameraLocationPermRequired => _t(
      'Kamera ve konum izni gerekli',
      'Camera and location permission required');

  // İzin
  static String get leaveRequestSent =>
      _t('İzin talebi gönderildi', 'Leave request sent');
  static String get errorStartDateRequired =>
      _t('Başlangıç tarihi seçin', 'Select a start date');
  static String get errorEndDateRequired =>
      _t('Bitiş tarihi seçin', 'Select an end date');
  static String get errorTimeRangeRequired =>
      _t('Saat aralığı seçin', 'Select a time range');

  // Avans
  static String get advanceRequestSent =>
      _t('Avans talebi gönderildi', 'Advance request sent');
  static String get errorAmountRequired => _t('Tutar girin', 'Enter an amount');
  static String get errorAmountInvalid =>
      _t('Geçerli bir tutar girin', 'Enter a valid amount');
  static String get errorAmountPositive =>
      _t('Tutar sıfırdan büyük olmalı', 'Amount must be greater than zero');
  static String get advanceHistoryEmpty =>
      _t('Henüz avans talebi bulunmuyor', 'No advance requests yet');

  // Rapor
  static String get tabDaily => _t('Günlük', 'Daily');
  static String get tabWeekly => _t('Haftalık', 'Weekly');

  // Onay
  static String get tabPending => _t('Bekleyen', 'Pending');
  static String get tabApproved => _t('Onaylanan', 'Approved');
  static String get tabRejected => _t('Reddedilen', 'Rejected');
  static String get emptyPending =>
      _t('Bekleyen talep bulunmuyor', 'No pending requests');
  static String get emptyApproved =>
      _t('Onaylanan talep bulunmuyor', 'No approved requests');
  static String get emptyRejected =>
      _t('Reddedilen talep bulunmuyor', 'No rejected requests');
  static String get confirmApproveTitle => _t('Onay', 'Approve');
  static String get confirmRejectTitle => _t('Red', 'Reject');
  static String get confirmApproveLeave => _t(
      'Bu izin talebini onaylamak istiyor musunuz?',
      'Do you want to approve this leave request?');
  static String get confirmRejectLeave => _t(
      'Bu izin talebini reddetmek istiyor musunuz?',
      'Do you want to reject this leave request?');
  static String get confirmApproveAdvance => _t(
      'Bu avans talebini onaylamak istiyor musunuz?',
      'Do you want to approve this advance request?');
  static String get confirmRejectAdvance => _t(
      'Bu avans talebini reddetmek istiyor musunuz?',
      'Do you want to reject this advance request?');
  static String get tabOvertime => _t('Fazla Mesai', 'Overtime');
  static String get tabUndertime => _t('Eksik Mesai', 'Undertime');
  static String get emptyOvertime => _t('Dün fazla mesai yapan personel yok',
      'No employee worked overtime yesterday');
  static String get emptyUndertime => _t('Dün eksik mesaisi olan personel yok',
      'No employee had undertime yesterday');

  // Dashboard
  static String get allDepartments => _t('Tüm Departmanlar', 'All Departments');
  static String get logoutTitle => _t('Çıkış', 'Sign Out');
  static String get logoutMessage => _t(
      'Oturumu kapatmak istediğinize emin misiniz?',
      'Are you sure you want to sign out?');
  static String get btnYes => _t('Evet', 'Yes');
  static String get btnCancel => _t('İptal', 'Cancel');
  static String get btnOk => _t('Tamam', 'OK');

  // Puantaj
  static String get puantajTitle =>
      _t('Puantaj Hesapla', 'Calculate Timesheet');
  static String get puantajCalculating =>
      _t('Puantaj hesaplanıyor…', 'Calculating timesheet…');
  static String get puantajSuccess =>
      _t('Puantaj başarıyla hesaplandı', 'Timesheet calculated');
  static String get puantajFailed =>
      _t('Puantaj hesaplanamadı', 'Timesheet could not be calculated');

  // Personel Detay
  static String get personnelListTitle =>
      _t('Personel Listesi', 'Employee List');
  static String get deviceResetOption =>
      _t('Cihaz Kaydını Sıfırla', 'Reset Device Registration');
  static String get deviceResetFailed =>
      _t('İşlem başarısız', 'Operation failed');

  // Değerlendirme Pop-up
  static String get ratingTitle => _t('Bizi Değerlendirin', 'Rate Us');
  static String get ratingMessage => _t(
      'OnlinePDKS\'i beğendiyseniz mağazada kısa bir değerlendirme bırakır mısınız? Görüşleriniz uygulamayı geliştirmemize yardımcı oluyor.',
      'If you like OnlinePDKS, would you leave a short review in the store? Your feedback helps us improve the app.');
  static String get ratingRate => _t('Değerlendir', 'Rate');
  static String get ratingClose => _t('Kapat', 'Close');
  static String get ratingStoreOpenFailed =>
      _t('Mağaza sayfası açılamadı', 'Store page could not be opened');

  // İzin tarih doğrulama
  static String get errorPastDate => _t(
      'Geçmiş tarihli izin talebi oluşturulamaz',
      'A leave request cannot be created for a past date');
  static String get errorPastTime =>
      _t('Geçmiş saat seçilemez', 'A past time cannot be selected');
  static String get errorEndBeforeStart => _t(
      'Bitiş tarihi başlangıç tarihinden önce olamaz',
      'End date cannot be before start date');
  static String get errorEndTimeBeforeStart => _t(
      'Bitiş saati başlangıç saatinden sonra olmalıdır',
      'End time must be after start time');

  // İçerideki personel
  static String get insideNowLabel => _t('Şu an içeride', 'Inside now');
  static String get insidePersonSuffix => _t('kişi', 'people');
  static String get insideOnlyFilter =>
      _t('Sadece içeridekiler', 'Only those inside');
  static String get insideBadge => _t('İçeride', 'Inside');
  static String get emptyInsideList =>
      _t('Şu an içeride personel yok', 'Nobody is inside right now');

  // ══════ v1.1: Giriş-çıkış sonucu ve mükerrer kayıt koruması ══════
  static String get checkinInRecorded =>
      _t('Giriş kaydedildi', 'Check-in recorded');
  static String get checkinOutRecorded =>
      _t('Çıkış kaydedildi', 'Check-out recorded');
  static String get checkinRecorded =>
      _t('Kaydınız alındı', 'Your record was received');
  static String get checkinFailedTitle =>
      _t('İşlem başarısız', 'Operation failed');
  static String get checkinFailedGeneric => _t(
      'Giriş/çıkış kaydı oluşturulamadı. Lütfen tekrar deneyin.',
      'Check-in/out could not be recorded. Please try again.');
  static String get checkinVerifiedNote => _t(
      'Bağlantı kesildi ancak kaydınızın sunucuya ulaştığı doğrulandı.',
      'The connection dropped, but your record was confirmed on the server.');
  static String get checkinVerifying => _t(
      'Bağlantı kesildi. Kaydınız kontrol ediliyor…',
      'Connection dropped. Checking your record…');
  static String get checkinNotVerified => _t(
      'Yanıt alınamadı ve kaydınız raporda görünmüyor. Tekrar deneyebilirsiniz; önce Giriş-Çıkış Raporu\'nu kontrol etmeniz önerilir.',
      'No response was received and your record does not appear in the report. You can try again; checking the Attendance Report first is recommended.');
  static String get checkinVerifyFailed => _t(
      'Yanıt alınamadı ve kaydın sunucuya ulaşıp ulaşmadığı doğrulanamadı. Tekrar denemeden önce Giriş-Çıkış Raporu\'nu kontrol edin.',
      'No response was received and it could not be confirmed whether the record reached the server. Check the Attendance Report before trying again.');
  static String get checkinOpenReport => _t('Raporu aç', 'Open report');
  static String get checkinWaitTitle => _t('Lütfen bekleyin', 'Please wait');
  static String get checkinDuplicateQrTitle =>
      _t('Bu QR az önce okutuldu', 'This QR was just scanned');
  static String get checkinConfirmTitle =>
      _t('Yeni işlem onayı', 'Confirm new entry');
  static String get checkinConfirmProceed => _t('Devam et', 'Continue');
  static String get btnRetry => _t('Tekrar dene', 'Try again');
  static String get btnClose => _t('Kapat', 'Close');

  // ══════ v1.1: Bugün kartı ══════
  static String get todayTitle => _t('Bugün', 'Today');
  static String get todayInside => _t('İçeride', 'Inside');
  static String get todayOutside => _t('Dışarıda', 'Outside');
  static String get todayCheckIn => _t('Giriş', 'In');
  static String get todayCheckOut => _t('Çıkış', 'Out');
  static String get todayWorked => _t('Çalışma', 'Worked');
  static String get todayWorkingNow =>
      _t('Süre (devam ediyor)', 'Time (ongoing)');
  static String get todayNoRecord =>
      _t('Bugün için henüz kayıt yok.', 'No record for today yet.');

  // ══════ v1.1: Hata durumları ══════
  static String get errorLoadFailed =>
      _t('Veriler yüklenemedi.', 'Data could not be loaded.');
  static String get errorGeneric => _t(
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
      'An unexpected error occurred. Please try again.');

  // ══════ v1.2: Patron ekranları ══════
  static String get btnApprove => _t('Onayla', 'Approve');
  static String get btnReject => _t('Reddet', 'Reject');
  static String get btnReset => _t('Sıfırla', 'Reset');
  static String get approvalNoteHint =>
      _t('Not (isteğe bağlı)', 'Note (optional)');
  static String get rejectNoteHint =>
      _t('Red gerekçesi (isteğe bağlı)', 'Reason for rejection (optional)');
  static String get lateEarlyDefaultDay =>
      _t('Son gün (dün)', 'Last day (yesterday)');
  static String get previousDay => _t('Önceki gün', 'Previous day');
  static String get nextDay => _t('Sonraki gün', 'Next day');
  static String get pickDate => _t('Tarih seç', 'Pick date');
  static String get emptyOvertimeDay => _t(
      'Bu gün fazla mesai yapan personel yok',
      'No employee worked overtime on this day');
  static String get emptyUndertimeDay => _t(
      'Bu gün eksik mesaisi olan personel yok',
      'No employee had undertime on this day');
  static String get searchPersonnelHint =>
      _t('Personel ara', 'Search employees');
  static String get sortTitle => _t('Sırala', 'Sort');
  static String get sortByName => _t('Ada göre', 'By name');
  static String get sortByCheckIn =>
      _t('Giriş saatine göre', 'By check-in time');
  static String get sortByStatus => _t('Duruma göre', 'By status');
  static String get profileAttendanceSubtitle => _t(
      'Günlük ve haftalık giriş-çıkışlar', 'Daily and weekly check-ins/outs');
  static String get profileOvertimeSubtitle =>
      _t('Aylık çalışma ve mesai özeti', 'Monthly hours and overtime summary');
  static String get profileLeaveHistory => _t('İzin Geçmişi', 'Leave History');
  static String get profileLeaveSubtitle =>
      _t('Personelin izin talepleri', 'Employee\'s leave requests');
  static String get profileAccessNote => _t(
      'Raporlar açılmazsa sunucu, patron hesabıyla diğer personelin raporlarına erişime izin vermiyor demektir.',
      'If the reports do not open, the server does not allow the manager account to access other employees\' reports.');
  static String get titlePendingRequests =>
      _t('Bekleyen Talepler', 'Pending Requests');
  static String get kindAll => _t('Tümü', 'All');
  static String get kindAnnual => _t('Yıllık', 'Annual');
  static String get kindDaily => _t('Günlük', 'Daily');
  static String get kindHourly => _t('Saatlik', 'Hourly');
  static String get kindAdvance => _t('Avans', 'Advance');
  static String get titleLeaveCalendar => _t('İzin Takvimi', 'Leave Calendar');
  static String get leaveCalendarSubtitle => _t(
      'Onaylanmış izinler aylık görünümde',
      'Approved leaves in a monthly view');
  static String get today => _t('Bugün', 'Today');
  static String get leaveCalendarEmptyDay =>
      _t('Bu gün izinli personel yok.', 'Nobody is on leave on this day.');

  // ══════ v1.3: Self-servis ve raporlar ══════
  static String get remainingLeaveLabel =>
      _t('Kalan yıllık izin hakkınız', 'Your remaining annual leave');
  static String get exportPdf => _t('PDF olarak paylaş', 'Share as PDF');
  static String get pdfFailed =>
      _t('PDF oluşturulamadı', 'PDF could not be created');
  static String get pdfCreatedAt => _t('Oluşturma', 'Created');
  static String get pdfDate => _t('Tarih', 'Date');
  static String get pdfDay => _t('Gün', 'Day');
  static String get pdfWork => _t('Çalışma', 'Worked');
  static String get pdfOvertime => _t('Mesai', 'Overtime');
  static String get pdfStatus => _t('Durum', 'Status');
  static String get pdfItem => _t('Kalem', 'Item');
  static String get pdfValue => _t('Değer', 'Value');
  static String get pdfName => _t('Ad Soyad', 'Name');
  static String get pdfDepartment => _t('Departman', 'Department');
  static String get pdfType => _t('Tür', 'Type');
  static String get pdfPlanned => _t('Planlanan', 'Planned');
  static String get pdfActual => _t('Gerçekleşen', 'Actual');
  static String get pdfDiffMin => _t('Fark (dk)', 'Diff (min)');
  static String get statTotalHours => _t('Toplam Saat', 'Total Hours');
  static String get statOvertimeHours => _t('Mesai Saat', 'Overtime Hours');
  static String get statWorkDays => _t('İş Günü', 'Work Days');
  static String get statAbsent => _t('Devamsız', 'Absent');
  static String get statLate => _t('Geç Gelme', 'Late');
  static String get statEarly => _t('Erken Çıkma', 'Left Early');
  static String get chartSixMonths => _t('Son 6 ay', 'Last 6 months');
  static String get chartWeekHours =>
      _t('Bu hafta günlük çalışma (saat)', 'Daily hours this week');

  // ══════ v1.4: Bildirimler ve ayarlar ══════
  static String get titleSettings => _t('Ayarlar', 'Settings');
  static String get settingsNotifications => _t('BİLDİRİMLER', 'NOTIFICATIONS');
  static String get settingsNewRequests =>
      _t('Yeni talep bildirimleri', 'New request notifications');
  static String get settingsRequestResults =>
      _t('Talep sonucu bildirimleri', 'Request result notifications');
  static String get settingsRequestNotifNote => _t(
      'Yaklaşık 15 dakikada bir kontrol edilir; anlık değildir.',
      'Checked about every 15 minutes; not instant.');
  static String get settingsRequestNotifNoteIos => _t(
      'iOS\'ta talepler uygulama açıldığında kontrol edilir.',
      'On iOS, requests are checked when the app is opened.');
  static String get settingsReminders => _t('HATIRLATICILAR', 'REMINDERS');
  static String get settingsReminderIn =>
      _t('Giriş hatırlatıcısı', 'Check-in reminder');
  static String get settingsReminderOut =>
      _t('Çıkış hatırlatıcısı', 'Check-out reminder');
  static String get settingsReminderTime => _t('Saat', 'Time');
  static String get settingsReminderNote => _t(
      'O gün giriş/çıkış yaptıysanız hatırlatma gönderilmez. Pil tasarrufu nedeniyle birkaç dakika gecikebilir.',
      'No reminder is sent if you already checked in/out that day. It may be a few minutes late due to battery saving.');
  static String get settingsAbout => _t('HAKKINDA', 'ABOUT');
  static String get settingsVersion => _t('Sürüm', 'Version');
  static String get dayMon => _t('Pzt', 'Mon');
  static String get dayTue => _t('Sal', 'Tue');
  static String get dayWed => _t('Çar', 'Wed');
  static String get dayThu => _t('Per', 'Thu');
  static String get dayFri => _t('Cum', 'Fri');
  static String get daySat => _t('Cmt', 'Sat');
  static String get daySun => _t('Paz', 'Sun');
  static String get notifPermissionDenied => _t(
      'Bildirim izni verilmedi. Telefon ayarlarından açabilirsiniz.',
      'Notification permission was not granted. You can enable it in phone settings.');
  static String get titleNotificationHistory =>
      _t('Bildirimler', 'Notifications');
  static String get notifHistoryEmpty =>
      _t('Henüz bildirim yok', 'No notifications yet');
  static String get notifClear => _t('Temizle', 'Clear');
  static String get notifClearConfirm =>
      _t('Bildirim geçmişi silinsin mi?', 'Delete notification history?');
  static String get notifChannelReminders => _t('Hatırlatıcılar', 'Reminders');
  static String get notifChannelRemindersDesc =>
      _t('Giriş ve çıkış hatırlatmaları', 'Check-in and check-out reminders');
  static String get notifChannelRequests => _t('Talepler', 'Requests');
  static String get notifChannelRequestsDesc => _t(
      'İzin ve avans talebi bildirimleri',
      'Leave and advance request notifications');
  static String get reminderInTitle =>
      _t('Giriş yapmayı unutmayın', 'Don\'t forget to check in');
  static String get reminderInBody => _t(
      'Bugün henüz giriş kaydınız görünmüyor.',
      'You haven\'t checked in today yet.');
  static String get reminderOutTitle =>
      _t('Çıkış yapmayı unutmayın', 'Don\'t forget to check out');
  static String get reminderOutBody => _t(
      'Mesai bitiminde çıkış kaydı oluşturun.',
      'Record your check-out at the end of the shift.');
  static String get notifNewRequestsTitle => _t('Yeni talep', 'New request');
  static String get notifRequestApproved =>
      _t('Talebiniz onaylandı', 'Your request was approved');
  static String get notifRequestRejected =>
      _t('Talebiniz reddedildi', 'Your request was rejected');

  // ══════ Ekranlara gömülü metinler ve v1.5 ══════
  static String get errorScreenTitle =>
      _t('Bir sorun oluştu', 'Something went wrong');
  static String get errorScreenBody =>
      _t('Lütfen uygulamayı yeniden başlatın.', 'Please restart the app.');
  static String get appSubtitle =>
      _t('Personel Devam Kontrol Sistemi', 'Personnel Attendance Tracking');
  static String get modulePatronSubtitle => _t(
      'Personel takip, onay ve raporlama',
      'Employee tracking, approvals and reports');
  static String get modulePersonelSubtitle => _t(
      'Giriş-çıkış, izin talebi ve mesai',
      'Check-in/out, leave requests and hours');
  static String get loginTitle => _t('Giriş Yap', 'Sign In');
  static String get loginCompanyCode => _t('Şirket Kodu', 'Company Code');
  static String get loginCompanyHint =>
      _t('Şirket kodunuzu girin', 'Enter your company code');
  static String get loginCardNo =>
      _t('Personel Kart No (Şifre)', 'Employee Card No (Password)');
  static String get loginCardHint =>
      _t('Personel kart numaranızı girin', 'Enter your employee card number');
  static String get loginButton => _t('GİRİŞ YAP', 'SIGN IN');
  static String get loginFailed => _t('Giriş başarısız', 'Sign-in failed');
  static String get loginServerError => _t(
      'Sunucuya bağlanılamadı. Lütfen internet bağlantınızı kontrol edip tekrar deneyin.',
      'Could not connect to the server. Please check your internet connection and try again.');
  static String get errorTimeout => _t(
      'Sunucuya bağlanırken zaman aşımı oluştu. Lütfen tekrar deneyin.',
      'The connection to the server timed out. Please try again.');
  static String get errorConnectionLong => _t(
      'İnternet bağlantısı kurulamadı. Lütfen bağlantınızı kontrol edin.',
      'Could not connect to the internet. Please check your connection.');
  static String get errorForbidden => _t(
      'Bu işlem için yetkiniz bulunmamaktadır.',
      'You are not authorized for this operation.');
  static String get errorNotFound =>
      _t('İstenen kaynak bulunamadı.', 'The requested resource was not found.');
  static String get errorServerLong => _t(
      'Sunucu hatası oluştu. Lütfen daha sonra tekrar deneyin.',
      'A server error occurred. Please try again later.');
  static String get errorCancelled =>
      _t('İstek iptal edildi.', 'The request was cancelled.');
  static String get errorBadResponse => _t(
      'Sunucudan beklenmeyen cevap alındı.',
      'Unexpected response from the server.');
  static String get errorBadList => _t(
      'Sunucudan beklenmeyen liste cevabı alındı.',
      'Unexpected list response from the server.');
  static String get errorBadListItem => _t(
      'Sunucudan beklenmeyen liste elemanı alındı.',
      'Unexpected list item from the server.');
  static String get errorOperation => _t(
      'İşlem sırasında bir hata oluştu. Lütfen internet bağlantınızı kontrol edip tekrar deneyin.',
      'An error occurred. Please check your internet connection and try again.');
  static String get errorGenericShort => _t('Hata', 'Error');
  static String get leaveAnnual => _t('Yıllık İzin', 'Annual Leave');
  static String get leaveDaily => _t('Günlük İzin', 'Daily Leave');
  static String get leaveHourly => _t('Saatlik İzin', 'Hourly Leave');
  static String get stNormal => _t('Normal', 'Normal');
  static String get stLate => _t('Geç', 'Late');
  static String get stEarly => _t('Erken Çıkış', 'Left Early');
  static String get stAbsent => _t('Devamsız', 'Absent');
  static String get stLeave => _t('İzinli', 'On Leave');
  static String get stActive => _t('Aktif', 'Active');
  static String get typeOvertime => _t('Fazla Mesai', 'Overtime');
  static String get typeUndertime => _t('Eksik Mesai', 'Undertime');
  static String get typeLate => _t('Geç Geldi', 'Arrived Late');
  static String get typeEarly => _t('Erken Çıktı', 'Left Early');
  static String get badgeOver => _t('FAZLA', 'OVER');
  static String get badgeUnder => _t('EKSİK', 'UNDER');
  static String get patronPanel => _t('Patron Paneli', 'Manager Panel');
  static String get personnelInfoCard =>
      _t('Personel Bilgi Kartı', 'Employee Overview');
  static String get sumTotal => _t('Mevcut', 'Total');
  static String get sumActive => _t('Aktif', 'Active');
  static String get sumActiveWorker => _t('Aktif Çalışan', 'Working');
  static String get sumOnLeave => _t('İzinli', 'On Leave');
  static String get sumAbsent => _t('Devamsız', 'Absent');
  static String get sumLateArrived => _t('Geç Gelen', 'Late');
  static String get sumLate => _t('Geç Kalan', 'Late');
  static String get sumEarly => _t('Erken Çıkan', 'Left Early');
  static String get pendingApprovals =>
      _t('Onay Bekleyenler', 'Awaiting Approval');
  static String get yesterdayOvertime => _t(
      'Dünkü Fazla Mesai / Eksik Mesai', 'Yesterday\'s Overtime / Undertime');
  static String get tapForDetails =>
      _t('Detaylar için dokunun →', 'Tap for details →');
  static String get puantajFailedLong => _t(
      'Puantaj hesaplanamadı. Lütfen internet bağlantınızı kontrol edip tekrar deneyin.',
      'Timesheet could not be calculated. Please check your internet connection and try again.');
  static String get departmentLabel => _t('Departman: ', 'Department: ');
  static String get clearFilter => _t('✕ Temizle', '✕ Clear');
  static String get noRecords => _t('Kayıt bulunamadı', 'No records found');
  static String get labelStart => _t('Başlangıç', 'Start');
  static String get labelEnd => _t('Bitiş', 'End');
  static String get labelRemaining => _t('Kalan Hak', 'Remaining');
  static String get btnApproveUpper => _t('ONAYLA', 'APPROVE');
  static String get btnRejectUpper => _t('REDDET', 'REJECT');
  static String get requestsGeneric => _t('Talepler', 'Requests');
  static String get personelPanel => _t('Personel Paneli', 'Employee Panel');
  static String get cardLocation =>
      _t('Konum ile\nGiriş/Çıkış', 'Check In/Out\nby Location');
  static String get cardQr =>
      _t('QR + Konum\nGiriş/Çıkış', 'Check In/Out\nby QR + Location');
  static String get menuAttendanceSub => _t(
      'Günlük ve haftalık giriş-çıkış bilgileri',
      'Daily and weekly attendance records');
  static String get menuLeaveSub => _t(
      'İzin talebi oluştur ve sonuçları görüntüle',
      'Create leave requests and see results');
  static String get menuAdvanceSub => _t(
      'Avans talebi oluştur ve sonuçları görüntüle',
      'Create advance requests and see results');
  static String get menuOvertimeSub => _t(
      'Aylık toplam çalışma ve mesai saatleri',
      'Monthly total work and overtime hours');
  static String get advanceAmount =>
      _t('Avans Tutarı (₺)', 'Advance Amount (₺)');
  static String get amountHint => _t('Tutar girin', 'Enter amount');
  static String get description => _t('Açıklama', 'Description');
  static String get advanceReasonHint =>
      _t('Avans sebebinizi yazın', 'Describe the reason for the advance');
  static String get submitRequest => _t('TALEP GÖNDER', 'SEND REQUEST');
  static String get leaveType => _t('İzin Türü', 'Leave Type');
  static String get startDate => _t('Başlangıç Tarihi', 'Start Date');
  static String get endDate => _t('Bitiş Tarihi', 'End Date');
  static String get selectDate => _t('Tarih seçin', 'Select date');
  static String get startTime => _t('Başlangıç Saati', 'Start Time');
  static String get endTime => _t('Bitiş Saati', 'End Time');
  static String get timeHint => _t('Saat', 'Time');
  static String get leaveReasonHint =>
      _t('İzin sebebinizi yazın', 'Describe the reason for leave');
  static String get leaveHistoryEmpty =>
      _t('Henüz izin talebi bulunmuyor', 'No leave requests yet');
  static String get reportIn => _t('Giriş: ', 'In: ');
  static String get reportOut => _t('  Çıkış: ', '  Out: ');
  static String get monthlySummary =>
      _t('Aylık Mesai Özeti', 'Monthly Summary');
  static String get locationFailedRetry => _t(
      'Konum alınamadı. Tekrar denemek için geri dönüp tekrar açın.',
      'Location could not be obtained. Go back and open the screen again to retry.');
  static String get checkInOutButton =>
      _t('GİRİŞ / ÇIKIŞ YAP', 'CHECK IN / OUT');
  static String get coordsWaiting =>
      _t('Koordinatlar bekleniyor', 'Waiting for coordinates');
  static String get locationGetting =>
      _t('Konum alınıyor...', 'Getting location...');
  static String get locationServiceOff =>
      _t('Konum servisi kapalı', 'Location service is off');
  static String get locationServiceOffTitle =>
      _t('Konum Servisi Kapalı', 'Location Service Off');
  static String get locationServiceOffMsg => _t(
      'Giriş/çıkış işlemi yapabilmek için cihazınızın konum servisini açmanız gerekmektedir.',
      'To check in/out you need to turn on your device location service.');
  static String get locationDenied =>
      _t('Konum izni reddedildi', 'Location permission denied');
  static String get locationPermTitle =>
      _t('Konum İzni Gerekli', 'Location Permission Required');
  static String get locationPermMsg => _t(
      'QR ile giriş/çıkış yapabilmek için konum iznine ihtiyaç vardır. Lütfen izin verin.',
      'Location permission is needed to check in/out with QR. Please allow it.');
  static String get locationDeniedForever => _t(
      'Konum izni kalıcı olarak reddedildi',
      'Location permission permanently denied');
  static String get locationDeniedForeverMsg => _t(
      'Konum izni kalıcı olarak reddedilmiş. Lütfen uygulama ayarlarından konum iznini etkinleştirin.',
      'Location permission has been permanently denied. Please enable it in the app settings.');
  static String get locationFailed =>
      _t('Konum alınamadı', 'Location could not be obtained');
  static String get openSettings => _t('Ayarları Aç', 'Open Settings');
  static String get qrWaiting =>
      _t('QR kod bekleniyor...', 'Waiting for QR code...');
  static String get cameraFailedTitle =>
      _t('Kamera Başlatılamadı', 'Camera Could Not Start');
  static String get cameraFailedMsg => _t(
      'Kamera açılırken bir sorun oluştu. Lütfen tekrar deneyin.',
      'There was a problem opening the camera. Please try again.');
  static String get scanDoorQr => _t(
      'Giriş kapısındaki QR kodu okutun', 'Scan the QR code at the entrance');
  static String get cameraPermTitle =>
      _t('Kamera İzni Gerekli', 'Camera Permission Required');
  static String get cameraPermMsg => _t(
      'QR kod okutabilmek için kamera iznine ihtiyaç vardır.\nLütfen uygulama ayarlarından kamera iznini etkinleştirin.',
      'Camera permission is needed to scan QR codes.\nPlease enable it in the app settings.');
  static String get showToReader => _t(
      'Telefonunuzu kapıdaki okuyucuya gösterin',
      'Show your phone to the reader at the door');
  static String get newQr => _t('YENİ QR OLUŞTUR', 'CREATE NEW QR');
  static String get settingsSecurity => _t('GÜVENLİK', 'SECURITY');
  static String get settingsBiometric =>
      _t('Biyometrik kilit', 'Biometric lock');
  static String get settingsBiometricSub => _t(
      'Uygulama açılırken ve 5 dk arka planda kaldıktan sonra parmak izi / yüz tanıma ister.',
      'Asks for fingerprint / face when the app opens and after 5 min in the background.');
  static String get biometricUnavailable => _t(
      'Bu cihazda biyometrik doğrulama kullanılamıyor veya doğrulama başarısız oldu.',
      'Biometric authentication is not available on this device or verification failed.');
  static String get settingsAppearance => _t('GÖRÜNÜM', 'APPEARANCE');
  static String get settingsTheme => _t('Tema', 'Theme');
  static String get themeSystem => _t('Sistem', 'System');
  static String get themeLight => _t('Açık', 'Light');
  static String get themeDark => _t('Koyu', 'Dark');
  static String get settingsLanguage => _t('Dil', 'Language');
  static String get langSystem => _t('Sistem', 'System');
  static String get langTr => _t('Türkçe', 'Türkçe');
  static String get langEn => _t('English', 'English');
  static String get lockTitle => _t('Uygulama kilitli', 'App locked');
  static String get lockSubtitle => _t(
      'Devam etmek için kimliğinizi doğrulayın.',
      'Verify your identity to continue.');
  static String get lockUnlock => _t('Kilidi aç', 'Unlock');
  static String get lockReason => _t(
      'OnlinePDKS kilidini açmak için doğrulayın',
      'Authenticate to unlock OnlinePDKS');
  static String get shortcutQr =>
      _t('QR ile Giriş/Çıkış', 'Check In/Out by QR');
  static String get shortcutLocation =>
      _t('Konum ile Giriş/Çıkış', 'Check In/Out by Location');
  static String get widgetUpdated => _t('Güncelleme:', 'Updated:');
  static String get widgetSignIn => _t('Oturum açın', 'Please sign in');
  static String get updateDownloaded =>
      _t('Yeni sürüm indirildi.', 'A new version has been downloaded.');
  static String get updateRestart => _t('Yeniden başlat', 'Restart');
  static String get hourShort => _t('sa', 'h');
  static String get minuteShort => _t('dk', 'min');

  // ══════ Parametreli metinler ══════
  static String welcome(String name) =>
      _t('Hoş geldiniz, $name', 'Welcome, $name');
  static String errorServer(int code) =>
      _t('Sunucu hatası (HTTP $code)', 'Server error (HTTP $code)');
  static String errorHttp(int code) =>
      _t('Bir hata oluştu (HTTP $code).', 'An error occurred (HTTP $code).');
  static String qrTimerValidity(int sec) =>
      _t('Geçerlilik: $sec sn', 'Valid for: $sec s');
  static String deviceResetMessage(String name) => _t(
      '$name adlı personelin cihaz kaydı silinecek.\n\nPersonel bir sonraki girişte yeni cihazına otomatik kaydedilecektir.\n\nDevam etmek istiyor musunuz?',
      'The device registration of $name will be deleted.\n\nThe employee will be registered to the new device automatically at the next sign-in.\n\nDo you want to continue?');
  static String deviceResetSuccess(String name) =>
      _t('$name — cihaz kaydı sıfırlandı', '$name — device registration reset');
  static String checkinWaitMessage(String at, int seconds) => _t(
      'Son işleminiz $at\'de kaydedildi. Yeni işlem için $seconds sn bekleyin.',
      'Your last entry was recorded at $at. Wait $seconds s for a new entry.');
  static String checkinDuplicateQrMessage(String at, int seconds) => _t(
      'Bu QR kod ile $at\'de işlem yapıldı. Aynı kodu tekrar okutmak için $seconds sn bekleyin.',
      'This QR code was used at $at. Wait $seconds s to scan the same code again.');
  static String checkinConfirmRecent(String at, String? direction) {
    if (isEnglish) {
      final last = direction == 'in'
          ? 'check-in'
          : direction == 'out'
              ? 'check-out'
              : 'entry';
      final next = direction == 'in'
          ? 'a check-out'
          : direction == 'out'
              ? 'a check-in'
              : 'a new record';
      return 'Your last $last was at $at. A new entry may be recorded as $next. '
          'Continue?';
    }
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

  static String checkinConfirmAmbiguous(String at) => _t(
      '$at\'deki işleminizin yanıtı alınamamıştı; kayıt oluşmuş olabilir. Tekrar göndermek mükerrer kayıt oluşturabilir. Devam edilsin mi?',
      'No response was received for your entry at $at; it may have been recorded. Sending again may create a duplicate. Continue?');
  static String versionLabel(String v) => 'v$v © 2026 Online PDKS';
  static String seeAllPending(int n) => _t('Tümü ($n)', 'All ($n)');
  static String leaveCalendarDayTitle(String day, int n) =>
      _t('$day — $n kişi izinli', '$day — $n on leave');
  static String daysValue(String v) => _t('$v gün', '$v days');
  static String notifNewRequestsBody(int fresh, int total) => _t(
      '$fresh yeni talep onay bekliyor (toplam $total).',
      '$fresh new requests awaiting approval ($total in total).');
  static String filterSummary(String label, int n) =>
      _t('Filtre: $label  ($n)', 'Filter: $label  ($n)');
  static String inShort(String t) => _t('G: $t', 'In: $t');
  static String outShort(String t) => _t('Ç: $t', 'Out: $t');
  static String workSummary(String w) => _t('Çalışma: $w', 'Worked: $w');
  static String workOvertimeSummary(String w, String o) =>
      _t('Çalışma: $w | Mesai: $o', 'Worked: $w | Overtime: $o');
  static String requestDateLabel(String d) => _t('Talep: $d', 'Requested: $d');
  static String reasonLabel(String r) => _t('Sebep: $r', 'Reason: $r');
  static String locationReadyAccuracy(String acc) =>
      _t('Konum hazır (±${acc}m)', 'Location ready (±${acc}m)');
  static String remainingDaysShort(String n) => _t('$n gün', '$n days');
  static String widgetPatronSubtitle(int active, int leave, int absent) => _t(
      'Aktif $active • İzinli $leave • Devamsız $absent',
      'Active $active • Leave $leave • Absent $absent');
  static String offlineBanner(String time) => _t(
      'Çevrimdışı — $time itibarıyla kayıtlı veriler gösteriliyor',
      'Offline — showing saved data from $time');

  // ── v1.6 ──
  static String get screenDisabledTitle =>
      _t('Ekran kapalı', 'Screen unavailable');
  static String get screenDisabledMessage => _t(
      'Bu ekran yöneticiniz tarafından kapatıldı.',
      'This screen has been turned off by your administrator.');
  static String get checkinByDeviceInfo => _t(
      'Giriş/çıkışınız turnike veya kart okuyucu ile yapılmaktadır.',
      'Your check-in/out is recorded by the turnstile or card reader.');

  /// Sunucu hata kodları için yerelleştirilmiş mesaj; bilinmiyorsa null
  static String? apiCodeMessage(String code) {
    switch (code) {
      case 'SCREEN_DISABLED':
      case 'FEATURE_DISABLED':
        return screenDisabledMessage;
      case 'INVALID_MOBILE_REQUEST':
        return _t('İstek alanlarını kontrol edin.',
            'Please check the request fields.');
      case 'DUPLICATE_CHECKIN':
        return _t('Yeni bir giriş/çıkış kaydı için bekleyin.',
            'Please wait before a new check-in/out.');
      case 'POLL_CLOSED':
        return _t('Anket cevaplamaya kapandı.', 'The poll is closed.');
      case 'NO_RECIPIENTS':
        return _t('Gönderilebilecek aktif personel bulunamadı.',
            'No active personnel to send to.');
      case 'REMINDER_TOO_SOON':
        return _t('Bir sonraki hatırlatma için beş dakika bekleyin.',
            'Please wait five minutes before the next reminder.');
      case 'PUSH_UNAVAILABLE':
        return _t('Anlık bildirim servisi kullanılamıyor.',
            'Push notification service is unavailable.');
    }
    return null;
  }

  // Ekran yetkileri (patron)
  static String get titleScreenPolicy =>
      _t('Personel Yetkileri', 'Personnel Permissions');
  static String get screenPolicySubtitle => _t(
      'Personelin göreceği ekranlar ve rapor dışa aktarma',
      'Screens personnel can see and report export');
  static String get scopeCompany => _t('Tüm şirket', 'Whole company');
  static String get scopeDepartment => _t('Departman', 'Department');
  static String get scopePersonnel => _t('Personel', 'Person');
  static String get selectDepartment =>
      _t('Departman seçin', 'Select a department');
  static String get selectPersonnel => _t('Personel seçin', 'Select a person');
  static String get policySectionScreens => _t('Ekranlar', 'Screens');
  static String get policySectionExport =>
      _t('Rapor dışa aktarma', 'Report export');
  static String get policyKeyQr => _t('QR ile giriş/çıkış', 'QR check-in/out');
  static String get policyKeyLocation =>
      _t('Konum ile giriş/çıkış', 'Location check-in/out');
  static String get policyKeyExportPdf => _t('PDF olarak', 'As PDF');
  static String get policyKeyExportExcel => _t('Excel olarak', 'As Excel');
  static String get policyKeyMessages => _t('Mesajlar', 'Messages');
  static String get policyKeyPolls =>
      _t('Fazla mesai anketleri', 'Overtime polls');
  static String get sourceDefault => _t('Varsayılan', 'Default');
  static String get sourceCompany => _t('Şirket ayarı', 'Company setting');
  static String get sourceDepartment =>
      _t('Departman ayarı', 'Department setting');
  static String get sourceOwnDepartment =>
      _t('Bu departmana özel', 'Set for this department');
  static String get sourceOwnPersonnel =>
      _t('Bu kişiye özel', 'Set for this person');
  static String get policyResetKey => _t('Varsayılana dön', 'Reset');
  static String get policySaveTitle =>
      _t('Değişiklikler kaydedilsin mi?', 'Save changes?');
  static String get policyDiscardTitle =>
      _t('Kaydedilmemiş değişiklikler', 'Unsaved changes');
  static String get policyDiscardMessage => _t(
      'Yaptığınız değişiklikler kaydedilmedi. Vazgeçilsin mi?',
      'Your changes have not been saved. Discard them?');
  static String get btnDiscard => _t('Vazgeç', 'Discard');
  static String get btnSave => _t('Kaydet', 'Save');
  static String get policyOn => _t('Açık', 'On');
  static String get policyOff => _t('Kapalı', 'Off');
  static String get policyNotSupported => _t(
      'Bu özellik firmanızın sunucusunda henüz etkin değil.',
      'This feature is not enabled on your company server yet.');
  static String get policyNote => _t(
      'Kişiye özel ayar departman ayarından, departman ayarı şirket ayarından önce gelir.',
      'A person setting overrides the department setting, which overrides the company setting.');
  static String get profilePermissions =>
      _t('Ekran yetkileri', 'Screen permissions');
  static String get profilePermissionsSubtitle => _t(
      'Bu kişinin uygulamada görebildiği ekranlar',
      'Screens this person can see in the app');
  static String policySaved(int n) => _t(
      'Kaydedildi. $n personelin yetkisi değişti.',
      'Saved. Permissions changed for $n people.');
  static String policyScopeLabel(String scope, String? name) =>
      name == null ? scope : '$scope: $name';
  static String policyChangeLine(String label, String value) =>
      '$label → $value';
  static String policyResetLine(String label, String value) =>
      _t('$label → varsayılana dön ($value)', '$label → reset ($value)');

  static String get btnEdit => _t('Düzenle', 'Edit');

  static String get exportTitle => _t('Dışa aktar', 'Export');
  static String get exportExcel => _t('Excel olarak paylaş', 'Share as Excel');

  // ── v1.6: güncelleme kartı ──
  static String get updateAvailableTitle =>
      _t('Yeni sürüm hazır', 'A new version is available');
  static String get updateAvailableBody => _t(
      'Uygulamanın daha yeni bir sürümü yayınlandı. Mevcut sürümü kullanmaya devam edebilirsiniz.',
      'A newer version of the app has been released. You can keep using the current version.');
  static String get updateNow => _t('Güncelle', 'Update');
  static String get updateOpenFailed => _t(
      'Güncelleme sayfası açılamadı.', 'The update page could not be opened.');

  // ── v1.6: devam durumları (sunucu metinleri) ──
  static String get stMissingOut => _t('Çıkış Eksik', 'Missing Check-out');
  static String get stMissingIn => _t('Giriş Eksik', 'Missing Check-in');
  static String get stShortWork => _t('Eksik Çalışma', 'Short Hours');
  static String get stWeekOff => _t('Hafta Tatili', 'Day Off');
  static String get stHoliday => _t('Resmi Tatil', 'Public Holiday');
  static String get stAnnualLeave => _t('Yıllık İzin', 'Annual Leave');
  static String get stPaidLeave => _t('Ücretli İzin', 'Paid Leave');
  static String get stUnpaidLeave => _t('Ücretsiz İzin', 'Unpaid Leave');
  static String get stManualIn => _t('Manuel Giriş', 'Manual Check-in');
  static String get stManualOut => _t('Manuel Çıkış', 'Manual Check-out');
  static String get stManualOvertime =>
      _t('Manuel Fazla Mesai', 'Manual Overtime');

  // ── v1.6: konum ──
  static String locationLastKnown(String acc) => _t(
      'Son bilinen konum kullanılıyor (±$acc m)',
      'Using last known location (±$acc m)');

  // ── v1.6: cihaz uyumluluğu ve bildirim yardımı ──
  static String get settingsDevice => _t('CİHAZ', 'DEVICE');
  static String get titleBatteryHelp =>
      _t('Bildirimler gecikiyor mu?', 'Are notifications delayed?');
  static String get titleDiagnostics =>
      _t('Cihaz uyumluluğu', 'Device compatibility');
  static String get batteryHelpIntro => _t(
      'Uygulama yeni talep, onay ve duyuruları arka planda yaklaşık 15 dakikada bir kontrol eder. Bazı telefonlar pil tasarrufu için bu kontrolü durdurur; bildirimler o zaman yalnızca uygulamayı açtığınızda gelir.',
      'The app checks for new requests, approvals and announcements in the background about every 15 minutes. Some phones stop this check to save battery; notifications then arrive only when you open the app.');
  static String get batteryStep1 => _t(
      'Pil optimizasyonu ayarlarını açın ve OnlinePDKS için "Kısıtlama yok" / "Optimize etme" seçin.',
      'Open battery optimisation settings and choose "Unrestricted" / "Don\'t optimise" for OnlinePDKS.');
  static String get batteryStep2 => _t(
      'Uygulama ayarlarında "Otomatik başlatma" ve "Arka planda çalışma" izinlerini açın (Xiaomi, Huawei, Oppo, Vivo, Realme telefonlarda bulunur).',
      'In the app settings, allow "Autostart" and "Run in background" (found on Xiaomi, Huawei, Oppo, Vivo and Realme phones).');
  static String get batteryStep3 => _t(
      'Son uygulamalar ekranında OnlinePDKS\'yi kilitleyin ya da kaydırıp kapatmayın.',
      'Lock OnlinePDKS in the recent apps screen, or avoid swiping it away.');
  static String get batteryOpenSettings =>
      _t('Pil ayarlarını aç', 'Open battery settings');
  static String get batteryOpenAppSettings =>
      _t('Uygulama ayarlarını aç', 'Open app settings');
  static String get batterySettingsFailed => _t(
      'Ayarlar açılamadı. Telefonunuzun Ayarlar > Uygulamalar bölümünden OnlinePDKS\'yi bulun.',
      'Settings could not be opened. Find OnlinePDKS under Settings > Apps on your phone.');
  static String get batteryIosNote => _t(
      'iPhone\'da arka plan kontrolünün zamanını sistem belirler. Ayarlar > Genel > Arka Planda Uygulama Yenile açık olmalı; uygulamayı düzenli açmak bildirimlerin daha sık gelmesini sağlar.',
      'On iPhone the system decides when background checks run. Settings > General > Background App Refresh must be on; opening the app regularly makes notifications arrive more often.');
  static String get bgStaleTitle =>
      _t('Bildirimler gecikiyor olabilir', 'Notifications may be delayed');
  static String get bgStaleBody => _t(
      'Arka plan kontrolü 24 saatten uzun süredir çalışmadı. Dokunarak çözüm adımlarını görün.',
      'The background check has not run for more than 24 hours. Tap to see how to fix it.');
  static String get diagGms =>
      _t('Google Play Hizmetleri', 'Google Play Services');
  static String get diagGmsYes => _t('Var', 'Available');
  static String get diagGmsNo => _t('Yok', 'Not available');
  static String get diagGmsNoNote => _t(
      'Bu cihazda Google Play Hizmetleri yok. Giriş-çıkış, QR ve raporlar çalışır; konum, cihazın kendi GPS\'iyle alındığı için ilk konum biraz daha uzun sürebilir.',
      'This device has no Google Play Services. Check-in, QR and reports work; location uses the device\'s own GPS, so the first fix may take a little longer.');
  static String get diagInstaller => _t('Kurulum kaynağı', 'Installed from');
  static String get diagInstallerPlay => _t('Google Play', 'Google Play');
  static String get diagInstallerGallery =>
      _t('Huawei AppGallery', 'Huawei AppGallery');
  static String get diagInstallerStore => _t('App Store', 'App Store');
  static String get diagInstallerManual =>
      _t('Elle kurulum (APK)', 'Manual install (APK)');
  static String get diagDevice => _t('Cihaz', 'Device');
  static String get diagOs => _t('İşletim sistemi', 'Operating system');
  static String get diagAppVersion => _t('Uygulama sürümü', 'App version');
  static String get diagLastBackground =>
      _t('Son arka plan kontrolü', 'Last background check');
  static String get diagNever => _t('Henüz çalışmadı', 'Has not run yet');
  static String get diagServerConfig =>
      _t('Sunucu ayarları', 'Server settings');
  static String get diagServerConfigYes => _t('Alındı', 'Received');
  static String get diagServerConfigNo => _t(
      'Sunucu desteklemiyor (varsayılanlar)',
      'Not supported by server (defaults)');
  static String get diagUnknown => _t('Bilinmiyor', 'Unknown');

  static String get exportFailed =>
      _t('Dosya oluşturulamadı.', 'The file could not be created.');

  static String get diagShare => _t('Destek için paylaş', 'Share for support');

  // ── v1.7: yönetici mesajları ──
  static String get notifChannelMessages =>
      _t('Yönetici mesajları', 'Manager messages');
  static String get notifChannelMessagesDesc =>
      _t('Yöneticinizin gönderdiği mesajlar', 'Messages sent by your manager');
  static String get msgNotifTitle =>
      _t('Yeni yönetici mesajı', 'New message from your manager');
  static String get msgNotifTitleImportant =>
      _t('Önemli yönetici mesajı', 'Important message from your manager');
  static String msgNotifMany(int n) =>
      _t('$n yeni mesajınız var', 'You have $n new messages');

  static String get titleMessages => _t('Mesajlar', 'Messages');
  static String get msgEmpty =>
      _t('Henüz mesajınız yok.', 'You have no messages yet.');
  static String get msgImportant => _t('Önemli', 'Important');
  static String get msgNew => _t('Yeni', 'New');
  static String get msgLoadMore => _t('Daha fazla göster', 'Show more');
  static String msgExpires(String d) =>
      _t('Son geçerlilik: $d', 'Valid until: $d');
  static String get msgNotSupported => _t(
      'Sunucunuz mesaj özelliğini henüz desteklemiyor.',
      'Your server does not support messages yet.');
  static String get msgImportantCard =>
      _t('Okunmamış önemli mesaj', 'Unread important message');
  static String get settingsMessageNotif =>
      _t('Yönetici mesajları', 'Manager messages');
  static String get settingsMessageNotifSub => _t(
      'Yeni mesajda bildirim göster. Mesajlar yaklaşık 15 dakikada bir kontrol edilir.',
      'Notify on new messages. Messages are checked about every 15 minutes.');
  static String get settingsMessageNotifSubIos => _t(
      'Yeni mesajda bildirim göster. iPhone\'da mesajlar uygulama açıldığında kontrol edilir.',
      'Notify on new messages. On iPhone, messages are checked when the app is opened.');

  // Patron
  static String get titleSendMessage => _t('Personele Mesaj', 'Message Staff');
  static String get sendMessageSubtitle => _t(
      'Duyuru ve çağrı gönderin, kimlerin okuduğunu görün',
      'Send announcements and see who has read them');
  static String get titleNewMessage => _t('Yeni Mesaj', 'New Message');
  static String get btnNewMessage => _t('Yeni mesaj', 'New message');
  static String get msgSentEmpty =>
      _t('Henüz mesaj göndermediniz.', 'You have not sent any messages yet.');
  static String msgReadOf(int read, int total) =>
      _t('$read / $total okudu', '$read of $total read');
  static String get msgFromPanel => _t('Web paneli', 'Web panel');
  static String get msgFieldTitle => _t('Başlık', 'Title');
  static String get msgFieldBody => _t('Mesaj', 'Message');
  static String get msgTemplates => _t('Hazır mesajlar', 'Templates');
  static String get msgRecipients => _t('Alıcılar', 'Recipients');
  static String get msgRecipientsAll => _t('Tüm personel', 'All staff');
  static String get msgRecipientsPick => _t('Seçerek', 'Selected');
  static String get msgPickRecipients =>
      _t('Departman ya da kişi seçin', 'Choose departments or people');
  static String msgPicked(int d, int p) =>
      _t('$d departman, $p kişi seçildi', '$d departments, $p people selected');
  static String get msgMarkImportant => _t('Önemli mesaj', 'Important');
  static String get msgMarkImportantSub => _t(
      'Okunana kadar personelin ana ekranında gösterilir',
      'Shown on the staff home screen until read');
  static String msgPreviewCount(int n) =>
      _t('$n kişiye gönderilecek', 'Will be sent to $n people');
  static String get msgPreviewNone => _t(
      'Seçime uyan, mesaj alabilecek personel yok.',
      'No staff matching the selection can receive messages.');
  static String get msgDelayNote => _t(
      'Bildirim Android\'de yaklaşık 15 dakika içinde, iPhone\'da uygulama açıldığında ulaşır. Acil durumlar için tek kanal olarak kullanmayın.',
      'The notification arrives within about 15 minutes on Android and when the app is opened on iPhone. Do not rely on it alone for urgent matters.');
  static String get btnSend => _t('Gönder', 'Send');
  static String get msgSendConfirmTitle =>
      _t('Mesaj gönderilsin mi?', 'Send this message?');
  static String msgSendConfirm(int n) => _t(
      'Mesaj $n kişiye gönderilecek. Gönderilen mesaj geri alınamaz.',
      'The message will be sent to $n people. A sent message cannot be recalled.');
  static String msgSent(int n) =>
      _t('Mesaj $n kişiye gönderildi', 'Message sent to $n people');
  static String get msgTitleRequired => _t('Başlık yazın', 'Enter a title');
  static String get msgBodyRequired => _t('Mesaj yazın', 'Enter a message');
  static String get msgRecipientsRequired =>
      _t('Alıcı seçin', 'Choose recipients');
  static String get titleMessageDetail =>
      _t('Mesaj Ayrıntısı', 'Message Details');
  static String get msgFilterAll => _t('Tümü', 'All');
  static String get msgFilterRead => _t('Okuyanlar', 'Read');
  static String get msgFilterUnread => _t('Okumayanlar', 'Unread');
  static String msgReadAt(String d) => _t('Okundu: $d', 'Read: $d');
  static String get msgNotRead => _t('Okunmadı', 'Not read');
  static String get titlePickRecipients => _t('Alıcı Seç', 'Choose Recipients');
  static String get pickDepartments => _t('Departmanlar', 'Departments');
  static String get pickPeople => _t('Kişiler', 'People');
  static String pickDone(int n) => _t('Seçimi onayla ($n)', 'Confirm ($n)');
  static String get profileSendMessage => _t('Mesaj gönder', 'Send message');
  static List<(String, String)> get msgBuiltinTemplates => isEnglish
      ? const [
          ('Come to Accounting', 'Please stop by the accounting office today.'),
          ('Come to HR', 'Please stop by Human Resources today.'),
          (
            'See your manager',
            'Please see your manager when you are available.'
          ),
        ]
      : const [
          ('Muhasebeye uğrayın', 'Lütfen gün içinde muhasebeye uğrayın.'),
          ('İK\'ya uğrayın', 'Lütfen gün içinde İnsan Kaynakları\'na uğrayın.'),
          (
            'Yöneticinize uğrayın',
            'Lütfen uygun olduğunuzda yöneticinize uğrayın.'
          ),
        ];

  // ── v1.8: fazla mesai anketleri ──
  static String get notifChannelPolls =>
      _t('Fazla mesai anketleri', 'Overtime polls');
  static String get notifChannelPollsDesc => _t(
      'Fazla mesai katılım anketleri ve hatırlatmaları',
      'Overtime attendance polls and reminders');
  static String get pollYes => _t('Katılacağım', 'I will attend');
  static String get pollNo => _t('Katılamayacağım', 'I cannot attend');
  static String get pollNotifTitle => _t('Fazla mesai anketi', 'Overtime poll');
  static String get pollReminderTitle => _t(
      'Fazla mesai anketi: cevabınız bekleniyor',
      'Overtime poll: your answer is needed');
  static String pollReminderBody(String title, String hm) =>
      _t('$title · Son cevap saati $hm', '$title · Answer by $hm');

  static String get titlePolls => _t('Fazla Mesai Anketleri', 'Overtime Polls');
  static String get pollsSubtitle => _t(
      'Fazla mesaiye kimlerin kalacağını sorun, cevapları izleyin',
      'Ask who can stay for overtime and track the answers');
  static String get titleMyPolls => _t('Mesai Anketleri', 'Overtime Polls');
  static String get myPollsSubtitle => _t(
      'Fazla mesai katılım anketleri ve cevaplarınız',
      'Overtime attendance polls and your answers');
  static String get titlePollAnswer =>
      _t('Fazla Mesai Anketi', 'Overtime Poll');
  static String get titleNewPoll => _t('Yeni Anket', 'New Poll');
  static String get btnNewPoll => _t('Yeni anket', 'New poll');
  static String get titlePollDetail => _t('Anket Ayrıntısı', 'Poll Details');
  static String get pollTabOpen => _t('Açık', 'Open');
  static String get pollTabClosed => _t('Kapanan', 'Closed');
  static String get pollEmptyOpen =>
      _t('Açık anket yok.', 'There are no open polls.');
  static String get pollEmptyClosed =>
      _t('Kapanan anket yok.', 'There are no closed polls.');
  static String get pollEmptyMine =>
      _t('Size gönderilmiş anket yok.', 'No polls have been sent to you.');
  static String get pollNotSupported => _t(
      'Sunucunuz anket özelliğini henüz desteklemiyor.',
      'Your server does not support polls yet.');
  static String get pollWhen => _t('Mesai', 'Overtime');
  static String get pollDeadline => _t('Son cevap', 'Answer by');
  static String pollTimeLeft(String d) => _t('$d kaldı', '$d left');
  static String get pollClosed => _t('Kapandı', 'Closed');
  static String get pollAwaiting =>
      _t('Cevap bekleniyor', 'Awaiting your answer');
  static String get pollNoAnswer => _t('Cevap yok', 'No answer');
  static String get pollYourAnswer => _t('Cevabınız', 'Your answer');
  static String get pollQuota => _t('Kontenjan', 'Quota');
  static String get pollNoteOptional =>
      _t('Not (isteğe bağlı)', 'Note (optional)');
  static String get pollChangeHint => _t(
      'Son cevap saatine kadar cevabınızı değiştirebilirsiniz.',
      'You can change your answer until the deadline.');
  static String pollAnswerSaved(String a) =>
      _t('Cevabınız kaydedildi: $a', 'Your answer was saved: $a');
  static String get pollClosedMessage =>
      _t('Anket cevaplamaya kapandı.', 'The poll is closed for answers.');
  static String get pollCardTitle => _t('Fazla mesai anketi', 'Overtime poll');
  static String get pollFieldTitle => _t('Başlık', 'Title');
  static String get pollFieldDate => _t('Mesai günü', 'Overtime day');
  static String get pollFieldStart => _t('Başlangıç', 'Start');
  static String get pollFieldEnd => _t('Bitiş', 'End');
  static String get pollFieldDeadline =>
      _t('Son cevap zamanı', 'Answer deadline');
  static String get pollFieldQuota =>
      _t('Kontenjan (isteğe bağlı)', 'Quota (optional)');
  static String get pollFieldNote =>
      _t('Açıklama (isteğe bağlı)', 'Description (optional)');
  static String get pollErrTitle => _t('Başlık yazın', 'Enter a title');
  static String get pollErrTime => _t('Başlangıç ve bitiş saati aynı olamaz',
      'Start and end time cannot be the same');
  static String get pollErrDeadlinePast => _t(
      'Son cevap zamanı gelecekte olmalı',
      'The answer deadline must be in the future');
  static String get pollErrDeadlineAfterStart => _t(
      'Son cevap zamanı mesai başlangıcından sonra olamaz',
      'The answer deadline cannot be after the overtime starts');
  static String get pollErrQuota =>
      _t('Kontenjan en az 1 olmalı', 'Quota must be at least 1');
  static String get pollShortDeadline => _t(
      'Son cevap zamanına 1 saatten az var. Bildirim gecikebileceği için bazı personel anketi zamanında göremeyebilir.',
      'The deadline is less than 1 hour away. Because notifications can be delayed, some staff may not see the poll in time.');
  static String get pollCreateConfirmTitle =>
      _t('Anket gönderilsin mi?', 'Send this poll?');
  static String pollCreateConfirm(int n) => _t(
      'Anket $n kişiye gönderilecek.', 'The poll will be sent to $n people.');
  static String pollCreated(int n) =>
      _t('Anket $n kişiye gönderildi', 'Poll sent to $n people');
  static String pollCounts(int yes, int no, int none) => _t(
      'Katılacak $yes · Katılamayacak $no · Yanıtsız $none',
      'Attending $yes · Not attending $no · No answer $none');
  static String get pollStatYes => _t('Katılacak', 'Attending');
  static String get pollStatNo => _t('Katılamayacak', 'Not attending');
  static String get pollStatNone => _t('Yanıtsız', 'No answer');
  static String get pollFilterMismatch => _t('Uyuşmazlık', 'Mismatch');
  static String pollQuotaOf(int yes, int quota) =>
      _t('Kontenjan: $yes / $quota', 'Quota: $yes / $quota');
  static String get pollQuotaFull => _t('Kontenjan doldu', 'Quota reached');
  static String get pollClose => _t('Anketi kapat', 'Close poll');
  static String get pollCloseConfirm => _t(
      'Anket kapatılırsa personel cevap veremez ve cevabını değiştiremez. Bu işlem geri alınamaz.',
      'Once closed, staff can no longer answer or change their answer. This cannot be undone.');
  static String get pollClosedDone => _t('Anket kapatıldı', 'Poll closed');
  static String get pollRemind =>
      _t('Yanıtsızlara hatırlat', 'Remind unanswered');
  static String pollReminded(int n) =>
      _t('$n kişiye hatırlatma gönderildi', 'Reminder sent to $n people');
  static String get pollRemindUnavailable => _t(
      'Sunucuda anlık bildirim tanımlı değil. Yanıtsız personele uygulama, son cevap saatine 1 saat kala kendiliğinden hatırlatır.',
      'Push notifications are not configured on the server. The app reminds unanswered staff by itself 1 hour before the deadline.');
  static String pollActualOut(String hm) => _t('Çıkış: $hm', 'Left at: $hm');
  static String get pollMismatchYesLeft =>
      _t('Katılacağım dedi, erken çıktı', 'Said yes, left early');
  static String get pollMismatchNoStayed =>
      _t('Katılamayacağım dedi, kaldı', 'Said no, stayed');
  static String get pollStayed => _t('Kaldı', 'Stayed');
  static String get pollColAnswer => _t('Cevap', 'Answer');
  static String get pollColNote => _t('Not', 'Note');
  static String get pollColAnsweredAt => _t('Cevap zamanı', 'Answered at');
  static String get pollColActualOut =>
      _t('Gerçekleşen çıkış', 'Actual check-out');
  static String get pollColMismatch => _t('Uyuşmazlık', 'Mismatch');
  static String get pollDelayNote => _t(
      'Anket bildirimi Android\'de yaklaşık 15 dakika içinde, iPhone\'da uygulama açıldığında ulaşır. Son cevap zamanını buna göre seçin.',
      'The poll notification arrives within about 15 minutes on Android and when the app is opened on iPhone. Choose the deadline accordingly.');
  static String pollChanged(int n) =>
      _t('$n kez değiştirdi', 'changed $n times');
}
