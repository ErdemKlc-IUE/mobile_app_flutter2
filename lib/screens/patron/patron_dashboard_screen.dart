import 'package:flutter/material.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_constants.dart';
import '../../models/dashboard_summary.dart';
import '../../models/department.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/rating_dialog.dart';
import '../../services/background_service.dart';
import '../../services/home_widget_service.dart';
import '../../services/update_service.dart';
import '../../widgets/notification_bell.dart';
import '../module_selection_screen.dart';
import '../settings_screen.dart';
import 'approval_list_screen.dart';
import 'personnel_detail_screen.dart';
import 'late_early_list_screen.dart';
import 'leave_calendar_screen.dart';
import 'screen_policy_screen.dart';
import 'sent_messages_screen.dart';
import 'polls_screen.dart';
import '../../services/device_registration.dart';
import '../../models/app_config.dart';
import '../../widgets/update_banner.dart';
import '../../widgets/background_health_card.dart';
import 'pending_requests_screen.dart';

/// activity_patron_dashboard.xml birebir karşılığı
class PatronDashboardScreen extends StatefulWidget {
  const PatronDashboardScreen({super.key});
  @override
  State<PatronDashboardScreen> createState() => _PatronDashboardScreenState();
}

class _PatronDashboardScreenState extends State<PatronDashboardScreen> {
  DashboardSummary _summary = DashboardSummary();
  List<Department> _depts = [];
  int? _selectedDeptId;
  int _annualC = 0, _dailyC = 0, _hourlyC = 0, _advanceC = 0;
  int _overtimeC = 0, _undertimeC = 0;
  bool _puantajLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
    // İlk kare çizildikten sonra değerlendirme pop-up'ını kontrol et
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await maybeAskNotificationPermission();
      if (mounted) maybeShowRatingDialog(context);
      if (mounted) UpdateService.checkAndPrompt(context);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  Future<void> _loadAll() async {
    _error = null;
    await Future.wait(
        [_loadDepts(), _loadSummary(), _loadOvertime(), _loadApprovals()]);
    if (mounted) setState(() {});
  }

  Future<void> _loadDepts() async {
    try {
      _depts = await apiService.getDepartments();
    } catch (_) {}
  }

  Future<void> _calculatePuantaj() async {
    setState(() => _puantajLoading = true);
    try {
      final now = DateTime.now();
      final resp = await apiService.calculateDailyAttendance(
          startDate: now, endDate: now);
      if (!mounted) return;
      if (resp.success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(resp.message ?? AppStrings.puantajSuccess),
          backgroundColor: AppColors.statusSuccess,
        ));
        await _loadAll();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(resp.message ?? AppStrings.puantajFailed),
          backgroundColor: AppColors.statusDanger,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppStrings.puantajFailedLong),
          backgroundColor: AppColors.statusDanger,
        ));
      }
    } finally {
      if (mounted) setState(() => _puantajLoading = false);
    }
  }

  Future<void> _loadSummary() async {
    try {
      _summary =
          await apiService.getDashboardSummary(departmentId: _selectedDeptId);
      if (_selectedDeptId == null) HomeWidgetService.showPatron(_summary);
    } catch (e) {
      _error = apiErrorMessage(e);
    }
  }

  Future<void> _loadOvertime() async {
    try {
      final d = await apiService.getLateEarlyReport();
      _overtimeC = d.where((r) => r.type == OvertimeType.overtime).length;
      _undertimeC = d.where((r) => r.type == OvertimeType.undertime).length;
    } catch (_) {}
  }

  Future<void> _loadApprovals() async {
    try {
      final r = await Future.wait([
        apiService.getPendingLeaveRequests(
            type: LeaveType.annual, status: RequestStatus.pending),
        apiService.getPendingLeaveRequests(
            type: LeaveType.daily, status: RequestStatus.pending),
        apiService.getPendingLeaveRequests(
            type: LeaveType.hourly, status: RequestStatus.pending),
        apiService.getPendingAdvanceRequests(status: RequestStatus.pending),
      ]);
      _annualC = r[0].length;
      _dailyC = r[1].length;
      _hourlyC = r[2].length;
      _advanceC = (r[3] as List).length;
      // Uygulamada görülen talepler için arka planda tekrar bildirim üretme
      final seen = <String>{
        for (final e in r[0]) '${LeaveType.annual}:${(e as dynamic).id}',
        for (final e in r[1]) '${LeaveType.daily}:${(e as dynamic).id}',
        for (final e in r[2]) '${LeaveType.hourly}:${(e as dynamic).id}',
        for (final e in r[3]) 'avans:${(e as dynamic).id}',
      };
      await BackgroundService.markPendingSeen(seen);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        // Toolbar
        Container(
          color: AppColors.primary,
          child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: AppDimens.toolbarHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.spacingMd),
                  child: Row(children: [
                    Expanded(
                        child: Text(AppStrings.patronPanel,
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.white))),
                    _puantajLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.white))
                        : GestureDetector(
                            onTap: _calculatePuantaj,
                            child: Tooltip(
                                message: AppStrings.puantajTitle,
                                child: Icon(Icons.refresh,
                                    color: AppColors.white)),
                          ),
                    const NotificationBell(),
                    IconButton(
                        tooltip: AppStrings.titleSettings,
                        icon: const Icon(Icons.settings_outlined,
                            color: AppColors.white),
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen()))),
                    GestureDetector(
                        onTap: _confirmLogout,
                        child: const Icon(Icons.close, color: AppColors.white)),
                  ]),
                ),
              )),
        ),

        // Hoşgeldin
        Padding(
          padding: const EdgeInsets.all(AppDimens.spacingMd),
          child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                AppStrings.welcome(sessionManager.personnelName),
                style: TextStyle(
                    fontSize: AppDimens.textSubtitle,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
              )),
        ),

        // İçerik — pull to refresh
        Expanded(
            child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadAll,
          child: ListView(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppDimens.spacingMd),
              children: [
                const UpdateBanner(),
                const BackgroundHealthCard(),
                if (_error != null)
                  InlineError(
                      message: _error!,
                      onRetry: () => _loadAll().then((_) {
                            if (mounted) setState(() {});
                          })),
                // ═══ KART 1: Personel Bilgi Kartı ═══
                _buildPersonnelInfoCard(),
                const SizedBox(height: AppDimens.spacingSm),

                // ═══ KART 2: Onay Bekleyenler ═══
                _buildApprovalsCard(),
                const SizedBox(height: AppDimens.spacingSm),

                // ═══ KART 3: Fazla/Eksik Mesai ═══
                _buildOvertimeCard(),
                const SizedBox(height: AppDimens.spacingSm),

                // ═══ İzin takvimi ═══
                MenuCard(
                  accentColor: AppColors.statusInfo,
                  title: AppStrings.titleLeaveCalendar,
                  subtitle: AppStrings.leaveCalendarSubtitle,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const LeaveCalendarScreen())),
                ),
                // ═══ Personele mesaj (sunucu destekliyorsa) ═══
                ValueListenableBuilder<AppConfig>(
                  valueListenable: appConfig.current,
                  builder: (context, config, _) => config.fromServer
                      ? MenuCard(
                          accentColor: AppColors.statusInfo,
                          title: AppStrings.titleSendMessage,
                          subtitle: AppStrings.sendMessageSubtitle,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SentMessagesScreen())),
                        )
                      : const SizedBox.shrink(),
                ),
                // ═══ Fazla mesai anketleri (sunucu destekliyorsa) ═══
                ValueListenableBuilder<AppConfig>(
                  valueListenable: appConfig.current,
                  builder: (context, config, _) => config.fromServer
                      ? MenuCard(
                          accentColor: AppColors.statusWarning,
                          title: AppStrings.titlePolls,
                          subtitle: AppStrings.pollsSubtitle,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const PollsScreen())),
                        )
                      : const SizedBox.shrink(),
                ),
                // ═══ Personel yetkileri (sunucu destekliyorsa) ═══
                ValueListenableBuilder<AppConfig>(
                  valueListenable: appConfig.current,
                  builder: (context, config, _) => config.fromServer
                      ? MenuCard(
                          accentColor: AppColors.primary,
                          title: AppStrings.titleScreenPolicy,
                          subtitle: AppStrings.screenPolicySubtitle,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ScreenPolicyScreen())),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: AppDimens.spacingLg),
              ]),
        )),
      ]),
    );
  }

  Widget _buildPersonnelInfoCard() {
    return PdksCard(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const PersonnelDetailScreen())),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Başlık satırı
        Row(children: [
          Container(width: 4, height: 24, color: AppColors.primary),
          const SizedBox(width: AppDimens.spacingSm),
          Expanded(
              child: Text(AppStrings.personnelInfoCard,
                  style: TextStyle(
                      fontSize: AppDimens.textSubtitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary))),
          Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
        ]),
        const SizedBox(height: AppDimens.spacingSm),

        // 3x2 Özet grid
        FitGrid(
          columns: 3,
          children: [
            SummaryBox(
                label: AppStrings.sumTotal,
                value: '${_summary.totalCount}',
                valueColor: AppColors.statusInfo),
            SummaryBox(
                label: AppStrings.sumActive,
                value: '${_summary.activeCount}',
                valueColor: AppColors.statusSuccess),
            SummaryBox(
                label: AppStrings.sumOnLeave,
                value: '${_summary.onLeaveCount}',
                valueColor: AppColors.accent),
            SummaryBox(
                label: AppStrings.sumAbsent,
                value: '${_summary.absentCount}',
                valueColor: AppColors.statusDanger),
            SummaryBox(
                label: AppStrings.sumLateArrived,
                value: '${_summary.lateCount}',
                valueColor: AppColors.statusWarning),
            SummaryBox(
                label: AppStrings.sumEarly,
                value: '${_summary.earlyLeaveCount}',
                valueColor: AppColors.statusEarly),
          ],
        ),
        const SizedBox(height: AppDimens.spacingSm),

        // ═══ Şu an içeride olan personel sayısı ═══
        // Dokununca doğrudan içeridekiler filtresi açık olarak listeye gider
        InsideCountBar(
          count: _summary.insideCount,
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      const PersonnelDetailScreen(initialInsideOnly: true))),
        ),
        const SizedBox(height: AppDimens.spacingSm),

        // Departman spinner
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.spacingSm),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
            border: Border.all(color: AppColors.divider),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int?>(
              isExpanded: true,
              value: _selectedDeptId,
              hint: Text(AppStrings.allDepartments,
                  style: TextStyle(fontSize: AppDimens.textBody)),
              items: [
                DropdownMenuItem<int?>(
                    value: null, child: Text(AppStrings.allDepartments)),
                ..._depts.map((d) =>
                    DropdownMenuItem<int?>(value: d.id, child: Text(d.name))),
              ],
              onChanged: (v) {
                _selectedDeptId = v;
                _loadSummary().then((_) => setState(() {}));
              },
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildApprovalsCard() {
    return PdksCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 4, height: 24, color: AppColors.accent),
          const SizedBox(width: AppDimens.spacingSm),
          Expanded(
              child: Text(AppStrings.pendingApprovals,
                  style: TextStyle(
                      fontSize: AppDimens.textSubtitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary))),
          TextButton(
            onPressed: _openAllPending,
            child: Text(AppStrings.seeAllPending(
                _annualC + _dailyC + _hourlyC + _advanceC)),
          ),
        ]),
        const SizedBox(height: AppDimens.spacingSm),
        FitGrid(
          columns: 2,
          children: [
            _ApprovalMiniCard(
                label: AppStrings.leaveAnnual,
                count: _annualC,
                onTap: () => _openApproval(LeaveType.annual)),
            _ApprovalMiniCard(
                label: AppStrings.leaveDaily,
                count: _dailyC,
                onTap: () => _openApproval(LeaveType.daily)),
            _ApprovalMiniCard(
                label: AppStrings.leaveHourly,
                count: _hourlyC,
                onTap: () => _openApproval(LeaveType.hourly)),
            _ApprovalMiniCard(
                label: AppStrings.kindAdvance,
                count: _advanceC,
                onTap: () => _openApproval(LeaveType.advance)),
          ],
        ),
      ]),
    );
  }

  Widget _buildOvertimeCard() {
    return PdksCard(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const LateEarlyListScreen())),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 4, height: 24, color: AppColors.statusWarning),
          const SizedBox(width: AppDimens.spacingSm),
          Expanded(
              child: Text(AppStrings.yesterdayOvertime,
                  style: TextStyle(
                      fontSize: AppDimens.textSubtitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary))),
        ]),
        const SizedBox(height: AppDimens.spacingSm),
        Row(children: [
          Expanded(
              child: Container(
            padding: const EdgeInsets.all(AppDimens.spacingSm),
            decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
            child: Column(children: [
              Text('$_overtimeC',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.statusSuccess)),
              Text(AppStrings.typeOvertime,
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      color: AppColors.textSecondary)),
            ]),
          )),
          const SizedBox(width: AppDimens.spacingXs),
          Expanded(
              child: Container(
            padding: const EdgeInsets.all(AppDimens.spacingSm),
            decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
            child: Column(children: [
              Text('$_undertimeC',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.statusEarly)),
              Text(AppStrings.typeUndertime,
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      color: AppColors.textSecondary)),
            ]),
          )),
        ]),
        const SizedBox(height: AppDimens.spacingSm),
        Text(AppStrings.tapForDetails,
            style: TextStyle(
                fontSize: AppDimens.textCaption, color: AppColors.primary)),
      ]),
    );
  }

  Future<void> _openApproval(String type) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ApprovalListScreen(type: type)));
    await _loadApprovals();
    if (mounted) setState(() {});
  }

  Future<void> _openAllPending() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => const PendingRequestsScreen()));
    await _loadApprovals();
    if (mounted) setState(() {});
  }

  void _confirmLogout() {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              title: Text(AppStrings.logoutTitle),
              content: Text(AppStrings.logoutMessage),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(AppStrings.btnCancel)),
                TextButton(
                    onPressed: () async {
                      // Oturum kapanmadan önce cihaz kaydı silinir
                      await DeviceRegistration.remove(
                          appSettings.prefs, sessionManager, apiService);
                      await sessionManager.logoutPatron();
                      await onSessionEnded();
                      if (mounted) {
                        Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ModuleSelectionScreen()),
                            (_) => false);
                      }
                    },
                    child: Text(AppStrings.btnYes)),
              ],
            ));
  }
}

class _ApprovalMiniCard extends StatelessWidget {
  final String label;
  final int count;
  final VoidCallback onTap;
  const _ApprovalMiniCard(
      {required this.label, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryVeryLight,
      borderRadius: BorderRadius.circular(12),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        splashColor: const Color(0x22FF6D00),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.spacingSm, vertical: 12),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$count',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary)),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ),
      ),
    );
  }
}
