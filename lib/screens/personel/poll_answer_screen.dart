import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/app_config.dart';
import '../../models/overtime_poll.dart';
import '../../services/api_errors.dart';
import '../../services/screen_access.dart';
import '../../utils/date_utils.dart';
import '../../widgets/common_widgets.dart';

String pollAnswerLabel(String? answer) => switch (answer) {
      PollAnswer.yes => AppStrings.pollYes,
      PollAnswer.no => AppStrings.pollNo,
      _ => AppStrings.pollNoAnswer,
    };

String formatPollDay(DateTime? d) => d == null
    ? ''
    : DateFormat('dd.MM.yyyy EEEE', AppStrings.locale.toString()).format(d);

String formatPollDateTime(DateTime? d) =>
    d == null ? '' : DateFormat('dd.MM.yyyy HH:mm').format(d);

/// "14.12.2026 Pazartesi 18:00–21:00"
String pollWhenText(OvertimePoll p) =>
    [formatPollDay(p.date), p.timeRange].where((s) => s.isNotEmpty).join(' ');

/// Son cevap satırı: tarih ve (açıksa) kalan süre
String pollDeadlineText(OvertimePoll p, DateTime now) {
  final d = p.deadlineAt;
  if (d == null) return '';
  final base = formatPollDateTime(d);
  if (!p.isOpenAt(now)) return '$base (${AppStrings.pollClosed})';
  return '$base (${AppStrings.pollTimeLeft(PdksDate.duration(d.difference(now)))})';
}

/// Anketin gün/saat ve son cevap bilgisi (personel ve patron ekranlarında ortak)
class PollInfoRows extends StatelessWidget {
  final OvertimePoll poll;
  final DateTime now;
  const PollInfoRows({super.key, required this.poll, required this.now});

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String label, String value, {Color? color}) =>
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: AppDimens.spacingSm),
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: '$label: ',
                    style: TextStyle(color: AppColors.textSecondary)),
                TextSpan(
                    text: value,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: color ?? AppColors.textPrimary)),
              ], style: const TextStyle(fontSize: AppDimens.textBody))),
            ),
          ]),
        );
    final open = poll.isOpenAt(now);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      row(Icons.event_outlined, AppStrings.pollWhen, pollWhenText(poll)),
      row(Icons.timer_outlined, AppStrings.pollDeadline,
          pollDeadlineText(poll, now),
          color: open ? null : AppColors.statusNeutral),
      if (poll.quota != null)
        row(Icons.groups_outlined, AppStrings.pollQuota, '${poll.quota}'),
    ]);
  }
}

/// Personel: anketi cevaplama (Katılacağım / Katılamayacağım + not)
class PollAnswerScreen extends StatefulWidget {
  final OvertimePoll poll;

  /// Test için sabit "şimdi"
  final DateTime? now;
  const PollAnswerScreen({super.key, required this.poll, this.now});

  @override
  State<PollAnswerScreen> createState() => _PollAnswerScreenState();
}

class _PollAnswerScreenState extends State<PollAnswerScreen> {
  late OvertimePoll _poll = widget.poll;
  late final _note = TextEditingController(text: widget.poll.responseNote);
  String? _sending;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _answer(String answer) async {
    if (_sending != null) return;
    setState(() => _sending = answer);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await pollService.answer(_poll, answer, note: _note.text);
      if (!mounted) return;
      setState(() => _poll = _poll.answered(answer, _note.text.trim(), _now));
      messenger.showSnackBar(SnackBar(
          content: Text(AppStrings.pollAnswerSaved(pollAnswerLabel(answer))),
          backgroundColor: AppColors.statusSuccess));
    } catch (e) {
      if (!mounted) return;
      final closed = apiErrorCode(e) == ApiErrorCode.pollClosed;
      messenger.showSnackBar(SnackBar(
          content:
              Text(closed ? AppStrings.pollClosedMessage : apiErrorMessage(e)),
          backgroundColor: AppColors.statusDanger));
      if (closed) pollService.sync();
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _poll;
    final open = p.isOpenAt(_now);
    return ScreenGuard(
      screenKey: ScreenKey.overtimePolls,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PdksToolbar(title: AppStrings.titlePollAnswer),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            children: [
              PdksCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title,
                          style: TextStyle(
                              fontSize: AppDimens.textSubtitle,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 4),
                      PollInfoRows(poll: p, now: _now),
                      if (p.note.isNotEmpty) ...[
                        Divider(
                            height: AppDimens.spacingLg,
                            color: AppColors.divider),
                        Text(p.note,
                            style: TextStyle(
                                fontSize: AppDimens.textBody,
                                height: 1.4,
                                color: AppColors.textPrimary)),
                      ],
                    ]),
              ),
              const SizedBox(height: AppDimens.spacingSm),
              PdksCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(AppStrings.pollYourAnswer,
                              style: TextStyle(
                                  fontSize: AppDimens.textCaption,
                                  color: AppColors.textSecondary)),
                        ),
                        PollAnswerBadge(answer: p.answer),
                      ]),
                      if (!open) ...[
                        const SizedBox(height: AppDimens.spacingSm),
                        Text(AppStrings.pollClosedMessage,
                            style: TextStyle(
                                fontSize: AppDimens.textBody,
                                color: AppColors.textSecondary)),
                        if (p.responseNote.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(p.responseNote,
                              style: TextStyle(
                                  fontSize: AppDimens.textBody,
                                  color: AppColors.textPrimary)),
                        ],
                      ] else ...[
                        const SizedBox(height: AppDimens.spacingSm),
                        TextField(
                          controller: _note,
                          maxLength: 2000,
                          minLines: 1,
                          maxLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                              labelText: AppStrings.pollNoteOptional,
                              counterText: ''),
                        ),
                        const SizedBox(height: AppDimens.spacingSm),
                        _button(PollAnswer.yes, AppColors.statusSuccess,
                            Icons.check_circle_outline),
                        const SizedBox(height: AppDimens.spacingSm),
                        _button(PollAnswer.no, AppColors.statusDanger,
                            Icons.cancel_outlined),
                        const SizedBox(height: AppDimens.spacingSm),
                        Text(AppStrings.pollChangeHint,
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textHint)),
                      ],
                    ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(String answer, Color color, IconData icon) {
    final selected = _poll.answer == answer;
    final busy = _sending == answer;
    return SizedBox(
      width: double.infinity,
      child: selected
          ? ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: color, foregroundColor: Colors.white),
              onPressed: _sending != null ? null : () => _answer(answer),
              icon: busy ? _spinner(Colors.white) : Icon(icon),
              label: Text(pollAnswerLabel(answer)),
            )
          : OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: color,
                  side: BorderSide(color: color),
                  minimumSize: const Size.fromHeight(AppDimens.buttonHeight)),
              onPressed: _sending != null ? null : () => _answer(answer),
              icon: busy ? _spinner(color) : Icon(icon),
              label: Text(pollAnswerLabel(answer)),
            ),
    );
  }

  Widget _spinner(Color c) => SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(strokeWidth: 2, color: c));
}

/// Cevap rozeti: Katılacağım (yeşil), Katılamayacağım (kırmızı), yok (gri)
class PollAnswerBadge extends StatelessWidget {
  final String? answer;

  /// Cevap yokken gösterilecek metin (personelde "Cevap bekleniyor")
  final String? emptyLabel;
  const PollAnswerBadge({super.key, required this.answer, this.emptyLabel});

  @override
  Widget build(BuildContext context) {
    final fg = switch (answer) {
      PollAnswer.yes => AppColors.statusSuccess,
      PollAnswer.no => AppColors.statusDanger,
      _ => AppColors.statusNeutral,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
          color: answer == null ? AppColors.inputFill : AppColors.statusBg(fg),
          borderRadius: BorderRadius.circular(12)),
      child: Text(
          answer == null
              ? (emptyLabel ?? AppStrings.pollNoAnswer)
              : pollAnswerLabel(answer),
          style:
              TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg)),
    );
  }
}

/// Personel: kendisine gönderilen tüm anketler (açık ve kapanan)
class MyPollsScreen extends StatefulWidget {
  final DateTime? now;
  const MyPollsScreen({super.key, this.now});

  @override
  State<MyPollsScreen> createState() => _MyPollsScreenState();
}

class _MyPollsScreenState extends State<MyPollsScreen> {
  List<OvertimePoll> _items = [];
  bool _loading = true;
  bool _unsupported = false;
  String? _error;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final list = await apiService.getMyPolls(all: true);
      if (!mounted) return;
      setState(() => _items = list);
      pollService.sync();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (isFeatureMissing(e)) {
          _unsupported = true;
        } else if (_items.isEmpty) {
          _error = apiErrorMessage(e);
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(OvertimePoll p) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => PollAnswerScreen(poll: p)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenGuard(
      screenKey: ScreenKey.overtimePolls,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PdksToolbar(title: AppStrings.titleMyPolls),
        body: SafeArea(child: _body()),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_unsupported) return EmptyState(message: AppStrings.pollNotSupported);
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: _items.isEmpty
          ? ListView(children: [
              SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.6,
                  child: EmptyState(message: AppStrings.pollEmptyMine))
            ])
          : ListView(
              padding: const EdgeInsets.all(AppDimens.spacingMd),
              children: [
                for (final p in _items)
                  PollTile(
                      poll: p,
                      now: _now,
                      trailing: PollAnswerBadge(
                          answer: p.answer,
                          emptyLabel: p.isOpenAt(_now)
                              ? AppStrings.pollAwaiting
                              : null),
                      onTap: () => _open(p)),
              ],
            ),
    );
  }
}

/// Anket listesi satırı (personel ve patron listelerinde ortak)
class PollTile extends StatelessWidget {
  final OvertimePoll poll;
  final DateTime now;
  final Widget? trailing;
  final String? footer;
  final VoidCallback onTap;
  const PollTile(
      {super.key,
      required this.poll,
      required this.now,
      required this.onTap,
      this.trailing,
      this.footer});

  @override
  Widget build(BuildContext context) {
    return PdksCard(
      margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Text(poll.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppDimens.spacingSm),
            trailing!,
          ],
        ]),
        PollInfoRows(poll: poll, now: now),
        if (footer != null) ...[
          const SizedBox(height: 6),
          Text(footer!,
              style: TextStyle(
                  fontSize: AppDimens.textCaption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary)),
        ],
      ]),
    );
  }
}
