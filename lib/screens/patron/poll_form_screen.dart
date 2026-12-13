import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/mobile_message.dart';
import '../../models/overtime_poll.dart';
import '../../services/api_errors.dart';
import '../../widgets/audience_field.dart';
import '../../widgets/common_widgets.dart';

/// Patron: yeni fazla mesai anketi. Gönderim başarılıysa `true` ile kapanır.
class PollFormScreen extends StatefulWidget {
  /// Test için sabit "şimdi"
  final DateTime? now;
  const PollFormScreen({super.key, this.now});

  @override
  State<PollFormScreen> createState() => _PollFormScreenState();
}

class _PollFormScreenState extends State<PollFormScreen> {
  final _title = TextEditingController();
  final _quota = TextEditingController();
  final _note = TextEditingController();
  late DateTime _date;
  int _start = 18 * 60;
  int _end = 21 * 60;
  late DateTime _deadline;
  Audience _audience = Audience.everyone;
  int? _count;
  bool _sending = false;
  bool _submitted = false;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    final n = _now;
    // Varsayılan: bugün 18:00–21:00; saat geçtiyse yarın. Son cevap: 2 saat önce.
    var day = DateTime(n.year, n.month, n.day);
    if (!n.isBefore(day.add(const Duration(hours: 15)))) {
      day = day.add(const Duration(days: 1));
    }
    _date = day;
    _deadline = _startsAt.subtract(const Duration(hours: 2));
  }

  @override
  void dispose() {
    _title.dispose();
    _quota.dispose();
    _note.dispose();
    super.dispose();
  }

  DateTime get _startsAt =>
      DateTime(_date.year, _date.month, _date.day, _start ~/ 60, _start % 60);

  int? get _quotaValue =>
      _quota.text.trim().isEmpty ? null : int.tryParse(_quota.text.trim()) ?? 0;

  PollDraft get _draft => PollDraft(
      title: _title.text,
      date: _date,
      startMinutes: _start,
      endMinutes: _end,
      deadlineAt: _deadline,
      quota: _quotaValue,
      note: _note.text,
      target: _audience);

  String? _errorText(String? key) => switch (key) {
        'title' => AppStrings.pollErrTitle,
        'time' => AppStrings.pollErrTime,
        'deadline_past' => AppStrings.pollErrDeadlinePast,
        'deadline_after_start' => AppStrings.pollErrDeadlineAfterStart,
        'quota' => AppStrings.pollErrQuota,
        'target' => AppStrings.msgRecipientsRequired,
        _ => null,
      };

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(_now.year, _now.month, _now.day),
        lastDate: _now.add(const Duration(days: 365)));
    if (d == null) return;
    setState(() {
      // Son cevap zamanı mesai gününe göre aynı uzaklıkta kalsın
      final gap = _startsAt.difference(_deadline);
      _date = d;
      _deadline = _startsAt.subtract(gap);
    });
  }

  Future<void> _pickTime(bool start) async {
    final cur = start ? _start : _end;
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (t == null) return;
    setState(() {
      final m = t.hour * 60 + t.minute;
      if (start) {
        final gap = _startsAt.difference(_deadline);
        _start = m;
        _deadline = _startsAt.subtract(gap);
      } else {
        _end = m;
      }
    });
  }

  Future<void> _pickDeadline() async {
    final d = await showDatePicker(
        context: context,
        initialDate: _deadline.isBefore(_now) ? _now : _deadline,
        firstDate: DateTime(_now.year, _now.month, _now.day),
        lastDate: _date);
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_deadline));
    if (t == null) return;
    setState(
        () => _deadline = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _send() async {
    setState(() => _submitted = true);
    final draft = _draft;
    final error = _errorText(draft.validate(_now));
    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(AppStrings.pollCreateConfirmTitle),
        content: Text([
          if (_count != null) AppStrings.pollCreateConfirm(_count!),
          AppStrings.pollDelayNote,
        ].join('\n\n')),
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
      final r = await apiService.createPoll(draft);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
          content: Text(AppStrings.pollCreated(r.recipientCount)),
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
    final key = _draft.validate(_now);
    final shortDeadline =
        key == null && _deadline.difference(_now) < const Duration(hours: 1);
    final locale = AppStrings.locale.toString();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleNewPoll),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppDimens.spacingMd),
              children: [
                TextField(
                  controller: _title,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                      labelText: AppStrings.pollFieldTitle,
                      errorText: _submitted && key == 'title'
                          ? AppStrings.pollErrTitle
                          : null),
                ),
                _picker(
                    Icons.event_outlined,
                    AppStrings.pollFieldDate,
                    DateFormat('dd.MM.yyyy EEEE', locale).format(_date),
                    _pickDate),
                Row(children: [
                  Expanded(
                      child: _picker(
                          Icons.play_arrow_outlined,
                          AppStrings.pollFieldStart,
                          PollDraft.hm(_start),
                          () => _pickTime(true))),
                  const SizedBox(width: AppDimens.spacingSm),
                  Expanded(
                      child: _picker(
                          Icons.stop_outlined,
                          AppStrings.pollFieldEnd,
                          PollDraft.hm(_end),
                          () => _pickTime(false))),
                ]),
                if (key == 'time') _error(AppStrings.pollErrTime),
                _picker(
                    Icons.timer_outlined,
                    AppStrings.pollFieldDeadline,
                    DateFormat('dd.MM.yyyy HH:mm').format(_deadline),
                    _pickDeadline),
                if (key == 'deadline_past' || key == 'deadline_after_start')
                  _error(_errorText(key)!),
                if (shortDeadline) _warning(AppStrings.pollShortDeadline),
                const SizedBox(height: AppDimens.spacingSm),
                TextField(
                  controller: _quota,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(5),
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                      labelText: AppStrings.pollFieldQuota,
                      errorText:
                          key == 'quota' ? AppStrings.pollErrQuota : null),
                ),
                const SizedBox(height: AppDimens.spacingSm),
                TextField(
                  controller: _note,
                  maxLength: 2000,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                      labelText: AppStrings.pollFieldNote,
                      alignLabelWithHint: true),
                ),
                AudienceField(
                    value: _audience,
                    preview: apiService.previewPoll,
                    onChanged: (a) => setState(() => _audience = a),
                    onCount: (n) => setState(() => _count = n)),
                const SizedBox(height: AppDimens.spacingMd),
                _info(AppStrings.pollDelayNote),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sending || _count == 0 ? null : _send,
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

  Widget _picker(
          IconData icon, String label, String value, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsets.only(top: AppDimens.spacingSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
          onTap: onTap,
          child: InputDecorator(
            decoration: InputDecoration(
                labelText: label, prefixIcon: Icon(icon), isDense: true),
            child: Text(value,
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    color: AppColors.textPrimary)),
          ),
        ),
      );

  Widget _error(String text) => Padding(
        padding: const EdgeInsets.only(top: 4, left: 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: AppDimens.textCaption,
                color: AppColors.statusDanger)),
      );

  Widget _warning(String text) =>
      _box(text, AppColors.statusWarning, Icons.warning_amber_outlined);
  Widget _info(String text) => _box(text, AppColors.statusInfo, Icons.schedule);

  Widget _box(String text, Color color, IconData icon) => Container(
        margin: const EdgeInsets.only(top: AppDimens.spacingSm),
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        decoration: BoxDecoration(
            color: AppColors.statusBg(color),
            borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppDimens.spacingSm),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: AppDimens.textCaption,
                    height: 1.35,
                    color: AppColors.textPrimary)),
          ),
        ]),
      );
}
