import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../services/notification_history.dart';
import '../widgets/common_widgets.dart';

/// Cihazda gösterilen bildirimlerin geçmişi (son 50)
class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({super.key});
  @override
  State<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen> {
  List<NotificationEntry> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await NotificationHistory.all();
    await NotificationHistory.markAllRead();
    if (mounted) {
      setState(() {
        _items = l;
        _loading = false;
      });
    }
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              content: const Text(AppStrings.notifClearConfirm),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text(AppStrings.btnCancel)),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text(AppStrings.btnYes)),
              ],
            ));
    if (ok != true) return;
    await NotificationHistory.clear();
    if (mounted) setState(() => _items = []);
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd.MM.yyyy HH:mm');
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleNotificationHistory, actions: [
        if (_items.isNotEmpty)
          IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: AppStrings.notifClear,
              onPressed: _clear),
      ]),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _items.isEmpty
              ? const EmptyState(message: AppStrings.notifHistoryEmpty)
              : ListView.separated(
                  padding: const EdgeInsets.all(AppDimens.spacingSm),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppDimens.spacingXs),
                  itemBuilder: (_, i) {
                    final e = _items[i];
                    return PdksCard(
                      margin: EdgeInsets.zero,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                                e.read
                                    ? Icons.notifications_none
                                    : Icons.notifications_active,
                                color: e.read
                                    ? AppColors.textHint
                                    : AppColors.primary),
                            const SizedBox(width: AppDimens.spacingSm),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(e.title,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary)),
                                    if (e.body.isNotEmpty)
                                      Text(e.body,
                                          style: const TextStyle(
                                              fontSize: AppDimens.textCaption,
                                              color: AppColors.textSecondary)),
                                    const SizedBox(height: 2),
                                    Text(df.format(e.time),
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textHint)),
                                  ]),
                            ),
                          ]),
                    );
                  }),
    );
  }
}
