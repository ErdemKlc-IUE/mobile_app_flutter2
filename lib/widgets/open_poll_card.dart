import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/app_config.dart';
import '../models/overtime_poll.dart';
import '../screens/personel/poll_answer_screen.dart';
import '../services/screen_access.dart';

/// Personel Paneli'nin üstünde, cevaplanabilir fazla mesai anketleri.
/// Cevaplanmamış anket vurgulu gösterilir; dokununca cevap ekranı açılır.
class OpenPollCards extends StatelessWidget {
  /// Test için sabit "şimdi"
  final DateTime? now;
  const OpenPollCards({super.key, this.now});

  static const _max = 3;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<OvertimePoll>>(
      valueListenable: pollService.open,
      builder: (context, polls, _) {
        final t = now ?? DateTime.now();
        final list = polls.where((p) => p.isOpenAt(t)).take(_max).toList();
        return Column(children: [for (final p in list) _card(context, p, t)]);
      },
    );
  }

  Widget _card(BuildContext context, OvertimePoll p, DateTime t) {
    final accent =
        p.isAnswered ? AppColors.statusInfo : AppColors.statusWarning;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      child: Material(
        color: AppColors.statusBg(accent),
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          onTap: () => ScreenAccess.open(context, ScreenKey.overtimePolls,
              (_) => PollAnswerScreen(poll: p)),
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.how_to_vote_outlined, color: accent),
              const SizedBox(width: AppDimens.spacingSm),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.pollCardTitle,
                          style: TextStyle(
                              fontSize: AppDimens.textCaption,
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text(p.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: AppDimens.textBody,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Text(pollWhenText(p),
                          style: TextStyle(
                              fontSize: AppDimens.textCaption,
                              color: AppColors.textPrimary)),
                      Text(
                          '${AppStrings.pollDeadline}: ${pollDeadlineText(p, t)}',
                          style: TextStyle(
                              fontSize: AppDimens.textCaption,
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      PollAnswerBadge(
                          answer: p.answer,
                          emptyLabel: AppStrings.pollAwaiting),
                    ]),
              ),
              Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ]),
          ),
        ),
      ),
    );
  }
}
