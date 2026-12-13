import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../constants/app_theme.dart';
import '../main.dart';
import '../models/app_config.dart';
import '../models/mobile_message.dart';
import '../screens/personel/messages_screen.dart';
import '../services/screen_access.dart';

/// Okunmamış "önemli" yönetici mesajı varsa Personel Paneli'nin üstünde
/// görünen kart. Dokununca mesaj açılır ve okundu sayılır.
class ImportantMessageCard extends StatelessWidget {
  const ImportantMessageCard({super.key});

  void _open(BuildContext context, PersonnelMessage m) {
    messageService.markRead(m);
    ScreenAccess.open(context, ScreenKey.messages,
        (_) => MessageDetailScreen(message: m.asRead(DateTime.now())));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PersonnelMessage?>(
      valueListenable: messageService.importantUnread,
      builder: (context, m, _) {
        if (m == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppDimens.spacingSm),
          child: Material(
            color: AppColors.statusBg(AppColors.statusDanger),
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppDimens.cardRadius),
              onTap: () => _open(context, m),
              child: Padding(
                padding: const EdgeInsets.all(AppDimens.spacingMd),
                child: Row(children: [
                  const Icon(Icons.mark_email_unread_outlined,
                      color: AppColors.statusDanger),
                  const SizedBox(width: AppDimens.spacingSm),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.msgImportantCard,
                              style: TextStyle(
                                  fontSize: AppDimens.textCaption,
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: 2),
                          Text(m.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppDimens.textBody,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary)),
                        ]),
                  ),
                  Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
