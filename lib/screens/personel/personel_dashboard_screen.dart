import 'package:flutter/material.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/rating_dialog.dart';
import '../../services/update_service.dart';
import '../../widgets/today_card.dart';
import '../../widgets/notification_bell.dart';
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
                child: Column(children: [
                  // ═══ BUGÜN KARTI ═══
                  TodayCard(key: _todayKey),
                  const SizedBox(height: AppDimens.spacingSm),
                  // ═══ GİRİŞ-ÇIKIŞ BUTONLARI — 2 kart yan yana ═══
                  Row(children: [
                    // Konum ile — primary renk
                    Expanded(
                        child: _BigActionCard(
                      color: AppColors.primary,
                      icon: Icons.my_location,
                      label: AppStrings.cardLocation,
                      onTap: () =>
                          _goCheckIn(context, const LocationCheckInScreen()),
                    )),
                    const SizedBox(width: AppDimens.spacingXs),
                    // QR + Konum — primary_dark renk
                    Expanded(
                        child: _BigActionCard(
                      color: AppColors.primaryDark,
                      icon: Icons.camera_alt,
                      label: AppStrings.cardQr,
                      onTap: () => _goCheckIn(context, const QrCheckInScreen()),
                    )),
                  ]),
                  const SizedBox(height: AppDimens.spacingSm),

                  // ═══ MENÜ KARTLARI — sol renkli çizgi ═══
                  MenuCard(
                    accentColor: AppColors.statusInfo,
                    title: AppStrings.titleAttendanceReport,
                    subtitle: AppStrings.menuAttendanceSub,
                    onTap: () => _go(context, const AttendanceReportScreen()),
                  ),
                  MenuCard(
                    accentColor: AppColors.statusSuccess,
                    title: AppStrings.titleLeaveRequest,
                    subtitle: AppStrings.menuLeaveSub,
                    onTap: () => _go(context, const LeaveRequestScreen()),
                  ),
                  MenuCard(
                    accentColor: AppColors.accent,
                    title: AppStrings.titleAdvanceRequest,
                    subtitle: AppStrings.menuAdvanceSub,
                    onTap: () => _go(context, const AdvanceRequestScreen()),
                  ),
                  MenuCard(
                    accentColor: AppColors.statusWarning,
                    title: AppStrings.titleMonthlyOvertime,
                    subtitle: AppStrings.menuOvertimeSub,
                    onTap: () => _go(context, const MonthlyOvertimeScreen()),
                  ),
                  const SizedBox(height: AppDimens.spacingLg),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _go(BuildContext ctx, Widget screen) =>
      Navigator.push(ctx, MaterialPageRoute(builder: (_) => screen));

  /// Giriş-çıkış ekranından dönünce "Bugün" kartını yenile
  Future<void> _goCheckIn(BuildContext ctx, Widget screen) async {
    await Navigator.push(ctx, MaterialPageRoute(builder: (_) => screen));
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
