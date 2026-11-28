import 'package:intl/intl.dart';

/// One chat message (a row of the `messages` table).
class ChatMessage {
  final String id;
  final String text;
  final DateTime sentAt;
  final bool fromOwner;
  final String? audioPath; // set for voice notes (private bucket `chat-audio`)
  final int audioSeconds;
  final DateTime? readAt; // set when the other person has opened the chat ("seen")
  final String? replyToId; // the message this one answers
  final String? replyPreview;
  final bool replyFromOwner;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.sentAt,
    required this.fromOwner,
    this.audioPath,
    this.audioSeconds = 0,
    this.readAt,
    this.replyToId,
    this.replyPreview,
    this.replyFromOwner = false,
  });

  bool get isVoice => audioPath != null;
  bool get isSeen => readAt != null;
  bool get isReply => replyToId != null && (replyPreview ?? '').isNotEmpty;

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        id: m['id'] as String,
        text: (m['body'] as String?) ?? '',
        sentAt: DateTime.parse(m['created_at'] as String).toLocal(),
        fromOwner: m['sender_role'] == 'owner',
        audioPath: m['audio_path'] as String?,
        audioSeconds: (m['audio_seconds'] as num?)?.toInt() ?? 0,
        readAt: m['read_at'] == null ? null : DateTime.parse(m['read_at'] as String).toLocal(),
        replyToId: m['reply_to'] as String?,
        replyPreview: m['reply_preview'] as String?,
        replyFromOwner: m['reply_role'] == 'owner',
      );

  /// What to show when this message is quoted in a reply.
  String get previewText => isVoice ? 'Voice message' : (text.length > 80 ? '${text.substring(0, 80)}…' : text);

  String get time => DateFormat('hh:mm a').format(sentAt);
}

/// One line of the owner's inbox: a customer and their latest message.
class Conversation {
  final String customerId;
  final String customerName;
  final String lastMessage;
  final DateTime lastAt;
  final int unread;
  final bool isStaff;

  const Conversation({
    this.isStaff = false,
    required this.customerId,
    required this.customerName,
    required this.lastMessage,
    required this.lastAt,
    required this.unread,
  });

  factory Conversation.fromMap(Map<String, dynamic> m) => Conversation(
        customerId: m['customer_id'] as String,
        customerName: (m['customer_name'] as String?) ?? '',
        lastMessage: (m['last_body'] as String?) ?? '',
        lastAt: DateTime.parse(m['last_at'] as String).toLocal(),
        unread: (m['unread_count'] as num?)?.toInt() ?? 0,
        isStaff: (m['is_staff'] as bool?) ?? false,
      );

  String get time {
    final now = DateTime.now();
    final sameDay = now.year == lastAt.year && now.month == lastAt.month && now.day == lastAt.day;
    return sameDay ? DateFormat('hh:mm a').format(lastAt) : DateFormat('d MMM').format(lastAt);
  }
}
