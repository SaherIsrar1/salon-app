import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../models/app_notification.dart';

/// The notification list. A database trigger creates them (booking decisions, new messages...)
/// and Realtime delivers them while the app is open.
/// (Android push notifications for when the app is closed are a later phase.)
class NotificationsViewModel extends ChangeNotifier {
  List<AppNotification> _items = [];
  bool _isLoading = false;
  String? _error;
  String? _userId;
  RealtimeChannel? _channel;

  List<AppNotification> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unreadCount => _items.where((n) => n.isUnread).length;

  void bindUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    Future.microtask(() {
      final c = _channel;
      _channel = null;
      if (c != null) supabase.removeChannel(c);
      _items = [];
      notifyListeners();
      if (userId == null) return;
      load();
      _channel = supabase
          .channel('notifications-$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notifications',
            filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
            callback: (_) => load(silent: true),
          )
          .subscribe();
    });
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }
    try {
      final rows = await supabase.from('notifications').select().order('created_at', ascending: false).limit(50);
      _items = rows.map(AppNotification.fromMap).toList();
      _error = null;
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Marks everything as read (called when the notifications screen opens).
  Future<void> markAllRead() async {
    if (unreadCount == 0) return;
    try {
      await supabase.from('notifications').update({'is_read': true}).eq('is_read', false);
      await load(silent: true);
    } catch (_) {/* not important enough to bother the user */}
  }

  @override
  void dispose() {
    final c = _channel;
    if (c != null) supabase.removeChannel(c);
    super.dispose();
  }
}
