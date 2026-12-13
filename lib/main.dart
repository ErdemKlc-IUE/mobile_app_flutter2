import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'constants/app_theme.dart';
import 'constants/api_config.dart';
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
import 'services/app_config_service.dart';
import 'services/app_settings.dart';
import 'services/home_widget_service.dart';
import 'services/shortcut_service.dart';
import 'widgets/app_shell.dart';
import 'services/background_service.dart';
import 'services/check_in_flow.dart';
import 'services/check_in_guard.dart';
import 'services/crash_reporter.dart';
import 'services/device_capabilities.dart';
import 'services/device_registration.dart';
import 'services/message_service.dart';
import 'services/poll_service.dart';
import 'screens/personel/poll_answer_screen.dart';
import 'screens/personel/messages_screen.dart';
import 'services/notification_service.dart';
import 'services/screen_access.dart';
import 'models/app_config.dart';
import 'screens/patron/pending_requests_screen.dart';
import 'screens/personel/advance_request_screen.dart';
import 'screens/personel/leave_request_screen.dart';

export 'services/api_service.dart' show apiErrorMessage, isOfflineError;

late SessionManager sessionManager;
late ApiService apiService;
late CheckInGuard checkInGuard;
late AppSettings appSettings;

/// Sunucudan gelen uygulama ayarları (ekran yetkileri, süreler, dışa aktarma)
late AppConfigService appConfig;
late MessageService messageService;
late PollService pollService;

/// pubspec.yaml'daki sürüm (ör. "1.1.0")
String appVersion = '';

/// Uygulamanın derleme numarası (pubspec'teki +N); okunamazsa 0
int appBuild = 0;

/// Uygulama genelinde navigator erişimi (401 yönlendirmesi için)
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase Crashlytics + global hata yakalayıcılar (yapılandırma yoksa pasif)
  await CrashReporter.init();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('tr_TR', null);
  await initializeDateFormatting('en_US', null);

  try {
    final info = await PackageInfo.fromPlatform();
    appVersion = info.version;
    appBuild = int.tryParse(info.buildNumber) ?? 0;
  } catch (_) {}
  await DeviceCapabilities.init();

  sessionManager = SessionManager();
  await sessionManager.init();
  final prefs = await SharedPreferences.getInstance();
  await _resetIfServerChanged(prefs);
  apiService = ApiService(sessionManager);
  appConfig = AppConfigService(prefs, sessionManager, apiService);
  appConfig.loadCached();
  apiService.onScreenDisabled = () => appConfig.refresh(force: true);
  messageService = MessageService(prefs, sessionManager, apiService,
      screenAllowed: () => MessageService.allowedBy(appConfig.value));
  pollService = PollService(prefs, sessionManager, apiService,
      screenAllowed: () => PollService.allowedBy(appConfig.value));
  // Yetki kapanınca rozet ve kartlar temizlenir, açılınca yeniden okunur
  var messagesAllowed = MessageService.allowedBy(appConfig.value);
  var pollsAllowed = PollService.allowedBy(appConfig.value);
  appConfig.current.addListener(() {
    final now = MessageService.allowedBy(appConfig.value);
    if (now != messagesAllowed) {
      messagesAllowed = now;
      messageService.sync();
    }
    final polls = PollService.allowedBy(appConfig.value);
    if (polls != pollsAllowed) {
      pollsAllowed = polls;
      pollService.sync();
    }
  });
  checkInGuard = CheckInGuard(prefs,
      durations: () => appConfig.value.guard,
      serverConfirms: () => appConfig.value.fromServer);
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
  // Ekran yetkileri değişince kısayollar yeniden kurulur
  appConfig.current.addListener(ShortcutService.refresh);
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
/// Uygulama farklı bir API sunucusuyla derlendiyse (canlı ↔ test) eski
/// sunucunun oturumu ve önbelleği yeni sunucuda geçersizdir: temizlenir.
Future<void> _resetIfServerChanged(SharedPreferences prefs) async {
  const key = 'api_base_url';
  final previous = prefs.getString(key);
  if (previous != null && previous != ApiConfig.baseUrl) {
    if (sessionManager.isPatronLoggedIn) {
      await sessionManager.logoutPatron();
    } else if (sessionManager.isLoggedIn) {
      await sessionManager.logoutPersonel();
    }
    await ApiCache.clear();
  }
  await prefs.setString(key, ApiConfig.baseUrl);
}

/// [waitForConfig]: girişten hemen sonra sunucu ayarları (kapalı ekranlar)
/// ana ekran açılmadan önce alınsın diye kısa süre beklenir.
Future<void> onSessionStarted({bool waitForConfig = false}) async {
  appConfig.loadCached();
  final refresh = appConfig.refresh(force: true);
  if (waitForConfig) {
    await refresh.timeout(const Duration(seconds: 4), onTimeout: () {});
  }
  await BackgroundService.register();
  ShortcutService.refresh();
  // Beklemeden: cihaz kaydı (her girişte yenilenir) ve mesaj kontrolü
  SharedPreferences.getInstance().then((prefs) => DeviceRegistration.sync(
      prefs, sessionManager, apiService,
      appBuild: appBuild, force: true));
  refresh.whenComplete(() {
    messageService.sync();
    pollService.sync();
  });
  if (!sessionManager.isPatron) {
    await NotificationService.scheduleReminders(
        settings: appSettings, personnelId: sessionManager.personnelId);
  }
}

/// Oturum kapandığında arka plan görevleri ve hatırlatıcılar iptal edilir
Future<void> onSessionEnded() async {
  messageService.reset();
  pollService.reset();
  await appConfig.clear();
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
  final patron = sessionManager.isPatron;
  final poll = NotifPayload.parsePoll(payload);
  if (poll != null) {
    if (!patron) openPollFromNotification(nav, poll.$1, poll.$2);
    return;
  }
  switch (payload) {
    case NotifPayload.approvals:
      if (patron) {
        nav.push(
            MaterialPageRoute(builder: (_) => const PendingRequestsScreen()));
      }
    case NotifPayload.leave:
      if (!patron) {
        ScreenAccess.open(nav.context, ScreenKey.leaveRequest,
            (_) => const LeaveRequestScreen());
      }
    case NotifPayload.advance:
      if (!patron) {
        ScreenAccess.open(nav.context, ScreenKey.advanceRequest,
            (_) => const AdvanceRequestScreen());
      }
    case NotifPayload.messages:
      if (!patron) {
        ScreenAccess.open(
            nav.context, ScreenKey.messages, (_) => const MessagesScreen());
      }
    default:
      break; // hatırlatıcı: ana ekran zaten açık
  }
}

/// Anket bildirimine (ya da "Katılacağım / Katılamayacağım" düğmesine)
/// dokunuldu. Düğmeyle gelindiyse cevap hemen gönderilir ve sonuç gösterilir;
/// gönderilemezse ya da düğme yoksa cevap ekranı açılır.
Future<void> openPollFromNotification(
    NavigatorState nav, int pollId, String? answer) async {
  if (!ScreenAccess.allowed(ScreenKey.overtimePolls)) {
    ScreenAccess.open(
        nav.context, ScreenKey.overtimePolls, (_) => const MyPollsScreen());
    return;
  }
  final poll = await pollService.find(pollId);
  if (!nav.mounted) return;
  if (poll == null) {
    // Anket kapanmış ya da okunamadı: liste açılır
    nav.push(MaterialPageRoute(builder: (_) => const MyPollsScreen()));
    return;
  }
  if (answer != null && poll.answer != answer) {
    try {
      await pollService.answer(poll, answer, note: poll.responseNote);
      if (!nav.mounted) return;
      ScaffoldMessenger.of(nav.context).showSnackBar(SnackBar(
          content: Text(AppStrings.pollAnswerSaved(pollAnswerLabel(answer))),
          backgroundColor: AppColors.statusSuccess));
      return;
    } catch (_) {
      if (!nav.mounted) return;
    }
  }
  final current = await pollService.find(pollId) ?? poll;
  if (!nav.mounted) return;
  nav.push(MaterialPageRoute(builder: (_) => PollAnswerScreen(poll: current)));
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
    if (state == AppLifecycleState.resumed) {
      appConfig.refresh();
      // iOS'ta arka plan kontrolü garanti olmadığı için uygulama her öne
      // geldiğinde kontrol turu çalışır (yeni mesaj bildirimi dahil).
      final check =
          Platform.isIOS ? BackgroundService.runOnce() : Future<void>.value();
      check.whenComplete(() {
        messageService.sync();
        pollService.sync();
      });
      if (sessionManager.isLoggedIn) {
        DeviceRegistration.sync(appSettings.prefs, sessionManager, apiService,
            appBuild: appBuild);
      }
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
    applySystemBars();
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

    final theme = AppTheme.build();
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
      builder: buildAppShell,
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
