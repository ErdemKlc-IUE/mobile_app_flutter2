import 'package:flutter/material.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/personnel_info.dart';
import '../../models/screen_policy.dart';
import '../../services/api_errors.dart';
import '../../utils/tr_text.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/device_reset.dart';
import 'screen_policy_screen.dart';
import 'message_compose_screen.dart';

/// Patron için tek personelin ekranı: bugünkü durum, uygulamadaki ekran
/// yetkileri ve cihaz kaydı sıfırlama.
///
/// Sunucu personelin raporlarını (devam, fazla mesai, izin geçmişi) yalnız
/// kişinin kendi oturumuna verir; bu yüzden burada gösterilmez.
class PersonnelProfileScreen extends StatefulWidget {
  final PersonnelInfo person;
  const PersonnelProfileScreen({super.key, required this.person});

  @override
  State<PersonnelProfileScreen> createState() => _PersonnelProfileScreenState();
}

class _PersonnelProfileScreenState extends State<PersonnelProfileScreen> {
  EffectivePolicy? _policy;
  bool _policyLoading = true;
  bool _policyUnsupported = false;
  String? _policyError;

  @override
  void initState() {
    super.initState();
    _loadPolicy();
  }

  Future<void> _loadPolicy() async {
    setState(() {
      _policyLoading = true;
      _policyError = null;
    });
    try {
      _policy = await apiService.getEffectivePolicy(widget.person.id);
    } catch (e) {
      if (isFeatureMissing(e)) {
        _policyUnsupported = true;
      } else {
        _policyError = apiErrorMessage(e);
      }
    }
    if (mounted) setState(() => _policyLoading = false);
  }

  Future<void> _editPolicy() async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ScreenPolicyScreen(initialPerson: widget.person)));
    if (mounted) _loadPolicy();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: p.name, actions: [
        IconButton(
          icon: const Icon(Icons.phonelink_erase),
          tooltip: AppStrings.deviceResetOption,
          onPressed: () => confirmDeviceReset(context, p),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        children: [
          PdksCard(
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryVeryLight,
                child: Text(_initials(p.name),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
              ),
              const SizedBox(width: AppDimens.spacingMd),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text(p.name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppDimens.textSubtitle,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary)),
                        ),
                        if (p.isInside) ...[
                          const SizedBox(width: 6),
                          const InsideBadge(),
                        ],
                      ]),
                      if ((p.department ?? '').isNotEmpty)
                        Text(p.department!,
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textSecondary)),
                      const SizedBox(height: AppDimens.spacingSm),
                      Row(children: [
                        Text(
                            '${AppStrings.todayCheckIn}: ${p.checkIn ?? '--:--'}',
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textPrimary)),
                        const SizedBox(width: AppDimens.spacingMd),
                        Text(
                            '${AppStrings.todayCheckOut}: ${p.checkOut ?? '--:--'}',
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textPrimary)),
                      ]),
                    ]),
              ),
              StatusBadge(status: p.status),
            ]),
          ),
          if (!_policyUnsupported) ...[
            const SizedBox(height: AppDimens.spacingSm),
            _permissionsCard(),
          ],
          // Mesaj: sunucu yeni uç noktaları destekliyorsa ve kişi patron değilse
          if (appConfig.value.fromServer && !p.isPatron) ...[
            const SizedBox(height: AppDimens.spacingSm),
            OutlinedButton.icon(
              icon: const Icon(Icons.mail_outline),
              label: Text(AppStrings.profileSendMessage),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => MessageComposeScreen(initialPerson: p))),
            ),
          ],
        ],
      ),
    );
  }

  Widget _permissionsCard() {
    return PdksCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppStrings.profilePermissions,
                  style: TextStyle(
                      fontSize: AppDimens.textSubtitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
              Text(AppStrings.profilePermissionsSubtitle,
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      color: AppColors.textSecondary)),
            ]),
          ),
          TextButton.icon(
            onPressed: _policyLoading ? null : _editPolicy,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(AppStrings.btnEdit),
          ),
        ]),
        const SizedBox(height: AppDimens.spacingXs),
        if (_policyLoading)
          const Padding(
            padding: EdgeInsets.all(AppDimens.spacingMd),
            child: Center(
                child: CircularProgressIndicator(color: AppColors.primary)),
          )
        else if (_policyError != null)
          InlineError(message: _policyError!, onRetry: _loadPolicy)
        else
          for (final k in PolicyKeyInfo.all) _permissionRow(k),
      ]),
    );
  }

  Widget _permissionRow(PolicyKeyInfo k) {
    final v = _policy!.of(k.key);
    final color = v.allowed ? AppColors.statusSuccess : AppColors.statusDanger;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Icon(k.icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: AppDimens.spacingSm),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k.label(),
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    color: AppColors.textPrimary)),
            Text(policySourceLabel(v.source),
                style: TextStyle(
                    fontSize: AppDimens.textCaption,
                    color: AppColors.textSecondary)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
              color: AppColors.statusBg(color),
              borderRadius: BorderRadius.circular(12)),
          child: Text(v.allowed ? AppStrings.policyOn : AppStrings.policyOff,
              style: TextStyle(
                  fontSize: AppDimens.textCaption,
                  fontWeight: FontWeight.w600,
                  color: color)),
        ),
      ]),
    );
  }

  static String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return TrText.upper(parts.first[0]);
    return TrText.upper(parts.first[0] + parts.last[0]);
  }
}
