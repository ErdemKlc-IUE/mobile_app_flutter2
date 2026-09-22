import 'dart:io';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

/// Play Store / App Store değerlendirme pop-up'ının gösterim kurallarını yönetir.
///
/// Kurallar:
///  - Kullanıcı "Değerlendir" butonuna basıp store ekranına gittiyse pop-up bir daha çıkmaz.
///  - Aksi halde en fazla [AppReviewConfig.intervalDays] günde (haftada) bir kez çıkar.
///  - İlk gösterimde "Kapat" butonu [AppReviewConfig.firstShowCloseDelaySeconds]
///    saniye boyunca pasiftir.
class ReviewService {
  /// Oturum kapatıldığında silinmemesi gereken anahtarlar.
  static const String keyRated = 'review_rated';
  static const String keyLastShown = 'review_last_shown';
  static const String keyShowCount = 'review_show_count';

  static const List<String> persistentKeys = [
    keyRated,
    keyLastShown,
    keyShowCount
  ];

  /// Pop-up şu an gösterilmeli mi?
  static Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();

    // Store ekranına gitmişse bir daha gösterme
    if (prefs.getBool(keyRated) ?? false) return false;

    final lastMs = prefs.getInt(keyLastShown);
    if (lastMs == null) return true; // ilk gösterim

    final last = DateTime.fromMillisecondsSinceEpoch(lastMs);
    final diff = DateTime.now().difference(last);
    return diff.inDays >= AppReviewConfig.intervalDays;
  }

  /// Bu, pop-up'ın kaçıncı gösterimi olacak (1 = ilk gösterim).
  static Future<int> nextShowIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getInt(keyShowCount) ?? 0) + 1;
  }

  /// Pop-up ekrana geldiğinde çağrılır.
  static Future<void> markShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(keyLastShown, DateTime.now().millisecondsSinceEpoch);
    await prefs.setInt(keyShowCount, (prefs.getInt(keyShowCount) ?? 0) + 1);
  }

  /// Kullanıcı "Değerlendir" dedikten sonra çağrılır — pop-up bir daha çıkmaz.
  static Future<void> markRated() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyRated, true);
  }

  /// İlgili mağazanın uygulama sayfasını açar.
  /// Android → Play Store, iOS → App Store.
  static Future<bool> openStoreListing() async {
    try {
      final review = InAppReview.instance;
      if (Platform.isIOS) {
        if (AppReviewConfig.iosAppStoreId.isEmpty) return false;
        await review.openStoreListing(
            appStoreId: AppReviewConfig.iosAppStoreId);
      } else {
        await review.openStoreListing();
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
