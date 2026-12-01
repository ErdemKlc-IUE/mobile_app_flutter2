import 'package:flutter/material.dart';
import 'package:quick_actions/quick_actions.dart';

import '../constants/app_strings.dart';
import '../main.dart';
import '../screens/patron/pending_requests_screen.dart';
import '../screens/personel/location_checkin_screen.dart';
import '../screens/personel/qr_checkin_screen.dart';

/// Uygulama ikonuna uzun basınca çıkan kısayollar
class ShortcutService {
  static const _qr = 'qr_checkin';
  static const _location = 'location_checkin';
  static const _pending = 'pending_requests';
  static const _qa = QuickActions();
  static String? _pendingType;

  static Future<void> init() async {
    try {
      await _qa.initialize((type) {
        _pendingType = type;
        WidgetsBinding.instance.addPostFrameCallback((_) => _consume());
      });
      await refresh();
    } catch (_) {}
  }

  /// Oturum durumuna göre kısayolları günceller
  static Future<void> refresh() async {
    try {
      if (!sessionManager.isLoggedIn) {
        await _qa.clearShortcutItems();
      } else if (sessionManager.isPatron) {
        await _qa.setShortcutItems([
          ShortcutItem(
              type: _pending,
              localizedTitle: AppStrings.titlePendingRequests,
              icon: 'ic_shortcut_pending'),
        ]);
      } else {
        await _qa.setShortcutItems([
          ShortcutItem(
              type: _qr,
              localizedTitle: AppStrings.shortcutQr,
              icon: 'ic_shortcut_qr'),
          ShortcutItem(
              type: _location,
              localizedTitle: AppStrings.shortcutLocation,
              icon: 'ic_shortcut_location'),
        ]);
      }
    } catch (_) {}
  }

  static void _consume([int attempt = 0]) {
    final type = _pendingType;
    final nav = navigatorKey.currentState;
    if (type == null) return;
    if (nav == null) {
      if (attempt < 10) {
        Future.delayed(
            const Duration(milliseconds: 200), () => _consume(attempt + 1));
      }
      return;
    }
    _pendingType = null;
    if (!sessionManager.isLoggedIn) return;
    Widget? screen;
    if (type == _pending && sessionManager.isPatron) {
      screen = const PendingRequestsScreen();
    } else if (type == _qr && !sessionManager.isPatron) {
      screen = const QrCheckInScreen();
    } else if (type == _location && !sessionManager.isPatron) {
      screen = const LocationCheckInScreen();
    }
    if (screen != null) nav.push(MaterialPageRoute(builder: (_) => screen!));
  }
}
