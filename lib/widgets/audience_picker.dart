import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../models/department.dart';
import '../models/mobile_message.dart';
import '../models/personnel_info.dart';
import '../utils/tr_text.dart';
import 'common_widgets.dart';

/// Departman ve kişileri çoklu seçen tam ekran seçici. Onaylanınca seçimi
/// [Audience] olarak döndürür; vazgeçilirse null.
class AudiencePickerScreen extends StatefulWidget {
  final List<Department> departments;
  final List<PersonnelInfo> people;
  final Audience initial;
  const AudiencePickerScreen(
      {super.key,
      required this.departments,
      required this.people,
      this.initial = const Audience()});

  @override
  State<AudiencePickerScreen> createState() => _AudiencePickerScreenState();
}

class _AudiencePickerScreenState extends State<AudiencePickerScreen> {
  late final Set<int> _depts = {...widget.initial.departmentIds};
  late final Set<int> _people = {...widget.initial.personnelIds};
  late final List<PersonnelInfo> _sorted = [
    ...widget.people.where((p) => !p.isPatron)
  ]..sort((a, b) => TrText.compare(a.name, b.name));
  late final List<Department> _deptList = [
    ...widget.departments.where((d) => d.id > 0)
  ]..sort((a, b) => TrText.compare(a.name, b.name));
  String _query = '';

  int get _count => _depts.length + _people.length;

  void _done() => Navigator.pop(context,
      Audience(departmentIds: {..._depts}, personnelIds: {..._people}));

  @override
  Widget build(BuildContext context) {
    final list = _sorted.where((p) => TrText.contains(p.name, _query)).toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titlePickRecipients),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: CustomScrollView(slivers: [
              if (_deptList.isNotEmpty) ...[
                SliverToBoxAdapter(child: _header(AppStrings.pickDepartments)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.spacingMd),
                    child: Wrap(spacing: 8, runSpacing: 4, children: [
                      for (final d in _deptList)
                        FilterChip(
                          label: Text(d.name),
                          selected: _depts.contains(d.id),
                          selectedColor: AppColors.primaryVeryLight,
                          checkmarkColor: AppColors.primary,
                          onSelected: (v) => setState(
                              () => v ? _depts.add(d.id) : _depts.remove(d.id)),
                        ),
                    ]),
                  ),
                ),
              ],
              SliverToBoxAdapter(child: _header(AppStrings.pickPeople)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.spacingMd),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                        hintText: AppStrings.searchPersonnelHint,
                        prefixIcon: const Icon(Icons.search),
                        isDense: true),
                  ),
                ),
              ),
              if (list.isEmpty)
                SliverToBoxAdapter(
                    child: Padding(
                  padding: const EdgeInsets.all(AppDimens.spacingLg),
                  child: EmptyState(message: AppStrings.noRecords),
                ))
              else
                SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final p = list[i];
                    return CheckboxListTile(
                      value: _people.contains(p.id),
                      activeColor: AppColors.primary,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      title: Text(p.name,
                          style: TextStyle(
                              fontSize: AppDimens.textBody,
                              color: AppColors.textPrimary)),
                      subtitle: (p.department ?? '').isEmpty
                          ? null
                          : Text(p.department!,
                              style: TextStyle(
                                  fontSize: AppDimens.textCaption,
                                  color: AppColors.textSecondary)),
                      onChanged: (v) => setState(() =>
                          v == true ? _people.add(p.id) : _people.remove(p.id)),
                    );
                  },
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _count == 0 ? null : _done,
                child: Text(AppStrings.pickDone(_count)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd,
            AppDimens.spacingMd, AppDimens.spacingMd, AppDimens.spacingSm),
        child: Text(text,
            style: TextStyle(
                fontSize: AppDimens.textCaption,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary)),
      );
}
