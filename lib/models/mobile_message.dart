// Yönetici mesajları (v1.7): personele gelen mesaj, patronun gönderdiği
// mesaj ve alıcı seçimi modelleri. Tarihler sunucudan ISO 8601 UTC gelir.

DateTime? _date(dynamic v) {
  if (v == null) return null;
  final d = DateTime.tryParse(v.toString());
  return d?.toLocal();
}

int _int(dynamic v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

String _str(dynamic v) => v?.toString() ?? '';

List<Map<String, dynamic>> _maps(dynamic v) => v is List
    ? [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e)
      ]
    : const [];

class MessagePriority {
  static const normal = 'normal';
  static const high = 'high';
}

/// Personele gelen yönetici mesajı
class PersonnelMessage {
  final int id;
  final String title;
  final String body;
  final String category;
  final String priority;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? readAt;

  const PersonnelMessage({
    required this.id,
    required this.title,
    this.body = '',
    this.category = '',
    this.priority = MessagePriority.normal,
    this.createdAt,
    this.expiresAt,
    this.readAt,
  });

  bool get isRead => readAt != null;
  bool get isHigh => priority == MessagePriority.high;

  PersonnelMessage asRead(DateTime at) => PersonnelMessage(
      id: id,
      title: title,
      body: body,
      category: category,
      priority: priority,
      createdAt: createdAt,
      expiresAt: expiresAt,
      readAt: readAt ?? at);

  factory PersonnelMessage.fromJson(Map<String, dynamic> j) => PersonnelMessage(
        id: _int(j['id']),
        title: _str(j['title']),
        body: _str(j['body']),
        category: _str(j['category']),
        priority: _str(j['priority']) == MessagePriority.high
            ? MessagePriority.high
            : MessagePriority.normal,
        createdAt: _date(j['created_at']),
        expiresAt: _date(j['expires_at']),
        readAt: _date(j['read_at']),
      );

  static List<PersonnelMessage> listFromJson(dynamic data) => [
        for (final m in _maps(data)) PersonnelMessage.fromJson(m)
      ].where((m) => m.id > 0).toList();
}

/// Patronun gönderdiği mesaj (liste satırı)
class SentMessage {
  final int id;
  final String title;
  final String body;
  final String priority;
  final String senderType;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final int recipientCount;
  final int readCount;

  const SentMessage({
    required this.id,
    required this.title,
    this.body = '',
    this.priority = MessagePriority.normal,
    this.senderType = '',
    this.createdAt,
    this.expiresAt,
    this.recipientCount = 0,
    this.readCount = 0,
  });

  bool get isHigh => priority == MessagePriority.high;

  /// Web panelinden gönderildiyse true (uygulamadan gönderilenler "patron")
  bool get fromPanel => senderType.isNotEmpty && senderType != 'patron';

  factory SentMessage.fromJson(Map<String, dynamic> j) => SentMessage(
        id: _int(j['id']),
        title: _str(j['title']),
        body: _str(j['body']),
        priority: _str(j['priority']),
        senderType: _str(j['sender_type']),
        createdAt: _date(j['created_at']),
        expiresAt: _date(j['expires_at']),
        recipientCount: _int(j['recipient_count']),
        readCount: _int(j['read_count']),
      );

  static List<SentMessage> listFromJson(dynamic data) =>
      [for (final m in _maps(data)) SentMessage.fromJson(m)];
}

class MessageRecipient {
  final int personnelId;
  final String name;
  final DateTime? readAt;
  const MessageRecipient(
      {required this.personnelId, required this.name, this.readAt});

  bool get isRead => readAt != null;

  factory MessageRecipient.fromJson(Map<String, dynamic> j) => MessageRecipient(
        personnelId: _int(j['personnel_id']),
        name: _str(j['personnel_name']).trim(),
        readAt: _date(j['read_at']),
      );
}

/// Gönderilen mesajın ayrıntısı: mesaj ve alıcıların okuma durumu
class SentMessageDetail {
  final SentMessage message;
  final List<MessageRecipient> recipients;
  const SentMessageDetail({required this.message, required this.recipients});

  int get readCount => recipients.where((r) => r.isRead).length;

  factory SentMessageDetail.fromJson(Map<String, dynamic> j) {
    final recipients = [
      for (final r in _maps(j['recipients'])) MessageRecipient.fromJson(r)
    ];
    final m = j['message'];
    final base =
        SentMessage.fromJson(m is Map ? Map<String, dynamic>.from(m) : {});
    return SentMessageDetail(
      message: SentMessage(
          id: base.id,
          title: base.title,
          body: base.body,
          priority: base.priority,
          senderType: base.senderType,
          createdAt: base.createdAt,
          expiresAt: base.expiresAt,
          recipientCount: recipients.length,
          readCount: recipients.where((r) => r.isRead).length),
      recipients: recipients,
    );
  }
}

class MessageTemplate {
  final String title;
  final String body;
  const MessageTemplate({required this.title, required this.body});

  static List<MessageTemplate> listFromJson(dynamic data) => [
        for (final m in _maps(data))
          MessageTemplate(title: _str(m['title']), body: _str(m['body']))
      ].where((t) => t.title.trim().isNotEmpty).toList();
}

/// Mesajın (ve v1.8'de anketin) kime gideceği
class Audience {
  final bool all;
  final Set<int> departmentIds;
  final Set<int> personnelIds;
  const Audience(
      {this.all = false,
      this.departmentIds = const {},
      this.personnelIds = const {}});

  static const everyone = Audience(all: true);

  bool get isEmpty => !all && departmentIds.isEmpty && personnelIds.isEmpty;

  Map<String, dynamic> toJson() => {
        'all': all,
        if (!all && departmentIds.isNotEmpty)
          'department_ids': departmentIds.toList()..sort(),
        if (!all && personnelIds.isNotEmpty)
          'personnel_ids': personnelIds.toList()..sort(),
      };
}

/// Sunucunun önizleme / gönderim yanıtı
class AudienceCount {
  final int recipientCount;
  final int noPushCount;
  const AudienceCount({this.recipientCount = 0, this.noPushCount = 0});

  factory AudienceCount.fromJson(Map<String, dynamic> j) => AudienceCount(
      recipientCount: _int(j['recipient_count']),
      noPushCount: _int(j['no_push_count']));
}
