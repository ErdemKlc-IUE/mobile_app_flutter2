import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'constants/app_theme.dart';
import 'constants/app_strings.dart';
import 'services/session_manager.dart';
import 'services/api_service.dart';
import 'screens/module_selection_screen.dart';
import 'screens/personel/personel_dashboard_screen.dart';
import 'screens/patron/patron_dashboard_screen.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

import 'services/api_cache.dart';
import 'services/app_settings.dart';
import 'services/home_widget_service.dart';
import 'services/shortcut_service.dart';
import 'widgets/app_lock.dart';
import 'widgets/offline_banner.dart';
import 'services/background_service.dart';
import 'services/check_in_flow.dart';
import 'services/check_in_guard.dart';
import 'services/crash_reporter.dart';
import 'services/notification_service.dart';
import 'screens/patron/pending_requests_screen.dart';
import 'screens/personel/advance_request_screen.dart';
import 'screens/personel/leave_request_screen.dart';

export 'services/api_service.dart' show apiErrorMessage, isOfflineError;

late SessionManager sessionManager;
late ApiService apiService;
late CheckInGuard checkInGuard;
late AppSettings appSettings;

/// pubspec.yaml'daki sürüm (ör. "1.1.0")
String appVersion = '';

/// Uygulama genelinde navigator erişimi (401 yönlendirmesi için)
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase Crashlytics + global hata yakalayıcılar (yapılandırma yoksa pasif)
  await CrashReporter.init();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('tr_TR', null);
  await initializeDateFormatting('en_US', null);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: AppColors.primaryDark,
    systemNavigationBarColor: AppColors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  try {
    appVersion = (await PackageInfo.fromPlatform()).version;
  } catch (_) {}

  sessionManager = SessionManager();
  await sessionManager.init();
  apiService = ApiService(sessionManager);
  checkInGuard = CheckInGuard(await SharedPreferences.getInstance());
  appSettings = await AppSettings.load();

  // Yerel bildirimler ve arka plan kontrolü
  await NotificationService.init();
  NotificationService.onTap = handleNotificationPayload;
  CheckInFlow.onCheckInSuccess = (dir) async {
    await NotificationService.cancelTodayReminder(dir);
    await NotificationService.scheduleReminders(
        settings: appSettings, personnelId: sessionManager.personnelId);
  };
  BackgroundService.widgetUpdater = HomeWidgetService.refresh;
  if (sessionManager.isLoggedIn) await onSessionStarted();

  // 401 oturum süresi dolduğunda login ekranına yönlendir
  apiService.onSessionExpired = () {
    final ctx = navigatorKey.currentContext;
    if (ctx != null) {
      if (sessionManager.isPatron) {
        sessionManager.logoutPatron();
      } else {
        checkInGuard.clear(sessionManager.personnelId);
        sessionManager.logoutPersonel();
      }
      onSessionEnded();
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ModuleSelectionScreen()),
        (_) => false,
      );
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text(AppStrings.errorSessionExpired),
          backgroundColor: AppColors.statusDanger,
        ),
      );
    }
  };

  runApp(OnlinePDKSApp());
  ShortcutService.init();

  // Uygulama bir bildirime dokunularak açıldıysa ilgili ekrana git
  final launch = await NotificationService.launchPayload();
  if (launch != null) {
    WidgetsBinding.instance
        .addPostFrameCallback((_) => handleNotificationPayload(launch));
  }
}

/// Oturum açıldığında / uygulama oturum açıkken başladığında
Future<void> onSessionStarted() async {
  await BackgroundService.register();
  ShortcutService.refresh();
  if (!sessionManager.isPatron) {
    await NotificationService.scheduleReminders(
        settings: appSettings, personnelId: sessionManager.personnelId);
  }
}

/// Oturum kapandığında arka plan görevleri ve hatırlatıcılar iptal edilir
Future<void> onSessionEnded() async {
  await BackgroundService.cancel();
  await NotificationService.cancelAllReminders();
  await ApiCache.clear();
  await HomeWidgetService.showLoggedOut();
  ShortcutService.refresh();
}

/// Dashboard ilk açıldığında bildirim iznini bir kez ister (Android 13+, iOS)
Future<void> maybeAskNotificationPermission() async {
  if (appSettings.notificationPermissionAsked) return;
  appSettings.notificationPermissionAsked = true;
  await NotificationService.requestPermission();
}

/// Bildirime dokununca ilgili ekranı açar
void handleNotificationPayload(String? payload) {
  final nav = navigatorKey.currentState;
  if (nav == null || !sessionManager.isLoggedIn) return;
  Widget? screen;
  switch (payload) {
    case NotifPayload.approvals:
      if (sessionManager.isPatron) screen = const PendingRequestsScreen();
    case NotifPayload.leave:
      if (!sessionManager.isPatron) screen = const LeaveRequestScreen();
    case NotifPayload.advance:
      if (!sessionManager.isPatron) screen = const AdvanceRequestScreen();
    default:
      screen = null; // hatırlatıcı: ana ekran zaten açık
  }
  if (screen != null) nav.push(MaterialPageRoute(builder: (_) => screen!));
}

/// Uygulama kökü: tema, dil, biyometrik kilit ve çevrimdışı bandı burada yönetilir.
final GlobalKey<OnlinePDKSAppState> appRootKey =
    GlobalKey<OnlinePDKSAppState>();

class OnlinePDKSApp extends StatefulWidget {
  OnlinePDKSApp() : super(key: appRootKey);

  @override
  State<OnlinePDKSApp> createState() => OnlinePDKSAppState();
}

class OnlinePDKSAppState extends State<OnlinePDKSApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    applyAppearance(rebuild: false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => applyAppearance();

  @override
  void didChangeLocales(List<Locale>? locales) => applyAppearance();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // iOS'ta arka plan görevi olmadığı için talepler açılışta kontrol edilir
    if (state == AppLifecycleState.resumed && Platform.isIOS) {
      BackgroundService.runOnce();
    }
  }

  /// Tema ve dil ayarlarını uygular; değiştiyse tüm ekranları yeniden çizer.
  void applyAppearance({bool rebuild = true}) {
    final platform = WidgetsBinding.instance.platformDispatcher;
    final mode = appSettings.themeMode;
    final dark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system &&
            platform.platformBrightness == Brightness.dark);
    final lang = appSettings.language;
    final en = lang == 'en' ||
        (lang == 'system' && platform.locale.languageCode != 'tr');
    final changed = dark != AppColors.isDark || en != AppStrings.isEnglish;
    AppColors.isDark = dark;
    AppStrings.isEnglish = en;
    if (!rebuild || !changed || !mounted) return;
    setState(() {});
    // Renk ve metinler getter olduğu için tüm alt ağacı yeniden çiz
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void visit(Element e) {
        e.markNeedsBuild();
        e.visitChildren(visit);
      }

      if (mounted) (context as Element).visitChildren(visit);
    });
    ShortcutService.refresh();
  }

  ThemeData _theme() {
    final dark = AppColors.isDark;
    return ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: dark ? Brightness.dark : Brightness.light,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.cardBackground,
        onPrimary: AppColors.textOnPrimary,
        onSurface: AppColors.textPrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
            color: AppColors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 2,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
      ),
      dialogTheme: DialogThemeData(backgroundColor: AppColors.cardBackground),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          minimumSize: const Size(double.infinity, AppDimens.buttonHeight),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.buttonRadius)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
          borderSide: BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
          borderSide: BorderSide(color: AppColors.divider),
        ),
        hintStyle: TextStyle(color: AppColors.textHint),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppDimens.spacingMd, vertical: 14),
      ),
      dividerColor: AppColors.divider,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Release modda kırmızı hata ekranı yerine kullanıcı dostu ekran göster
    if (kReleaseMode) {
      ErrorWidget.builder = (details) => Material(
            color: AppColors.background,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDimens.spacingLg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        size: 64, color: AppColors.statusWarning),
                    const SizedBox(height: AppDimens.spacingMd),
                    Text(AppStrings.errorScreenTitle,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: AppDimens.spacingSm),
                    Text(AppStrings.errorScreenBody,
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
          );
    }

    final theme = _theme();
    return MaterialApp(
      title: 'OnlinePDKS',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      // ══════ Yerelleştirme (takvim / saat seçici dahil) ══════
      locale: AppStrings.locale,
      supportedLocales: const [Locale('tr', 'TR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Saat seçici her zaman 24 saat formatında; biyometrik kilit ve
      // çevrimdışı bandı tüm ekranların üzerinde
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: AppLock(
          child: Column(children: [
            Expanded(child: child ?? const SizedBox.shrink()),
            const OfflineBanner(),
          ]),
        ),
      ),
      theme: theme,
      darkTheme: theme,
      themeMode: AppColors.isDark ? ThemeMode.dark : ThemeMode.light,
      home: _getInitialScreen(),
    );
  }

  Widget _getInitialScreen() {
    if (sessionManager.isPersonelLocked) return const PersonelDashboardScreen();
    if (sessionManager.isPatronLoggedIn) return const PatronDashboardScreen();
    return const ModuleSelectionScreen();
  }
}
