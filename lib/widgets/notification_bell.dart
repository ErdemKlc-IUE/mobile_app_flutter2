import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/app_config.dart';
import '../screens/notification_history_screen.dart';
import '../screens/personel/messages_screen.dart';
import '../services/notification_history.dart';
import '../services/screen_access.dart';

/// Zil ikonu. Personelde (mesaj yetkisi açıksa) yönetici mesajlarını açar ve
/// okunmamış mesaj sayısını gösterir; patronda ve mesaj yetkisi kapalıyken
/// yerel bildirim geçmişini açar.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});
  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with WidgetsBindingObserver {
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final n = await NotificationHistory.unreadCount();
    if (mounted) setState(() => _unread = n);
  }

  bool _messagesMode(AppConfig config) =>
      !sessionManager.isPatron &&
      config.fromServer &&
      config.isScreenAllowed(ScreenKey.messages) &&
      messageService.supported;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppConfig>(
      valueListenable: appConfig.current,
      builder: (context, config, _) {
        if (!_messagesMode(config)) {
          return _button(
              tooltip: AppStrings.titleNotificationHistory,
              count: _unread,
              onPressed: () async {
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationHistoryScreen()));
                _refresh();
              });
        }
        return ValueListenableBuilder<int>(
          valueListenable: messageService.unread,
          builder: (context, unread, _) => _button(
              tooltip: AppStrings.titleMessages,
              count: unread,
              onPressed: () => ScreenAccess.open(
                  context, ScreenKey.messages, (_) => const MessagesScreen())),
        );
      },
    );
  }

  Widget _button(
          {required String tooltip,
          required int count,
          required VoidCallback onPressed}) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text(count > 9 ? '9+' : '$count'),
          backgroundColor: AppColors.statusDanger,
          child:
              const Icon(Icons.notifications_outlined, color: AppColors.white),
        ),
      );
}
