import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/app_config.dart';

/// Personel ekranlarına erişim: yönetici bir ekranı kapattıysa o ekrana
/// giden her yol (ana ekran kartı, kısayol, bildirim) buradan geçer.
class ScreenAccess {
  ScreenAccess._();

  /// Ekran yetkileri yalnız personel için geçerlidir.
  static bool allowed(ScreenKey key) =>
      sessionManager.isPatron || appConfig.value.isScreenAllowed(key);

  /// Ekran açıksa rota döner (açıkken kapatılırsa kendiliğinden kapanır).
  static Route<T> route<T>(ScreenKey key, WidgetBuilder builder) =>
      MaterialPageRoute<T>(
          builder: (context) =>
              ScreenGuard(screenKey: key, child: Builder(builder: builder)));

  /// Ekran açıksa açar; kapalıysa bilgi diyaloğu gösterir.
  static Future<T?> open<T>(
      BuildContext context, ScreenKey key, WidgetBuilder builder) async {
    if (!allowed(key)) {
      await showDisabledDialog(context);
      return null;
    }
    return Navigator.push<T>(context, route<T>(key, builder));
  }

  static Future<void> showDisabledDialog(BuildContext context) =>
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.block, color: AppColors.textSecondary, size: 36),
          title: Text(AppStrings.screenDisabledTitle),
          content: Text(AppStrings.screenDisabledMessage),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(AppStrings.btnOk)),
          ],
        ),
      );
}

/// Sarmaladığı ekran açıkken yönetici o ekranı kapatırsa ekranı kapatır
/// ve kullanıcıya bilgi verir.
class ScreenGuard extends StatefulWidget {
  const ScreenGuard({super.key, required this.screenKey, required this.child});
  final ScreenKey screenKey;
  final Widget child;

  @override
  State<ScreenGuard> createState() => _ScreenGuardState();
}

class _ScreenGuardState extends State<ScreenGuard> {
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    appConfig.current.addListener(_check);
  }

  @override
  void dispose() {
    appConfig.current.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (_closing || !mounted || ScreenAccess.allowed(widget.screenKey)) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      final nav = Navigator.of(context);
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (route == null) return;
      // Üstte açık diyalog/alt sayfa varsa önce onlar kapanır
      nav.popUntil((r) => r == route || r.isFirst);
      if (route.isActive && !route.isFirst) nav.removeRoute(route);
      messenger?.showSnackBar(
          SnackBar(content: Text(AppStrings.screenDisabledMessage)));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
