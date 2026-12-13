import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/department.dart';
import '../models/mobile_message.dart';
import '../models/personnel_info.dart';
import 'audience_picker.dart';

/// Alıcı seçimi: "Tüm personel / Seçerek" ve sunucu önizlemesinden alıcı
/// sayısı. Departman ve personel listelerini kendisi yükler.
class AudienceField extends StatefulWidget {
  final Audience value;
  final ValueChanged<Audience> onChanged;

  /// Seçime uyan alıcı sayısını sunucudan soran çağrı
  final Future<AudienceCount> Function(Audience) preview;

  /// Önizleme sonucu (alıcı sayısı; bilinmiyorsa null)
  final ValueChanged<int?>? onCount;
  const AudienceField(
      {super.key,
      required this.value,
      required this.onChanged,
      required this.preview,
      this.onCount});

  @override
  State<AudienceField> createState() => _AudienceFieldState();
}

class _AudienceFieldState extends State<AudienceField> {
  List<Department> _departments = [];
  List<PersonnelInfo> _people = [];
  int? _count;
  bool _loading = false;
  String? _error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _loadLists();
    _refresh(widget.value);
  }

  Future<void> _loadLists() async {
    try {
      final r = await Future.wait(
          [apiService.getDepartments(), apiService.getPersonnelList()]);
      if (!mounted) return;
      setState(() {
        _departments = r[0] as List<Department>;
        _people = r[1] as List<PersonnelInfo>;
      });
    } catch (_) {}
  }

  Future<void> _refresh(Audience a) async {
    final seq = ++_seq;
    if (a.isEmpty) {
      setState(() {
        _count = null;
        _error = null;
        _loading = false;
      });
      widget.onCount?.call(null);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final c = await widget.preview(a);
      if (!mounted || seq != _seq) return;
      setState(() => _count = c.recipientCount);
      widget.onCount?.call(c.recipientCount);
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _count = null;
        _error = apiErrorMessage(e);
      });
      widget.onCount?.call(null);
    } finally {
      if (mounted && seq == _seq) setState(() => _loading = false);
    }
  }

  void _set(Audience a) {
    widget.onChanged(a);
    _refresh(a);
  }

  Future<void> _pick() async {
    final picked = await Navigator.push<Audience>(
        context,
        MaterialPageRoute(
            builder: (_) => AudiencePickerScreen(
                departments: _departments,
                people: _people,
                initial: widget.value.all ? const Audience() : widget.value)));
    if (picked != null) _set(picked);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.spacingXs),
        child: Text(AppStrings.msgRecipients,
            style: TextStyle(
                fontSize: AppDimens.textCaption,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary)),
      ),
      Wrap(spacing: 8, runSpacing: 4, children: [
        ChoiceChip(
          label: Text(AppStrings.msgRecipientsAll),
          selected: a.all,
          selectedColor: AppColors.primaryVeryLight,
          onSelected: (_) => _set(Audience.everyone),
        ),
        ChoiceChip(
          label: Text(AppStrings.msgRecipientsPick),
          selected: !a.all,
          selectedColor: AppColors.primaryVeryLight,
          onSelected: (_) {
            if (a.all) _set(const Audience());
            _pick();
          },
        ),
      ]),
      if (!a.all)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.group_outlined),
          title: Text(
              a.isEmpty
                  ? AppStrings.msgPickRecipients
                  : AppStrings.msgPicked(
                      a.departmentIds.length, a.personnelIds.length),
              style: TextStyle(
                  fontSize: AppDimens.textBody, color: AppColors.textPrimary)),
          trailing: const Icon(Icons.chevron_right),
          onTap: _pick,
        ),
      if (!a.isEmpty && (_loading || _error != null || _count != null))
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
              _loading
                  ? '…'
                  : _error ??
                      (_count == 0
                          ? AppStrings.msgPreviewNone
                          : AppStrings.msgPreviewCount(_count!)),
              style: TextStyle(
                  fontSize: AppDimens.textCaption,
                  fontWeight: FontWeight.w600,
                  color: !_loading && (_error != null || _count == 0)
                      ? AppColors.statusDanger
                      : AppColors.textSecondary)),
        ),
    ]);
  }
}
