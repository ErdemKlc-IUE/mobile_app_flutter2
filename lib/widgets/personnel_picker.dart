import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../models/personnel_info.dart';
import '../utils/tr_text.dart';

/// Türkçe aramalı tek personel seçici (alt sayfa). Seçilen kişiyi döndürür.
Future<PersonnelInfo?> showPersonnelPicker(
    BuildContext context, List<PersonnelInfo> people,
    {int? selectedId}) {
  return showModalBottomSheet<PersonnelInfo>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (_) => _PersonnelPicker(people: people, selectedId: selectedId),
  );
}

class _PersonnelPicker extends StatefulWidget {
  const _PersonnelPicker({required this.people, this.selectedId});
  final List<PersonnelInfo> people;
  final int? selectedId;

  @override
  State<_PersonnelPicker> createState() => _PersonnelPickerState();
}

class _PersonnelPickerState extends State<_PersonnelPicker> {
  String _query = '';
  late final List<PersonnelInfo> _sorted = [...widget.people]
    ..sort((a, b) => TrText.compare(a.name, b.name));

  @override
  Widget build(BuildContext context) {
    final list = _sorted.where((p) => TrText.contains(p.name, _query)).toList();
    final height = MediaQuery.sizeOf(context).height * 0.75;
    return Padding(
      // Klavye açılınca liste klavyenin üstünde kalsın
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: height,
        child: Column(children: [
          const SizedBox(height: AppDimens.spacingSm),
          Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: TextField(
              autofocus: false,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: AppStrings.searchPersonnelHint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: AppColors.inputFill,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(AppStrings.noRecords,
                        style: TextStyle(color: AppColors.textSecondary)))
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final p = list[i];
                      final selected = p.id == widget.selectedId;
                      return ListTile(
                        title: Text(p.name,
                            style: TextStyle(color: AppColors.textPrimary)),
                        subtitle: (p.department ?? '').isEmpty
                            ? null
                            : Text(p.department!,
                                style:
                                    TextStyle(color: AppColors.textSecondary)),
                        trailing: selected
                            ? const Icon(Icons.check, color: AppColors.primary)
                            : null,
                        onTap: () => Navigator.pop(context, p),
                      );
                    }),
          ),
        ]),
      ),
    );
  }
}
