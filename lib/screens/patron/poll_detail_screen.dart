import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/overtime_poll.dart';
import '../../services/api_errors.dart';
import '../../services/report_export.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/export_button.dart';
import '../personel/poll_answer_screen.dart';

enum _PollFilter { all, yes, no, none, mismatch }

String pollMismatchLabel(String? mismatch) => switch (mismatch) {
      PollMismatch.yesLeftEarly => AppStrings.pollMismatchYesLeft,
      PollMismatch.noStayed => AppStrings.pollMismatchNoStayed,
      _ => '',
    };

/// Patron: anketin cevapları, kontenjan, gerçekleşen çıkışlar
class PollDetailScreen extends StatefulWidget {
  final int id;
  final DateTime? now;
  const PollDetailScreen({super.key, required this.id, this.now});

  /// Sunucu "anlık bildirim tanımlı değil" dediyse hatırlat düğmesi gizlenir
  static const kPushUnavailable = 'poll_push_unavailable';

  @override
  State<PollDetailScreen> createState() => _PollDetailScreenState();
}

class _PollDetailScreenState extends State<PollDetailScreen> {
  PollDetail? _detail;
  String? _error;
  bool _busy = false;
  _PollFilter _filter = _PollFilter.all;

  DateTime get _now => widget.now ?? DateTime.now();
  bool get _remindHidden =>
      appSettings.prefs.getBool(PollDetailScreen.kPushUnavailable) ?? false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await apiService.getPoll(widget.id);
      if (mounted) setState(() => _detail = d);
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    }
  }

  void _snack(String text, {Color? color}) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text), backgroundColor: color));

  Future<void> _close() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(AppStrings.pollClose),
        content: Text(AppStrings.pollCloseConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(AppStrings.btnCancel)),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(AppStrings.pollClose)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await apiService.closePoll(widget.id);
      if (!mounted) return;
      _snack(AppStrings.pollClosedDone, color: AppColors.statusSuccess);
      await _load();
    } catch (e) {
      if (mounted) _snack(apiErrorMessage(e), color: AppColors.statusDanger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remind() async {
    setState(() => _busy = true);
    try {
      final r = await apiService.remindPoll(widget.id);
      if (mounted) {
        _snack(AppStrings.pollReminded(r.recipientCount),
            color: AppColors.statusSuccess);
      }
    } catch (e) {
      if (!mounted) return;
      if (apiErrorCode(e) == ApiErrorCode.pushUnavailable) {
        await appSettings.prefs
            .setBool(PollDetailScreen.kPushUnavailable, true);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            content: Text(AppStrings.pollRemindUnavailable),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: Text(AppStrings.btnOk)),
            ],
          ),
        );
      } else {
        _snack(apiErrorMessage(e), color: AppColors.statusDanger);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ReportTable _report(PollDetail d) {
    final p = d.poll;
    return ReportTable(
      title: p.title,
      subtitle: pollWhenText(p),
      fileBase: '${AppStrings.titlePolls}_${p.title}',
      headers: [
        AppStrings.pdfName,
        AppStrings.pollColAnswer,
        AppStrings.pollColNote,
        AppStrings.pollColAnsweredAt,
        AppStrings.pollColActualOut,
        AppStrings.pollColMismatch,
      ],
      rows: [
        for (final r in d.recipients)
          [
            r.name,
            pollAnswerLabel(r.answer),
            r.note,
            formatPollDateTime(r.answeredAt),
            r.actualCheckOut == null
                ? ''
                : DateFormat('HH:mm').format(r.actualCheckOut!),
            pollMismatchLabel(r.mismatch),
          ]
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titlePollDetail, actions: [
        ExportButton(
            report:
                d == null || d.recipients.isEmpty ? null : () => _report(d)),
      ]),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    final d = _detail;
    if (d == null) {
      return _error != null
          ? ErrorState(message: _error!, onRetry: _load)
          : const Center(
              child: CircularProgressIndicator(color: AppColors.primary));
    }
    final p = d.poll;
    final open = p.isOpenAt(_now);
    final people = d.recipients.where((r) => switch (_filter) {
          _PollFilter.all => true,
          _PollFilter.yes => r.answer == PollAnswer.yes,
          _PollFilter.no => r.answer == PollAnswer.no,
          _PollFilter.none => r.answer == null,
          _PollFilter.mismatch => r.mismatch != null,
        });
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        children: [
          PdksCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.title,
                  style: TextStyle(
                      fontSize: AppDimens.textSubtitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              PollInfoRows(poll: p, now: _now),
              if (p.note.isNotEmpty) ...[
                const SizedBox(height: AppDimens.spacingSm),
                Text(p.note,
                    style: TextStyle(
                        fontSize: AppDimens.textBody,
                        height: 1.4,
                        color: AppColors.textPrimary)),
              ],
              const SizedBox(height: AppDimens.spacingMd),
              Row(children: [
                _stat(p.yesCount, AppStrings.pollStatYes,
                    AppColors.statusSuccess),
                _stat(p.noCount, AppStrings.pollStatNo, AppColors.statusDanger),
                _stat(p.unansweredCount, AppStrings.pollStatNone,
                    AppColors.statusNeutral),
              ]),
              if (p.quota != null) ...[
                const SizedBox(height: AppDimens.spacingMd),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (p.yesCount / p.quota!).clamp(0.0, 1.0),
                    minHeight: 6,
                    color: p.quotaFull
                        ? AppColors.statusSuccess
                        : AppColors.primary,
                    backgroundColor: AppColors.inputFill,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                    p.quotaFull
                        ? '${AppStrings.pollQuotaOf(p.yesCount, p.quota!)} · ${AppStrings.pollQuotaFull}'
                        : AppStrings.pollQuotaOf(p.yesCount, p.quota!),
                    style: TextStyle(
                        fontSize: AppDimens.textCaption,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary)),
              ],
              if (open) ...[
                const SizedBox(height: AppDimens.spacingSm),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  if (!_remindHidden && p.unansweredCount > 0)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _remind,
                      icon: const Icon(Icons.notifications_active_outlined,
                          size: 18),
                      label: Text(AppStrings.pollRemind),
                    ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.statusDanger),
                    onPressed: _busy ? null : _close,
                    icon: const Icon(Icons.lock_outline, size: 18),
                    label: Text(AppStrings.pollClose),
                  ),
                ]),
              ],
            ]),
          ),
          const SizedBox(height: AppDimens.spacingSm),
          Wrap(spacing: 8, runSpacing: 4, children: [
            _chip(_PollFilter.all,
                '${AppStrings.msgFilterAll} (${d.recipients.length})'),
            _chip(_PollFilter.yes, AppStrings.pollStatYes),
            _chip(_PollFilter.no, AppStrings.pollStatNo),
            _chip(_PollFilter.none, AppStrings.pollStatNone),
            if (d.mismatchCount > 0)
              _chip(_PollFilter.mismatch,
                  '${AppStrings.pollFilterMismatch} (${d.mismatchCount})'),
          ]),
          const SizedBox(height: AppDimens.spacingXs),
          if (people.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppDimens.spacingLg),
              child: EmptyState(message: AppStrings.noRecords),
            )
          else
            PdksCard(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.spacingMd,
                  vertical: AppDimens.spacingXs),
              child: Column(children: [
                for (final r in people) _person(r),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _person(PollRecipient r) {
    final lines = <String>[
      if (r.answeredAt != null)
        [
          formatPollDateTime(r.answeredAt),
          if (r.changedCount > 0) AppStrings.pollChanged(r.changedCount),
        ].join(' · '),
      if (r.note.isNotEmpty) r.note,
      if (r.actualCheckOut != null)
        AppStrings.pollActualOut(DateFormat('HH:mm').format(r.actualCheckOut!)),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingSm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.name.isEmpty ? '#${r.personnelId}' : r.name,
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            for (final l in lines)
              Text(l,
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      color: AppColors.textSecondary)),
            if (r.mismatch != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(pollMismatchLabel(r.mismatch),
                    style: const TextStyle(
                        fontSize: AppDimens.textCaption,
                        fontWeight: FontWeight.bold,
                        color: AppColors.statusDanger)),
              ),
          ]),
        ),
        const SizedBox(width: AppDimens.spacingSm),
        PollAnswerBadge(answer: r.answer),
      ]),
    );
  }

  Widget _stat(int n, String label, Color color) => Expanded(
        child: Column(children: [
          Text('$n',
              style: TextStyle(
                  fontSize: AppDimens.textTitle,
                  fontWeight: FontWeight.bold,
                  color: color)),
          // Büyük yazıda uzun etiket ("Katılamayacak") bölünmesin
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                maxLines: 1,
                style: TextStyle(
                    fontSize: AppDimens.textCaption,
                    color: AppColors.textSecondary)),
          ),
        ]),
      );

  Widget _chip(_PollFilter f, String label) => ChoiceChip(
        label: Text(label),
        selected: _filter == f,
        selectedColor: AppColors.primaryVeryLight,
        onSelected: (_) => setState(() => _filter = f),
      );
}
