import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/department.dart';
import '../../models/mobile_message.dart';
import '../../models/personnel_info.dart';
import '../../services/api_errors.dart';
import '../../widgets/audience_picker.dart';
import '../../widgets/common_widgets.dart';

/// Patron: personele mesaj yazma ve gönderme.
/// Gönderim başarılıysa `true` ile kapanır.
class MessageComposeScreen extends StatefulWidget {
  /// Doluysa alıcı olarak bu kişi seçili gelir (Personel Profili kısayolu)
  final PersonnelInfo? initialPerson;
  const MessageComposeScreen({super.key, this.initialPerson});

  static const maxTitle = 120;
  static const maxBody = 4000;

  @override
  State<MessageComposeScreen> createState() => _MessageComposeScreenState();
}

class _MessageComposeScreenState extends State<MessageComposeScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  List<MessageTemplate> _templates = [];
  List<Department> _departments = [];
  List<PersonnelInfo> _people = [];
  late Audience _audience = widget.initialPerson == null
      ? Audience.everyone
      : Audience(personnelIds: {widget.initialPerson!.id});
  bool _important = false;
  bool _sending = false;
  bool _submitted = false;

  // Önizleme: seçime göre sunucunun hesapladığı alıcı sayısı
  AudienceCount? _preview;
  bool _previewLoading = false;
  String? _previewError;
  int _previewSeq = 0;

  @override
  void initState() {
    super.initState();
    _templates = [
      for (final t in AppStrings.msgBuiltinTemplates)
        MessageTemplate(title: t.$1, body: t.$2)
    ];
    _loadLists();
    _refreshPreview();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _loadLists() async {
    // Şablonlar: sunucuda tanımlıysa onlar, yoksa yerleşikler
    apiService.getMessageTemplates().then((t) {
      if (mounted && t.isNotEmpty) setState(() => _templates = t);
    }).catchError((_) {});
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

  Future<void> _refreshPreview() async {
    final seq = ++_previewSeq;
    if (_audience.isEmpty) {
      setState(() {
        _preview = null;
        _previewError = null;
        _previewLoading = false;
      });
      return;
    }
    setState(() {
      _previewLoading = true;
      _previewError = null;
    });
    try {
      final c = await apiService.previewMessage(_audience);
      if (!mounted || seq != _previewSeq) return;
      setState(() => _preview = c);
    } catch (e) {
      if (!mounted || seq != _previewSeq) return;
      setState(() {
        _preview = null;
        _previewError = apiErrorMessage(e);
      });
    } finally {
      if (mounted && seq == _previewSeq) {
        setState(() => _previewLoading = false);
      }
    }
  }

  void _setAudience(Audience a) {
    setState(() => _audience = a);
    _refreshPreview();
  }

  Future<void> _pick() async {
    final picked = await Navigator.push<Audience>(
        context,
        MaterialPageRoute(
            builder: (_) => AudiencePickerScreen(
                departments: _departments,
                people: _people,
                initial: _audience.all ? const Audience() : _audience)));
    if (picked != null) _setAudience(picked);
  }

  void _useTemplate(MessageTemplate t) {
    setState(() {
      _title.text = t.title;
      _body.text = t.body;
    });
  }

  String? get _titleError =>
      _title.text.trim().isEmpty ? AppStrings.msgTitleRequired : null;
  String? get _bodyError =>
      _body.text.trim().isEmpty ? AppStrings.msgBodyRequired : null;

  Future<void> _send() async {
    setState(() => _submitted = true);
    if (_titleError != null || _bodyError != null) return;
    final messenger = ScaffoldMessenger.of(context);
    if (_audience.isEmpty) {
      messenger.showSnackBar(
          SnackBar(content: Text(AppStrings.msgRecipientsRequired)));
      return;
    }
    final count = _preview?.recipientCount;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(AppStrings.msgSendConfirmTitle),
        content: Text(count == null
            ? AppStrings.msgDelayNote
            : '${AppStrings.msgSendConfirm(count)}\n\n${AppStrings.msgDelayNote}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(AppStrings.btnCancel)),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(AppStrings.btnSend)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _sending = true);
    try {
      final r = await apiService.sendMessage(
          title: _title.text.trim(),
          body: _body.text.trim(),
          target: _audience,
          priority: _important ? MessagePriority.high : MessagePriority.normal);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
          content: Text(AppStrings.msgSent(r.recipientCount)),
          backgroundColor: AppColors.statusSuccess));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
          content: Text(apiErrorCode(e) == ApiErrorCode.noRecipients
              ? AppStrings.msgPreviewNone
              : apiErrorMessage(e)),
          backgroundColor: AppColors.statusDanger));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final noRecipients = _preview != null && _preview!.recipientCount == 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleNewMessage),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppDimens.spacingMd),
              children: [
                _label(AppStrings.msgTemplates),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final t in _templates)
                    ActionChip(
                        label: Text(t.title), onPressed: () => _useTemplate(t)),
                ]),
                const SizedBox(height: AppDimens.spacingMd),
                TextField(
                  controller: _title,
                  maxLength: MessageComposeScreen.maxTitle,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                      labelText: AppStrings.msgFieldTitle,
                      errorText: _submitted ? _titleError : null),
                ),
                const SizedBox(height: AppDimens.spacingSm),
                TextField(
                  controller: _body,
                  maxLength: MessageComposeScreen.maxBody,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 4,
                  maxLines: 10,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                      labelText: AppStrings.msgFieldBody,
                      alignLabelWithHint: true,
                      errorText: _submitted ? _bodyError : null),
                ),
                const SizedBox(height: AppDimens.spacingSm),
                _label(AppStrings.msgRecipients),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  ChoiceChip(
                    label: Text(AppStrings.msgRecipientsAll),
                    selected: _audience.all,
                    selectedColor: AppColors.primaryVeryLight,
                    onSelected: (_) => _setAudience(Audience.everyone),
                  ),
                  ChoiceChip(
                    label: Text(AppStrings.msgRecipientsPick),
                    selected: !_audience.all,
                    selectedColor: AppColors.primaryVeryLight,
                    onSelected: (_) {
                      if (_audience.all) _setAudience(const Audience());
                      _pick();
                    },
                  ),
                ]),
                if (!_audience.all)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.group_outlined),
                    title: Text(
                        _audience.isEmpty
                            ? AppStrings.msgPickRecipients
                            : AppStrings.msgPicked(
                                _audience.departmentIds.length,
                                _audience.personnelIds.length),
                        style: TextStyle(
                            fontSize: AppDimens.textBody,
                            color: AppColors.textPrimary)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _pick,
                  ),
                _previewLine(noRecipients),
                const SizedBox(height: AppDimens.spacingSm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _important,
                  activeThumbColor: AppColors.primary,
                  title: Text(AppStrings.msgMarkImportant),
                  subtitle: Text(AppStrings.msgMarkImportantSub),
                  onChanged: (v) => setState(() => _important = v),
                ),
                const SizedBox(height: AppDimens.spacingSm),
                Container(
                  padding: const EdgeInsets.all(AppDimens.spacingMd),
                  decoration: BoxDecoration(
                      color: AppColors.statusBg(AppColors.statusInfo),
                      borderRadius:
                          BorderRadius.circular(AppDimens.cardRadius)),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.schedule,
                            size: 18, color: AppColors.statusInfo),
                        const SizedBox(width: AppDimens.spacingSm),
                        Expanded(
                          child: Text(AppStrings.msgDelayNote,
                              style: TextStyle(
                                  fontSize: AppDimens.textCaption,
                                  height: 1.35,
                                  color: AppColors.textPrimary)),
                        ),
                      ]),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sending || noRecipients ? null : _send,
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send),
                label: Text(AppStrings.btnSend),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _previewLine(bool noRecipients) {
    final String text;
    Color color = AppColors.textSecondary;
    if (_audience.isEmpty) {
      return const SizedBox.shrink();
    } else if (_previewLoading) {
      text = '…';
    } else if (_previewError != null) {
      text = _previewError!;
      color = AppColors.statusDanger;
    } else if (noRecipients) {
      text = AppStrings.msgPreviewNone;
      color = AppColors.statusDanger;
    } else if (_preview != null) {
      text = AppStrings.msgPreviewCount(_preview!.recipientCount);
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(text,
          style: TextStyle(
              fontSize: AppDimens.textCaption,
              fontWeight: FontWeight.w600,
              color: color)),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppDimens.spacingXs),
        child: Text(text,
            style: TextStyle(
                fontSize: AppDimens.textCaption,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary)),
      );
}
