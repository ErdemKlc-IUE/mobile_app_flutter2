import 'package:flutter/material.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/app_config.dart';
import '../../models/department.dart';
import '../../models/personnel_info.dart';
import '../../models/screen_policy.dart';
import '../../services/api_errors.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/personnel_picker.dart';

/// Yetki ekranında gösterilen anahtarlar.
class PolicyKeyInfo {
  final String key;
  final IconData icon;
  final String Function() label;
  const PolicyKeyInfo(this.key, this.icon, this.label);

  static final screens = <PolicyKeyInfo>[
    PolicyKeyInfo(ScreenKey.qrCheckin.apiKey, Icons.qr_code_scanner,
        () => AppStrings.policyKeyQr),
    PolicyKeyInfo(ScreenKey.locationCheckin.apiKey, Icons.my_location,
        () => AppStrings.policyKeyLocation),
    PolicyKeyInfo(ScreenKey.attendanceReport.apiKey, Icons.fact_check_outlined,
        () => AppStrings.titleAttendanceReport),
    PolicyKeyInfo(ScreenKey.leaveRequest.apiKey, Icons.event_available,
        () => AppStrings.titleLeaveRequest),
    PolicyKeyInfo(ScreenKey.advanceRequest.apiKey, Icons.payments_outlined,
        () => AppStrings.titleAdvanceRequest),
    PolicyKeyInfo(ScreenKey.monthlyOvertime.apiKey, Icons.more_time,
        () => AppStrings.titleMonthlyOvertime),
    PolicyKeyInfo(ScreenKey.messages.apiKey, Icons.mail_outline,
        () => AppStrings.policyKeyMessages),
    PolicyKeyInfo(ScreenKey.overtimePolls.apiKey, Icons.how_to_vote_outlined,
        () => AppStrings.policyKeyPolls),
  ];

  static final exports = <PolicyKeyInfo>[
    PolicyKeyInfo(PolicyKeys.exportPdf, Icons.picture_as_pdf_outlined,
        () => AppStrings.policyKeyExportPdf),
    PolicyKeyInfo(PolicyKeys.exportExcel, Icons.grid_on,
        () => AppStrings.policyKeyExportExcel),
  ];

  static List<PolicyKeyInfo> get all => [...screens, ...exports];
}

String policySourceLabel(String source) {
  switch (source) {
    case 'company':
      return AppStrings.sourceCompany;
    case 'department':
      return AppStrings.sourceDepartment;
    case 'personnel':
      return AppStrings.sourceOwnPersonnel;
    default:
      return AppStrings.sourceDefault;
  }
}

/// Patron: personelin göreceği ekranları ve rapor dışa aktarma iznini
/// şirket, departman ya da kişi bazında ayarlar.
class ScreenPolicyScreen extends StatefulWidget {
  /// Doluysa ekran bu kişi seçili açılır (Personel Profili'nden).
  final PersonnelInfo? initialPerson;
  const ScreenPolicyScreen({super.key, this.initialPerson});

  @override
  State<ScreenPolicyScreen> createState() => _ScreenPolicyScreenState();
}

class _ScreenPolicyScreenState extends State<ScreenPolicyScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  bool _unsupported = false;

  ScreenPolicy _policy = const ScreenPolicy();
  List<Department> _departments = [];
  List<PersonnelInfo> _people = [];

  PolicyScope _scope = PolicyScope.company;
  Department? _dept;
  PersonnelInfo? _person;

  /// Bu kapsamda açıkça ayarlanacak değerler
  final Map<String, bool> _edits = {};

  /// Bu kapsamdaki kaydı silinip üst kapsama bırakılacak anahtarlar
  final Set<String> _resets = {};

  bool get _dirty => _edits.isNotEmpty || _resets.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (widget.initialPerson != null) {
      _scope = PolicyScope.personnel;
      _person = widget.initialPerson;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        apiService.getScreenPolicy(),
        apiService.getDepartments(),
        apiService.getPersonnelList(),
      ]);
      _policy = results[0] as ScreenPolicy;
      _departments = results[1] as List<Department>;
      _people = results[2] as List<PersonnelInfo>;
      _unsupported = false;
    } catch (e) {
      if (isFeatureMissing(e)) {
        _unsupported = true;
      } else {
        _error = apiErrorMessage(e);
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  // ── Kapsam ──

  bool get _scopeReady =>
      _scope == PolicyScope.company ||
      (_scope == PolicyScope.department && _dept != null) ||
      (_scope == PolicyScope.personnel && _person != null);

  int get _scopeId => switch (_scope) {
        PolicyScope.company => 0,
        PolicyScope.department => _dept?.id ?? 0,
        PolicyScope.personnel => _person?.id ?? 0,
      };

  /// Personel listesinde yalnız departman adı var; kimlik addan bulunur.
  int? get _personDeptId {
    final name = _person?.department;
    if (name == null) return null;
    for (final d in _departments) {
      if (d.name == name) return d.id;
    }
    return null;
  }

  PolicyValue _inherited(String key) => _policy.inherited(key, _scope,
      departmentId: _scope == PolicyScope.personnel ? _personDeptId : null);

  bool? _own(String key) => _policy.overrides(_scope, _scopeId)[key];

  /// Bekleyen düzenlemeler uygulandıktan sonra bu kapsamda kayıt var mı?
  bool _hasOwn(String key) =>
      _edits.containsKey(key) || (_own(key) != null && !_resets.contains(key));

  bool _value(String key) {
    final e = _edits[key];
    if (e != null) return e;
    if (_resets.contains(key)) return _inherited(key).allowed;
    return _own(key) ?? _inherited(key).allowed;
  }

  void _toggle(String key, bool v) {
    setState(() {
      _edits.remove(key);
      _resets.remove(key);
      final own = _own(key);
      final inherited = _inherited(key).allowed;
      if (_scope == PolicyScope.company) {
        // Şirkette varsayılan "açık": açık için kayıt tutmaya gerek yok
        if (v) {
          if (own != null) _resets.add(key);
        } else if (own != false) {
          _edits[key] = false;
        }
        return;
      }
      if (own == null) {
        if (v != inherited) _edits[key] = v;
      } else if (v != own) {
        _edits[key] = v;
      }
    });
  }

  void _reset(String key) {
    setState(() {
      _edits.remove(key);
      if (_own(key) != null) _resets.add(key);
    });
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.policyDiscardTitle),
        content: Text(AppStrings.policyDiscardMessage),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppStrings.btnCancel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppStrings.btnDiscard)),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        _edits.clear();
        _resets.clear();
      });
    }
    return ok == true;
  }

  Future<void> _setScope(PolicyScope s) async {
    if (s == _scope || !await _confirmDiscard()) return;
    setState(() => _scope = s);
  }

  Future<void> _pickPerson() async {
    if (!await _confirmDiscard() || !mounted) return;
    final p =
        await showPersonnelPicker(context, _people, selectedId: _person?.id);
    if (p != null && mounted) setState(() => _person = p);
  }

  Future<void> _pickDepartment(Department? d) async {
    if (d == null || d.id == _dept?.id || !await _confirmDiscard()) return;
    setState(() => _dept = d);
  }

  String get _scopeName => switch (_scope) {
        PolicyScope.company => AppStrings.scopeCompany,
        PolicyScope.department =>
          AppStrings.policyScopeLabel(AppStrings.scopeDepartment, _dept?.name),
        PolicyScope.personnel =>
          AppStrings.policyScopeLabel(AppStrings.scopePersonnel, _person?.name),
      };

  String _onOff(bool v) => v ? AppStrings.policyOn : AppStrings.policyOff;

  // ── Kaydet ──

  Future<void> _save() async {
    final lines = <String>[
      for (final k in PolicyKeyInfo.all)
        if (_edits.containsKey(k.key))
          AppStrings.policyChangeLine(k.label(), _onOff(_edits[k.key]!))
        else if (_resets.contains(k.key))
          AppStrings.policyResetLine(
              k.label(), _onOff(_inherited(k.key).allowed)),
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.policySaveTitle),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_scopeName,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppDimens.spacingSm),
                for (final l in lines)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $l')),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppStrings.btnCancel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppStrings.btnSave)),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final affected = await apiService.updateScreenPolicy(
          scope: _scope,
          scopeId: _scopeId,
          values: Map.of(_edits),
          resetKeys: _resets.toList());
      _policy = await apiService.getScreenPolicy();
      if (!mounted) return;
      setState(() {
        _edits.clear();
        _resets.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.policySaved(affected))));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(apiErrorMessage(e)),
            backgroundColor: AppColors.statusDanger));
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  // ── Arayüz ──

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmDiscard()) nav.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PdksToolbar(title: AppStrings.titleScreenPolicy),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : _unsupported
                ? EmptyState(message: AppStrings.policyNotSupported)
                : _error != null
                    ? ErrorState(message: _error!, onRetry: _load)
                    : _body(),
      ),
    );
  }

  Widget _body() {
    return Column(children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(AppDimens.spacingMd),
          children: [
            _scopeSelector(),
            const SizedBox(height: AppDimens.spacingSm),
            if (_scopeReady) ...[
              _section(AppStrings.policySectionScreens, PolicyKeyInfo.screens),
              const SizedBox(height: AppDimens.spacingSm),
              _section(AppStrings.policySectionExport, PolicyKeyInfo.exports),
              Padding(
                padding: const EdgeInsets.all(AppDimens.spacingSm),
                child: Text(AppStrings.policyNote,
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        color: AppColors.textHint)),
              ),
            ],
          ],
        ),
      ),
      // Altta sabit kaydet düğmesi
      Container(
        width: double.infinity,
        color: AppColors.cardBackground,
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        child: ElevatedButton(
          onPressed: _dirty && !_saving ? _save : null,
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.white))
              : Text(AppStrings.btnSave),
        ),
      ),
    ]);
  }

  Widget _scopeSelector() {
    return PdksCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: AppDimens.spacingXs, runSpacing: 4, children: [
          for (final s in PolicyScope.values)
            ChoiceChip(
              label: Text(switch (s) {
                PolicyScope.company => AppStrings.scopeCompany,
                PolicyScope.department => AppStrings.scopeDepartment,
                PolicyScope.personnel => AppStrings.scopePersonnel,
              }),
              selected: _scope == s,
              onSelected: (_) => _setScope(s),
            ),
        ]),
        if (_scope == PolicyScope.department) ...[
          const SizedBox(height: AppDimens.spacingSm),
          DropdownButtonFormField<int>(
            initialValue: _dept?.id,
            isExpanded: true,
            dropdownColor: AppColors.cardBackground,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppColors.inputFill,
              hintText: AppStrings.selectDepartment,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
            ),
            items: [
              for (final d in _departments)
                DropdownMenuItem(
                    value: d.id,
                    child: Text(d.name, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (id) => _pickDepartment(
                _departments.where((d) => d.id == id).firstOrNull),
          ),
        ],
        if (_scope == PolicyScope.personnel) ...[
          const SizedBox(height: AppDimens.spacingSm),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _pickPerson,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.spacingSm, vertical: 12),
              decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(Icons.person_search, color: AppColors.textSecondary),
                const SizedBox(width: AppDimens.spacingSm),
                Expanded(
                  child: Text(
                    _person == null
                        ? AppStrings.selectPersonnel
                        : (_person!.department ?? '').isEmpty
                            ? _person!.name
                            : '${_person!.name} · ${_person!.department}',
                    style: TextStyle(
                        color: _person == null
                            ? AppColors.textHint
                            : AppColors.textPrimary),
                  ),
                ),
                Icon(Icons.expand_more, color: AppColors.textSecondary),
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _section(String title, List<PolicyKeyInfo> keys) {
    return PdksCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: TextStyle(
                fontSize: AppDimens.textSubtitle,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary)),
        const SizedBox(height: AppDimens.spacingXs),
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) Divider(height: 1, color: AppColors.divider),
          _row(keys[i]),
        ],
      ]),
    );
  }

  Widget _row(PolicyKeyInfo k) {
    final value = _value(k.key);
    final hasOwn = _hasOwn(k.key);
    final String source;
    if (hasOwn) {
      source = switch (_scope) {
        PolicyScope.company => AppStrings.sourceCompany,
        PolicyScope.department => AppStrings.sourceOwnDepartment,
        PolicyScope.personnel => AppStrings.sourceOwnPersonnel,
      };
    } else {
      source = policySourceLabel(_inherited(k.key).source);
    }
    final canReset = hasOwn && _scope != PolicyScope.company;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(k.icon,
            size: 22, color: value ? AppColors.primary : AppColors.textHint),
        const SizedBox(width: AppDimens.spacingSm),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k.label(),
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    color: AppColors.textPrimary)),
            Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(source,
                      style: TextStyle(
                          fontSize: AppDimens.textCaption,
                          fontWeight:
                              hasOwn ? FontWeight.w600 : FontWeight.normal,
                          color: hasOwn
                              ? AppColors.primary
                              : AppColors.textSecondary)),
                  if (canReset)
                    InkWell(
                      onTap: () => _reset(k.key),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(AppStrings.policyResetKey,
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                decoration: TextDecoration.underline,
                                color: AppColors.textSecondary)),
                      ),
                    ),
                ]),
          ]),
        ),
        Switch(
          value: value,
          activeThumbColor: AppColors.primary,
          onChanged: _saving ? null : (v) => _toggle(k.key, v),
        ),
      ]),
    );
  }
}
