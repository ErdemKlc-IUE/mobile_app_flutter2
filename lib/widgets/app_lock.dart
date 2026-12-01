import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';

/// Biyometrik uygulama kilidi. Açıksa uygulama başlarken ve arka planda
/// [AppLockConfig.relockAfter] süresinden fazla kaldıktan sonra kilit ekranı gösterir.
class AppLock extends StatefulWidget {
  final Widget child;
  const AppLock({super.key, required this.child});

  /// Ayar açılırken cihazın desteklediğini ve kullanıcının doğrulayabildiğini kontrol eder
  static Future<bool> verifyNow() async {
    final auth = LocalAuthentication();
    try {
      if (!await auth.isDeviceSupported()) return false;
      return await auth.authenticate(
          localizedReason: AppStrings.lockReason,
          persistAcrossBackgrounding: true);
    } catch (_) {
      return false;
    }
  }

  @override
  State<AppLock> createState() => _AppLockState();
}

class AppLockConfig {
  static const relockAfter = Duration(minutes: 5);
}

class _AppLockState extends State<AppLock> with WidgetsBindingObserver {
  final _auth = LocalAuthentication();
  bool _locked = false;
  bool _authInProgress = false;
  DateTime? _backgroundAt;

  bool get _enabled => appSettings.biometricLock && sessionManager.isLoggedIn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_enabled) {
      _locked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_authInProgress) return; // Biyometrik pencere uygulamayı duraklatır
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _backgroundAt;
      _backgroundAt = null;
      if (_enabled &&
          !_locked &&
          at != null &&
          DateTime.now().difference(at) >= AppLockConfig.relockAfter) {
        setState(() => _locked = true);
        _unlock();
      }
    }
  }

  Future<void> _unlock() async {
    if (_authInProgress) return;
    _authInProgress = true;
    bool ok = false;
    try {
      ok = await _auth.authenticate(
          localizedReason: AppStrings.lockReason,
          persistAcrossBackgrounding: true);
    } catch (_) {
      ok = false;
    } finally {
      // Yaşam döngüsü olaylarının yerleşmesi için kısa bekleme
      await Future.delayed(const Duration(milliseconds: 300));
      _authInProgress = false;
      _backgroundAt = null;
    }
    if (ok && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      widget.child,
      if (_locked)
        Positioned.fill(
          child: Material(
            color: AppColors.background,
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimens.spacingXl),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                          gradient: AppColors.orangeGradient,
                          shape: BoxShape.circle),
                      child: const Icon(Icons.lock_outline,
                          color: AppColors.white, size: 48),
                    ),
                    const SizedBox(height: AppDimens.spacingLg),
                    Text(AppStrings.lockTitle,
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: AppDimens.spacingSm),
                    Text(AppStrings.lockSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: AppDimens.spacingLg),
                    SizedBox(
                      width: 220,
                      child: ElevatedButton.icon(
                        onPressed: _unlock,
                        icon: const Icon(Icons.fingerprint),
                        label: Text(AppStrings.lockUnlock),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}
