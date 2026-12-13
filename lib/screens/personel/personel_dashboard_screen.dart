import 'package:flutter/material.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/rating_dialog.dart';
import '../../services/update_service.dart';
import '../../widgets/today_card.dart';
import '../../widgets/notification_bell.dart';
import '../../models/app_config.dart';
import '../../widgets/update_banner.dart';
import '../../widgets/important_message_card.dart';
import '../../widgets/open_poll_card.dart';
import 'poll_answer_screen.dart';
import '../../widgets/background_health_card.dart';
import '../../services/screen_access.dart';
import '../settings_screen.dart';
import 'location_checkin_screen.dart';
import 'qr_checkin_screen.dart';
import 'attendance_report_screen.dart';
import 'leave_request_screen.dart';
import 'advance_request_screen.dart';
import 'monthly_overtime_screen.dart';

/// activity_personel_dashboard.xml birebir karşılığı
class PersonelDashboardScreen extends StatefulWidget {
  const PersonelDashboardScreen({super.key});
  @override
  State<PersonelDashboardScreen> createState() =>
      _PersonelDashboardScreenState();
}

class _PersonelDashboardScreenState extends State<PersonelDashboardScreen> {
  final _todayKey = GlobalKey<TodayCardState>();
  @override
  void initState() {
    super.initState();
    // İlk kare çizildikten sonra değerlendirme pop-up'ını kontrol et
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await maybeAskNotificationPermission();
      if (mounted) maybeShowRatingDialog(context);
      if (mounted) UpdateService.checkAndPrompt(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Üst bar — primary renk
            Container(
              color: AppColors.primary,
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: AppDimens.toolbarHeight,
                  child: Padding(
                    padding: const EdgeInsets.only(
                        left: AppDimens.spacingMd, right: AppDimens.spacingXs),
                    child: Row(children: [
                      Expanded(
                          child: Text(AppStrings.personelPanel,
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.white))),
                      const NotificationBell(),
                      IconButton(
                          tooltip: AppStrings.titleSettings,
                          icon: const Icon(Icons.settings_outlined,
                              color: AppColors.white),
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SettingsScreen()))),
                    ]),
                  ),
                ),
              ),
            ),

            // Hoşgeldin
            Padding(
              padding: const EdgeInsets.all(AppDimens.spacingMd),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(AppStrings.welcome(sessionManager.personnelName),
                    style: TextStyle(
                        fontSize: AppDimens.textSubtitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
              ),
            ),

            // İçerik
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppDimens.spacingMd),
                child: ValueListenableBuilder<AppConfig>(
                  valueListenable: appConfig.current,
                  builder: (context, config, _) =>
                      Column(children: _content(context, config)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Ana ekran içeriği; yöneticinin kapattığı ekranların kartları çizilmez.
  List<Widget> _content(BuildContext context, AppConfig config) {
    bool on(ScreenKey k) => config.isScreenAllowed(k);
    final location = on(ScreenKey.locationCheckin);
    final qr = on(ScreenKey.qrCheckin);
    return [
      const UpdateBanner(),
      const BackgroundHealthCard(),
      if (on(ScreenKey.messages)) const ImportantMessageCard(),
      if (on(ScreenKey.overtimePolls)) const OpenPollCards(),
      // ═══ BUGÜN KARTI ═══ (günlük rapora dayanır)
      if (on(ScreenKey.attendanceReport)) ...[
        TodayCard(key: _todayKey),
        const SizedBox(height: AppDimens.spacingSm),
      ],
      // ═══ GİRİŞ-ÇIKIŞ BUTONLARI ═══
      if (location || qr)
        Row(children: [
          if (location)
            Expanded(
                child: _BigActionCard(
              color: AppColors.primary,
              icon: Icons.my_location,
              label: AppStrings.cardLocation,
              onTap: () => _goCheckIn(context, ScreenKey.locationCheckin,
                  (_) => const LocationCheckInScreen()),
            )),
          if (location && qr) const SizedBox(width: AppDimens.spacingXs),
          if (qr)
            Expanded(
                child: _BigActionCard(
              color: AppColors.primaryDark,
              icon: Icons.camera_alt,
              label: AppStrings.cardQr,
              onTap: () => _goCheckIn(
                  context, ScreenKey.qrCheckin, (_) => const QrCheckInScreen()),
            )),
        ])
      else
        const _CheckinByDeviceCard(),
      const SizedBox(height: AppDimens.spacingSm),

      // ═══ MENÜ KARTLARI — sol renkli çizgi ═══
      if (on(ScreenKey.attendanceReport))
        MenuCard(
          accentColor: AppColors.statusInfo,
          title: AppStrings.titleAttendanceReport,
          subtitle: AppStrings.menuAttendanceSub,
          onTap: () => ScreenAccess.open(context, ScreenKey.attendanceReport,
              (_) => const AttendanceReportScreen()),
        ),
      if (on(ScreenKey.leaveRequest))
        MenuCard(
          accentColor: AppColors.statusSuccess,
          title: AppStrings.titleLeaveRequest,
          subtitle: AppStrings.menuLeaveSub,
          onTap: () => ScreenAccess.open(context, ScreenKey.leaveRequest,
              (_) => const LeaveRequestScreen()),
        ),
      if (on(ScreenKey.advanceRequest))
        MenuCard(
          accentColor: AppColors.accent,
          title: AppStrings.titleAdvanceRequest,
          subtitle: AppStrings.menuAdvanceSub,
          onTap: () => ScreenAccess.open(context, ScreenKey.advanceRequest,
              (_) => const AdvanceRequestScreen()),
        ),
      if (on(ScreenKey.monthlyOvertime))
        MenuCard(
          accentColor: AppColors.statusWarning,
          title: AppStrings.titleMonthlyOvertime,
          subtitle: AppStrings.menuOvertimeSub,
          onTap: () => ScreenAccess.open(context, ScreenKey.monthlyOvertime,
              (_) => const MonthlyOvertimeScreen()),
        ),
      if (config.fromServer && on(ScreenKey.overtimePolls))
        MenuCard(
          accentColor: AppColors.statusInfo,
          title: AppStrings.titleMyPolls,
          subtitle: AppStrings.myPollsSubtitle,
          onTap: () => ScreenAccess.open(
              context, ScreenKey.overtimePolls, (_) => const MyPollsScreen()),
        ),
      const SizedBox(height: AppDimens.spacingLg),
    ];
  }

  /// Giriş-çıkış ekranından dönünce "Bugün" kartını yenile
  Future<void> _goCheckIn(
      BuildContext ctx, ScreenKey key, WidgetBuilder builder) async {
    await ScreenAccess.open(ctx, key, builder);
    _todayKey.currentState?.reload();
  }
}

/// Üstteki büyük renkli kart (Konum/QR)
class _BigActionCard extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _BigActionCard(
      {required this.color,
      required this.icon,
      required this.label,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        splashColor: Colors.white24,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.spacingMd),
          child: Column(children: [
            Icon(icon, color: AppColors.white, size: AppDimens.iconSizeLg),
            const SizedBox(height: AppDimens.spacingSm),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: FontWeight.bold,
                    color: AppColors.white)),
          ]),
        ),
      ),
    );
  }
}

/// QR ve konum ile giriş ikisi de kapalıyken gösterilen bilgi kartı
class _CheckinByDeviceCard extends StatelessWidget {
  const _CheckinByDeviceCard();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(children: [
          Icon(Icons.sensor_door_outlined,
              color: AppColors.textSecondary, size: 28),
          const SizedBox(width: AppDimens.spacingSm),
          Expanded(
              child: Text(AppStrings.checkinByDeviceInfo,
                  style: TextStyle(
                      fontSize: AppDimens.textBody,
                      color: AppColors.textSecondary))),
        ]),
      );
}
