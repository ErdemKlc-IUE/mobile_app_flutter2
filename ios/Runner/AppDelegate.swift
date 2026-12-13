import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Uygulama ön plandayken de yerel bildirimlerin gösterilmesi için
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate

    // Arka plan yenilemesi (BGAppRefreshTask): yeni mesaj ve talep kontrolü.
    // Kimlik Info.plist'teki BGTaskSchedulerPermittedIdentifiers ve Dart
    // tarafındaki iosPeriodicTask ile aynı olmalı. Zamanı iOS belirler.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "tr.com.onlinepdks.mobile.refresh",
      earliestBeginInSeconds: NSNumber(value: 15 * 60))
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
