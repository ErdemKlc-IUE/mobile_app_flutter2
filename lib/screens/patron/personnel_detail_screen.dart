import 'package:flutter/material.dart';
import '../../main.dart';
import '../../constants/app_theme.dart';
import '../../constants/app_strings.dart';
import '../../constants/app_constants.dart';
import '../../models/personnel_info.dart';
import '../../models/dashboard_summary.dart';
import '../../models/department.dart';
import '../../services/pdf_export.dart';
import '../../utils/date_utils.dart';
import '../../widgets/device_reset.dart';
import 'personnel_profile_screen.dart';
import '../../widgets/common_widgets.dart';

/// activity_personnel_detail.xml + item_personnel.xml
class PersonnelDetailScreen extends StatefulWidget {
  /// Ekran açılırken "sadece içeridekiler" filtresi açık gelsin mi?
  /// (Patron Dashboard'daki "Şu an içeride" çubuğundan gelindiğinde true)
  final bool initialInsideOnly;
  const PersonnelDetailScreen({super.key, this.initialInsideOnly = false});
  @override
  State<PersonnelDetailScreen> createState() => _PersonnelDetailScreenState();
}

class _PersonnelDetailScreenState extends State<PersonnelDetailScreen> {
  List<PersonnelInfo> _all = [], _filtered = [];
  List<Department> _depts = [];
  DashboardSummary _sum = DashboardSummary();
  int? _deptId;
  String? _statusF;
  bool _insideOnly = false;
  bool _loading = false;
  final _searchCtrl = TextEditingController();
  String _query = '';
  _PersonnelSort _sort = _PersonnelSort.name;
  String? _error;

  @override
  void initState() {
    super.initState();
    _insideOnly = widget.initialInsideOnly;
    _loadAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await Future.wait([_loadDepts(), _loadList(), _loadSum()]);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadDepts() async {
    try {
      _depts = await apiService.getDepartments();
    } catch (_) {}
  }

  Future<void> _loadList() async {
    try {
      _all = await apiService.getPersonnelList();
      _filter();
    } catch (e) {
      _error = apiErrorMessage(e);
    }
  }

  Future<void> _loadSum() async {
    try {
      _sum = await apiService.getDashboardSummary(departmentId: _deptId);
    } catch (_) {}
  }

  void _filter() {
    _filtered = _all.where((p) {
      if (_deptId != null) {
        final d = _depts.where((d) => d.id == _deptId).firstOrNull;
        if (d != null && p.department != d.name) return false;
      }
      if (_statusF != null && p.status != _statusF) return false;
      // "Sadece içeridekiler" kutusu — durum filtresiyle birlikte de çalışır
      if (_insideOnly && !p.isInside) return false;
      if (_query.trim().isNotEmpty &&
          !_norm(p.name).contains(_norm(_query.trim()))) {
        return false;
      }
      return true;
    }).toList();
    _sortList();
  }

  /// Türkçe karakter ve büyük/küçük harf duyarsız arama
  static String _norm(String s) => s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c');

  static const _statusOrder = [
    PersonnelStatus.active,
    PersonnelStatus.late,
    PersonnelStatus.early,
    PersonnelStatus.onLeave,
    PersonnelStatus.absent,
  ];

  void _sortList() {
    int byName(PersonnelInfo a, PersonnelInfo b) =>
        _norm(a.name).compareTo(_norm(b.name));
    switch (_sort) {
      case _PersonnelSort.name:
        _filtered.sort(byName);
      case _PersonnelSort.checkIn:
        // Giriş yapanlar saat sırasıyla önde, yapmayanlar sonda
        _filtered.sort((a, b) {
          final ma = PdksDate.parseMinutes(a.checkIn);
          final mb = PdksDate.parseMinutes(b.checkIn);
          if (ma == null && mb == null) return byName(a, b);
          if (ma == null) return 1;
          if (mb == null) return -1;
          return ma != mb ? ma.compareTo(mb) : byName(a, b);
        });
      case _PersonnelSort.status:
        _filtered.sort((a, b) {
          int ia = _statusOrder.indexOf(a.status);
          int ib = _statusOrder.indexOf(b.status);
          if (ia < 0) ia = _statusOrder.length;
          if (ib < 0) ib = _statusOrder.length;
          return ia != ib ? ia.compareTo(ib) : byName(a, b);
        });
    }
  }

  void _onStatusTap(String s) {
    setState(() {
      _statusF = _statusF == s ? null : s;
      _filter();
    });
  }

  void _toggleInsideOnly() {
    setState(() {
      _insideOnly = !_insideOnly;
      _filter();
    });
  }

  void _clearFilters() {
    setState(() {
      _statusF = null;
      _insideOnly = false;
      _filter();
    });
  }

  /// Aktif filtrelerin okunabilir açıklaması
  String get _filterLabel {
    final parts = <String>[];
    if (_statusF != null) parts.add(PersonnelStatus.display(_statusF!));
    if (_insideOnly) parts.add(AppStrings.insideBadge);
    return parts.join(' + ');
  }

  void _showOpts(PersonnelInfo p) {
    showModalBottomSheet(
        context: context,
        builder: (_) => SafeArea(
                child: ListTile(
              leading: const Icon(Icons.phonelink_erase,
                  color: AppColors.statusDanger),
              title: Text(AppStrings.deviceResetOption),
              onTap: () {
                Navigator.pop(context);
                _confirmReset(p);
              },
            )));
  }

  void _confirmReset(PersonnelInfo p) => confirmDeviceReset(context, p);

  void _openProfile(PersonnelInfo p) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => PersonnelProfileScreen(person: p)));

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppDimens.spacingMd, AppDimens.spacingSm, AppDimens.spacingMd, 0),
      child: TextField(
        controller: _searchCtrl,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: AppStrings.searchPersonnelHint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {
                      _query = '';
                      _filter();
                    });
                  }),
        ),
        onChanged: (v) => setState(() {
          _query = v;
          _filter();
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titlePersonnelDetail, actions: [
        IconButton(
          icon: const Icon(Icons.picture_as_pdf_outlined),
          tooltip: AppStrings.exportPdf,
          onPressed: _filtered.isEmpty
              ? null
              : () async {
                  try {
                    await PdfExport.personnelList(
                        people: _filtered, filterLabel: _filterLabel);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(AppStrings.pdfFailed)));
                    }
                  }
                },
        ),
        PopupMenuButton<_PersonnelSort>(
          icon: const Icon(Icons.sort),
          tooltip: AppStrings.sortTitle,
          initialValue: _sort,
          onSelected: (v) => setState(() {
            _sort = v;
            _filter();
          }),
          itemBuilder: (_) => [
            PopupMenuItem(
                value: _PersonnelSort.name, child: Text(AppStrings.sortByName)),
            PopupMenuItem(
                value: _PersonnelSort.checkIn,
                child: Text(AppStrings.sortByCheckIn)),
            PopupMenuItem(
                value: _PersonnelSort.status,
                child: Text(AppStrings.sortByStatus)),
          ],
        ),
      ]),
      body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadAll,
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary))
              : _error != null && _all.isEmpty
                  ? ErrorState(message: _error!, onRetry: _loadAll)
                  : ListView(children: [
                      // Departman filtre
                      Container(
                          color: AppColors.white,
                          padding: const EdgeInsets.all(AppDimens.spacingMd),
                          child: Row(children: [
                            Text(AppStrings.departmentLabel,
                                style: TextStyle(
                                    fontSize: AppDimens.textBody,
                                    color: AppColors.textSecondary)),
                            Expanded(
                                child: Container(
                                    height: 40,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: AppDimens.spacingSm),
                                    decoration: BoxDecoration(
                                        color: AppColors.inputFill,
                                        borderRadius: BorderRadius.circular(
                                            AppDimens.buttonRadius),
                                        border: Border.all(
                                            color: AppColors.divider)),
                                    child: DropdownButtonHideUnderline(
                                        child: DropdownButton<int?>(
                                      isExpanded: true,
                                      value: _deptId,
                                      hint: Text(AppStrings.allDepartments),
                                      items: [
                                        DropdownMenuItem<int?>(
                                            value: null,
                                            child: Text(
                                                AppStrings.allDepartments)),
                                        ..._depts.map((d) =>
                                            DropdownMenuItem<int?>(
                                                value: d.id,
                                                child: Text(d.name)))
                                      ],
                                      onChanged: (v) {
                                        _deptId = v;
                                        _statusF = null;
                                        _filter();
                                        _loadSum().then((_) => setState(() {}));
                                      },
                                    )))),
                          ])),

                      // Özet grid — tıklanabilir
                      Padding(
                          padding: const EdgeInsets.all(AppDimens.spacingMd),
                          child: PdksCard(
                            padding: const EdgeInsets.all(AppDimens.spacingSm),
                            child: GridView.count(
                                crossAxisCount: 3,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 1.0,
                                children: [
                                  SummaryBox(
                                      label: AppStrings.sumTotal,
                                      value: '${_sum.totalCount}',
                                      valueColor: AppColors.statusInfo,
                                      onTap: _clearFilters),
                                  SummaryBox(
                                      label: AppStrings.sumActiveWorker,
                                      value: '${_sum.activeCount}',
                                      valueColor: AppColors.statusSuccess,
                                      onTap: () =>
                                          _onStatusTap(PersonnelStatus.active)),
                                  SummaryBox(
                                      label: AppStrings.sumOnLeave,
                                      value: '${_sum.onLeaveCount}',
                                      valueColor: AppColors.accent,
                                      onTap: () => _onStatusTap(
                                          PersonnelStatus.onLeave)),
                                  SummaryBox(
                                      label: AppStrings.sumAbsent,
                                      value: '${_sum.absentCount}',
                                      valueColor: AppColors.statusDanger,
                                      onTap: () =>
                                          _onStatusTap(PersonnelStatus.absent)),
                                  SummaryBox(
                                      label: AppStrings.sumLate,
                                      value: '${_sum.lateCount}',
                                      valueColor: AppColors.statusWarning,
                                      onTap: () =>
                                          _onStatusTap(PersonnelStatus.late)),
                                  SummaryBox(
                                      label: AppStrings.sumEarly,
                                      value: '${_sum.earlyLeaveCount}',
                                      valueColor: AppColors.statusEarly,
                                      onTap: () =>
                                          _onStatusTap(PersonnelStatus.early)),
                                ]),
                          )),

                      // ═══ Şu an içeride — seçilebilir filtre kutusu ═══
                      // Tek başına seçilirse içerideki herkesi gösterir; bir durum filtresi
                      // (ör. Aktif Çalışan) açıkken seçilirse o durumdakilerin içeride olanlarını gösterir.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd,
                            0, AppDimens.spacingMd, AppDimens.spacingSm),
                        child: InsideCountBar(
                            count: _sum.insideCount,
                            selected: _insideOnly,
                            onTap: _toggleInsideOnly),
                      ),

                      // Filtre göstergesi
                      if (_statusF != null || _insideOnly)
                        Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppDimens.spacingMd),
                            child: Row(children: [
                              Expanded(
                                  child: Text(
                                      AppStrings.filterSummary(
                                          _filterLabel, _filtered.length),
                                      style: const TextStyle(
                                          fontSize: AppDimens.textCaption,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary))),
                              GestureDetector(
                                  onTap: _clearFilters,
                                  child: Text(AppStrings.clearFilter,
                                      style: TextStyle(
                                          fontSize: AppDimens.textCaption,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.statusDanger))),
                            ])),

                      _searchBar(),
                      Padding(
                          padding: EdgeInsets.fromLTRB(
                              AppDimens.spacingMd,
                              AppDimens.spacingSm,
                              AppDimens.spacingMd,
                              AppDimens.spacingSm),
                          child: Text(AppStrings.personnelListTitle,
                              style: TextStyle(
                                  fontSize: AppDimens.textSubtitle,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary))),

                      // Liste
                      if (_filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppDimens.spacingLg),
                          child: Center(
                              child: Text(
                                  _insideOnly
                                      ? AppStrings.emptyInsideList
                                      : AppStrings.noRecords,
                                  style: TextStyle(
                                      fontSize: AppDimens.textBody,
                                      color: AppColors.textSecondary))),
                        )
                      else
                        ..._filtered.map((p) => _PersonnelItem(
                            p: p,
                            onTap: () => _openProfile(p),
                            onLong: () => _showOpts(p))),
                      const SizedBox(height: AppDimens.spacingLg),
                    ])),
    );
  }
}

/// item_personnel.xml karşılığı
class _PersonnelItem extends StatelessWidget {
  final PersonnelInfo p;
  final VoidCallback onLong;
  final VoidCallback onTap;
  const _PersonnelItem(
      {required this.p, required this.onLong, required this.onTap});

  Color get _indicatorColor {
    switch (p.status) {
      case PersonnelStatus.active:
        return AppColors.statusSuccess;
      case PersonnelStatus.onLeave:
        return AppColors.accent;
      case PersonnelStatus.absent:
        return AppColors.statusDanger;
      case PersonnelStatus.late:
        return AppColors.statusWarning;
      case PersonnelStatus.early:
        return AppColors.statusEarly;
      default:
        return AppColors.statusNeutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
          horizontal: AppDimens.spacingSm, vertical: AppDimens.spacingXs),
      decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1))
          ]),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onLongPress: onLong,
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: Row(children: [
              // Sol durum çizgisi
              Container(
                  width: 6,
                  height: 40,
                  decoration: BoxDecoration(
                      color: _indicatorColor,
                      borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: AppDimens.spacingSm),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Flexible(
                          child: Text(p.name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppDimens.textBody,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary))),
                      if (p.isInside) ...[
                        const SizedBox(width: 6),
                        const InsideBadge()
                      ],
                    ]),
                    Text(p.department ?? '',
                        style: TextStyle(
                            fontSize: AppDimens.textCaption,
                            color: AppColors.textSecondary)),
                  ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(AppStrings.inShort(p.checkIn ?? '--:--'),
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        color: AppColors.textPrimary)),
                Text(AppStrings.outShort(p.checkOut ?? '--:--'),
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        color: AppColors.textSecondary)),
              ]),
              const SizedBox(width: AppDimens.spacingSm),
              StatusBadge(status: p.status),
            ])),
      ),
    );
  }
}

enum _PersonnelSort { name, checkIn, status }
