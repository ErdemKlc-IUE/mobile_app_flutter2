import 'package:flutter/material.dart';

import '../../constants/app_strings.dart';
import '../../constants/app_theme.dart';
import '../../main.dart';
import '../../models/mobile_message.dart';
import '../../services/api_errors.dart';
import '../../widgets/common_widgets.dart';
import '../personel/messages_screen.dart';
import 'message_compose_screen.dart';

/// Patron: gönderilen mesajlar ve okunma durumu
class SentMessagesScreen extends StatefulWidget {
  const SentMessagesScreen({super.key});

  @override
  State<SentMessagesScreen> createState() => _SentMessagesScreenState();
}

class _SentMessagesScreenState extends State<SentMessagesScreen> {
  static const _pageSize = 50;
  List<SentMessage> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _unsupported = false;
  int _page = 1;
  String? _error;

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
    try {
      final list = await apiService.getSentMessages();
      if (!mounted) return;
      setState(() {
        _items = list;
        _page = 1;
        _hasMore = list.length >= _pageSize;
      });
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

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final next = await apiService.getSentMessages(page: _page + 1);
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

  Future<void> _compose() async {
    final sent = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => const MessageComposeScreen()));
    if (sent == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleSendMessage),
      floatingActionButton: _unsupported || _loading
          ? null
          : FloatingActionButton.extended(
              onPressed: _compose,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnPrimary,
              icon: const Icon(Icons.edit_outlined),
              label: Text(AppStrings.btnNewMessage),
            ),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_unsupported) return EmptyState(message: AppStrings.msgNotSupported);
    if (_error != null && _items.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: _items.isEmpty
          ? ListView(children: [
              SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.6,
                  child: EmptyState(message: AppStrings.msgSentEmpty))
            ])
          : ListView.builder(
              // Alttaki düğme son satırı kapatmasın
              padding: const EdgeInsets.fromLTRB(AppDimens.spacingMd,
                  AppDimens.spacingMd, AppDimens.spacingMd, 88),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, i) {
                if (i >= _items.length) {
                  return TextButton(
                      onPressed: _loadingMore ? null : _more,
                      child: Text(AppStrings.msgLoadMore));
                }
                final m = _items[i];
                return MessageTile(
                  title: m.title,
                  preview: m.fromPanel ? AppStrings.msgFromPanel : '',
                  date: formatMessageDate(m.createdAt),
                  trailing: AppStrings.msgReadOf(m.readCount, m.recipientCount),
                  important: m.isHigh,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => SentMessageDetailScreen(id: m.id))),
                );
              },
            ),
    );
  }
}

enum _ReadFilter { all, read, unread }

/// Patron: gönderilen mesajın metni ve kimlerin okuduğu
class SentMessageDetailScreen extends StatefulWidget {
  final int id;
  const SentMessageDetailScreen({super.key, required this.id});

  @override
  State<SentMessageDetailScreen> createState() =>
      _SentMessageDetailScreenState();
}

class _SentMessageDetailScreenState extends State<SentMessageDetailScreen> {
  SentMessageDetail? _detail;
  String? _error;
  _ReadFilter _filter = _ReadFilter.all;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await apiService.getSentMessage(widget.id);
      if (mounted) setState(() => _detail = d);
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PdksToolbar(title: AppStrings.titleMessageDetail),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    final d = _detail;
    if (d == null) {
      return _error != null
          ? ErrorState(message: _error!, onRetry: _load)
          : const Center(
              child: CircularProgressIndicator(color: AppColors.primary));
    }
    final m = d.message;
    final people = d.recipients.where((r) => switch (_filter) {
          _ReadFilter.all => true,
          _ReadFilter.read => r.isRead,
          _ReadFilter.unread => !r.isRead,
        });
    final total = d.recipients.length;
    final read = d.readCount;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(AppDimens.spacingMd),
        children: [
          PdksCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
              if (m.body.trim().isNotEmpty) ...[
                Divider(height: AppDimens.spacingLg, color: AppColors.divider),
                SelectableText(m.body,
                    style: TextStyle(
                        fontSize: AppDimens.textBody,
                        height: 1.45,
                        color: AppColors.textPrimary)),
              ],
              const SizedBox(height: AppDimens.spacingMd),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : read / total,
                  minHeight: 6,
                  color: AppColors.statusSuccess,
                  backgroundColor: AppColors.inputFill,
                ),
              ),
              const SizedBox(height: 6),
              Text(AppStrings.msgReadOf(read, total),
                  style: TextStyle(
                      fontSize: AppDimens.textCaption,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary)),
            ]),
          ),
          const SizedBox(height: AppDimens.spacingSm),
          Wrap(spacing: 8, children: [
            _chip(_ReadFilter.all, '${AppStrings.msgFilterAll} ($total)'),
            _chip(_ReadFilter.read, '${AppStrings.msgFilterRead} ($read)'),
            _chip(_ReadFilter.unread,
                '${AppStrings.msgFilterUnread} (${total - read})'),
          ]),
          const SizedBox(height: AppDimens.spacingXs),
          if (people.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppDimens.spacingLg),
              child: EmptyState(message: AppStrings.noRecords),
            )
          else
            PdksCard(
              padding:
                  const EdgeInsets.symmetric(vertical: AppDimens.spacingXs),
              child: Column(children: [
                for (final r in people)
                  ListTile(
                    dense: true,
                    leading: Icon(
                        r.isRead
                            ? Icons.done_all
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color: r.isRead
                            ? AppColors.statusSuccess
                            : AppColors.statusNeutral),
                    title: Text(r.name.isEmpty ? '#${r.personnelId}' : r.name,
                        style: TextStyle(
                            fontSize: AppDimens.textBody,
                            color: AppColors.textPrimary)),
                    subtitle: Text(
                        r.isRead
                            ? AppStrings.msgReadAt(formatMessageDate(r.readAt))
                            : AppStrings.msgNotRead,
                        style: TextStyle(
                            fontSize: AppDimens.textCaption,
                            color: AppColors.textSecondary)),
                  ),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _chip(_ReadFilter f, String label) => ChoiceChip(
        label: Text(label),
        selected: _filter == f,
        selectedColor: AppColors.primaryVeryLight,
        onSelected: (_) => setState(() => _filter = f),
      );
}
