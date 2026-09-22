import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../constants/app_constants.dart';
import '../constants/app_strings.dart';
import '../services/review_service.dart';

/// Kurallara uyuyorsa değerlendirme pop-up'ını gösterir.
/// Dashboard ekranlarının initState'inden çağrılır.
Future<void> maybeShowRatingDialog(BuildContext context) async {
  if (!await ReviewService.shouldShow()) return;

  final showIndex = await ReviewService.nextShowIndex();
  final isFirstShow = showIndex == 1;

  await ReviewService.markShown();

  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: !isFirstShow,
    builder: (_) => _RatingDialog(isFirstShow: isFirstShow),
  );
}

class _RatingDialog extends StatefulWidget {
  final bool isFirstShow;
  const _RatingDialog({required this.isFirstShow});

  @override
  State<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<_RatingDialog> {
  Timer? _timer;
  int _remaining = 0;
  bool _opening = false;

  bool get _closeEnabled => _remaining == 0;

  @override
  void initState() {
    super.initState();
    if (widget.isFirstShow) {
      _remaining = AppReviewConfig.firstShowCloseDelaySeconds;
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => _remaining--);
        if (_remaining <= 0) t.cancel();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _rate() async {
    setState(() => _opening = true);
    final ok = await ReviewService.openStoreListing();
    if (ok) await ReviewService.markRated();
    if (!mounted) return;
    Navigator.of(context).pop();
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.ratingStoreOpenFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final closeLabel = _closeEnabled
        ? AppStrings.ratingClose
        : '${AppStrings.ratingClose} ($_remaining)';

    return PopScope(
      canPop: !widget.isFirstShow || _closeEnabled,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius)),
        title: const Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.star_rounded, color: AppColors.accent, size: 48),
          SizedBox(height: AppDimens.spacingSm),
          Text(AppStrings.ratingTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
        ]),
        content: const Text(AppStrings.ratingMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: AppDimens.textBody, color: AppColors.textSecondary)),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: (_closeEnabled && !_opening)
                ? () => Navigator.of(context).pop()
                : null,
            child: Text(closeLabel,
                style: TextStyle(
                    color: _closeEnabled
                        ? AppColors.textSecondary
                        : AppColors.textHint)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: _opening ? null : _rate,
            child: _opening
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.white))
                : const Text(AppStrings.ratingRate),
          ),
        ],
      ),
    );
  }
}
