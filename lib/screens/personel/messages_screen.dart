import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/app_config.dart';
import '../../models/mobile_message.dart';
import '../../services/screen_access.dart';
import '../../widgets/common_widgets.dart';

String formatMessageDate(DateTime? d) =>
    d == null ? '' : DateFormat('dd.MM.yyyy HH:mm').format(d);

/// Personel: yöneticiden gelen mesajlar
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  static const _pageSize = 50;
  List<PersonnelMessage> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  String? _error;
  bool _unsupported = false;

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
    final list = await messageService.sync();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (list != null) {
        _items = list;
        _page = 1;
        _hasMore = list.length >= _pageSize;
      } else if (!messageService.supported) {
        _unsupported = true;
      } else if (_items.isEmpty) {
        _error = AppStrings.errorGeneric;
      }
    });
  }

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final next = await apiService.getMessages(page: _page + 1);
      if (!mounted) return;
      final known = {for (final m in _items) m.id};
      setState(() {
        _page++;
        _items = [..._items, ...next.where((m) => !known.contains(m.id))];
        _hasMore = next.length >= _pageSize;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _open(PersonnelMessage m) async {
    if (!m.isRead) {
      final now = DateTime.now();
      setState(() =>
          _items = [for (final x in _items) x.id == m.id ? x.asRead(now) : x]);
      // Sunucuya bildirim arka planda; başarısızsa kuyruğa alınır
      messageService.markRead(m);
    }
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => MessageDetailScreen(message: m)));
  }

  @override
  Widget build(BuildContext context) {
    return ScreenGuard(
      screenKey: ScreenKey.messages,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PdksToolbar(title: AppStrings.titleMessages),
        body: SafeArea(child: _body()),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_unsupported) return EmptyState(message: AppStrings.msgNotSupported);
    if (_error != null) return ErrorState(message: _error!, onRetry: _load);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: _items.isEmpty
          ? ListView(children: [
              SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.6,
                  child: EmptyState(message: AppStrings.msgEmpty))
            ])
          : ListView.builder(
              padding: const EdgeInsets.all(AppDimens.spacingMd),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, i) {
                if (i >= _items.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: AppDimens.spacingXs),
                    child: TextButton(
                        onPressed: _loadingMore ? null : _more,
                        child: Text(AppStrings.msgLoadMore)),
                  );
                }
                final m = _items[i];
                return MessageTile(
                    title: m.title,
                    preview: m.body,
                    date: formatMessageDate(m.createdAt),
                    unread: !m.isRead,
                    important: m.isHigh,
                    onTap: () => _open(m));
              },
            ),
    );
  }
}

/// Mesaj listesi satırı (personel ve patron listelerinde ortak)
class MessageTile extends StatelessWidget {
  final String title;
  final String preview;
  final String date;
  final String? trailing;
  final bool unread;
  final bool important;
  final VoidCallback onTap;
  const MessageTile(
      {super.key,
      required this.title,
      required this.preview,
      required this.date,
      required this.onTap,
      this.trailing,
      this.unread = false,
      this.important = false});

  @override
  Widget build(BuildContext context) {
    return PdksCard(
      margin: const EdgeInsets.only(bottom: AppDimens.spacingSm),
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 6, right: AppDimens.spacingSm),
          child: Icon(Icons.circle,
              size: 10, color: unread ? AppColors.primary : Colors.transparent),
        ),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: AppDimens.textBody,
                    fontWeight: unread ? FontWeight.bold : FontWeight.w600,
                    color: AppColors.textPrimary)),
            if (preview.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(preview.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      height: 1.3,
                      color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 6),
            Wrap(
                spacing: AppDimens.spacingSm,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (important) const ImportantTag(),
                  Text(date,
                      style: TextStyle(
                          fontSize: AppDimens.textCaption,
                          color: AppColors.textHint)),
                  if (trailing != null)
                    Text(trailing!,
                        style: TextStyle(
                            fontSize: AppDimens.textCaption,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary)),
                ]),
          ]),
        ),
        Icon(Icons.chevron_right, color: AppColors.textHint),
      ]),
    );
  }
}

class ImportantTag extends StatelessWidget {
  const ImportantTag({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
            color: AppColors.statusBg(AppColors.statusDanger),
            borderRadius: BorderRadius.circular(10)),
        child: Text(AppStrings.msgImportant,
            style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.statusDanger)),
      );
}

/// Personel: tek mesajın tam metni
class MessageDetailScreen extends StatelessWidget {
  final PersonnelMessage message;
  const MessageDetailScreen({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final m = message;
    return ScreenGuard(
      screenKey: ScreenKey.messages,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PdksToolbar(title: AppStrings.titleMessages),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppDimens.spacingMd),
            children: [
              PdksCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (m.isHigh) ...[
                        const ImportantTag(),
                        const SizedBox(height: AppDimens.spacingSm),
                      ],
                      SelectableText(m.title,
                          style: TextStyle(
                              fontSize: AppDimens.textSubtitle,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text(formatMessageDate(m.createdAt),
                          style: TextStyle(
                              fontSize: AppDimens.textCaption,
                              color: AppColors.textHint)),
                      Divider(
                          height: AppDimens.spacingLg,
                          color: AppColors.divider),
                      SelectableText(m.body,
                          style: TextStyle(
                              fontSize: AppDimens.textBody,
                              height: 1.45,
                              color: AppColors.textPrimary)),
                      if (m.expiresAt != null) ...[
                        const SizedBox(height: AppDimens.spacingMd),
                        Text(
                            AppStrings.msgExpires(
                                formatMessageDate(m.expiresAt)),
                            style: TextStyle(
                                fontSize: AppDimens.textCaption,
                                color: AppColors.textSecondary)),
                      ],
                    ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
