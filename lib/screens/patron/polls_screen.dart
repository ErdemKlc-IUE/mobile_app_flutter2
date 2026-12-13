import 'package:flutter/material.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/overtime_poll.dart';
import '../../services/api_errors.dart';
import '../../widgets/common_widgets.dart';
import '../personel/poll_answer_screen.dart';
import 'poll_detail_screen.dart';
import 'poll_form_screen.dart';

/// Patron: fazla mesai anketleri (Açık / Kapanan)
class PollsScreen extends StatefulWidget {
  final DateTime? now;
  const PollsScreen({super.key, this.now});

  @override
  State<PollsScreen> createState() => _PollsScreenState();
}

class _PollsScreenState extends State<PollsScreen> {
  bool _showOpen = true;
  final Map<bool, List<OvertimePoll>> _lists = {};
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
    final open = _showOpen;
    setState(() {
      _loading = _lists[open] == null;
      _error = null;
    });
    try {
      final list = await apiService.getPolls(open: open);
      if (mounted) setState(() => _lists[open] = list);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (isFeatureMissing(e)) {
          _unsupported = true;
        } else {
          _error = apiErrorMessage(e);
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _tab(bool open) {
    if (_showOpen == open) return;
    setState(() => _showOpen = open);
    _load();
  }

  Future<void> _create() async {
    final created = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const PollFormScreen()));
    if (created == true) {
      _lists.remove(true);
      if (!_showOpen) setState(() => _showOpen = true);
      _load();
    }
  }

  Future<void> _open(OvertimePoll p) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => PollDetailScreen(id: p.id)));
    // Ayrıntıda anket kapatılmış olabilir: iki liste de yenilenir
    _lists.remove(!_showOpen);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titlePolls),
      floatingActionButton: _unsupported
          ? null
          : FloatingActionButton.extended(
              onPressed: _create,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
              icon: const Icon(Icons.add),
              label: Text(AppStrings.btnNewPoll),
            ),
      body: SafeArea(
        child: _unsupported
            ? EmptyState(message: AppStrings.pollNotSupported)
            : Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd,
                      AppDimens.spacingSm, AppDimens.spacingMd, 0),
                  child: Row(children: [
                    ChoiceChip(
                        label: Text(AppStrings.pollTabOpen),
                        selected: _showOpen,
                        selectedColor: AppColors.primaryVeryLight,
                        onSelected: (_) => _tab(true)),
                    const SizedBox(width: 8),
                    ChoiceChip(
                        label: Text(AppStrings.pollTabClosed),
                        selected: !_showOpen,
                        selectedColor: AppColors.primaryVeryLight,
                        onSelected: (_) => _tab(false)),
                  ]),
                ),
                Expanded(child: _body()),
              ]),
      ),
    );
  }

  Widget _body() {
    final items = _lists[_showOpen];
    if (_loading || (items == null && _error == null)) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (items == null) return ErrorState(message: _error!, onRetry: _load);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(children: [
              SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.5,
                  child: EmptyState(
                      message: _showOpen
                          ? AppStrings.pollEmptyOpen
                          : AppStrings.pollEmptyClosed))
            ])
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd,
                  AppDimens.spacingSm, AppDimens.spacingMd, 88),
              children: [
                for (final p in items)
                  PollTile(
                      poll: p,
                      now: _now,
                      footer: AppStrings.pollCounts(
                          p.yesCount, p.noCount, p.unansweredCount),
                      onTap: () => _open(p)),
              ],
            ),
    );
  }
}
