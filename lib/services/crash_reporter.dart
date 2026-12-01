import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase Crashlytics sarmalayıcısı.
///
/// Android'de `android/app/google-services.json`, iOS'ta
/// `ios/Runner/GoogleService-Info.plist` yoksa Firebase başlatılamaz ve
/// raporlama sessizce kapalı kalır; uygulama normal çalışır.
class CrashReporter {
  static bool _enabled = false;
  static bool get enabled => _enabled;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(!kDebugMode);
      _enabled = true;
    } catch (e) {
      _enabled = false;
      debugPrint('Crashlytics devre dışı: $e');
    }

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      if (_enabled) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      }
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Yakalanmamış hata: $error');
      if (_enabled) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      }
      return true;
    };
  }

  /// Yakalanmış ama raporlanması istenen hatalar için
  static void record(Object error, StackTrace? stack, {String? reason}) {
    if (!_enabled) return;
    FirebaseCrashlytics.instance.recordError(error, stack, reason: reason);
  }
}
