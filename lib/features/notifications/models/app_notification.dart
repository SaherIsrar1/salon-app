import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// One item in the notifications list (a row of the `notifications` table).
class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isUnread;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isUnread,
  });

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as String,
        type: m['type'] as String,
        title: m['title'] as String,
        body: (m['body'] as String?) ?? '',
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
        isUnread: !(m['is_read'] as bool),
      );

  IconData get icon {
    if (type == 'message') return Icons.chat_bubble_outline;
    if (type == 'appointment_reminder') return Icons.alarm;
    if (type == 'review_reply') return Icons.reply;
    if (type.contains('confirmed')) return Icons.check_circle_outline;
    if (type.contains('rejected') || type.contains('cancel')) return Icons.info_outline;
    if (type.contains('request')) return Icons.schedule;
    if (type.contains('completed')) return Icons.star_outline;
    return Icons.notifications_none;
  }

  Color get color {
    if (type.contains('confirmed') || type.contains('completed')) return AppColors.success;
    if (type.contains('rejected') || type.contains('cancel')) return AppColors.danger;
    if (type.contains('request')) return AppColors.warning;
    return AppColors.rose;
  }

  /// "2 h ago", "Yesterday", "3 Dec"
  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return DateFormat('d MMM').format(createdAt);
  }
}
