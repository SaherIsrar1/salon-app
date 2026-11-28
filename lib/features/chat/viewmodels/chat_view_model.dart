import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../models/chat_message.dart';

/// Chat between a customer (or staff member) and the salon owner.
///  - A customer has exactly one conversation (their own).
///  - The owner has an inbox of conversations and opens one at a time.
/// New messages, "seen" ticks and deletions arrive live through Supabase Realtime and are applied
/// to the list one by one, so the chat never reloads everything (that was the lag).
class ChatViewModel extends ChangeNotifier {
  static const _pageSize = 60;

  List<ChatMessage> _messages = [];
  List<Conversation> _inbox = [];
  bool _isLoading = false;
  String? _error;
  String? _userId;
  bool _isOwner = false;
  String? _openCustomerId;
  RealtimeChannel? _chatChannel;
  RealtimeChannel? _inboxChannel;
  String _partnerName = '';
  bool _partnerIsStaff = false;
  bool _hasMore = false;
  bool _loadingOlder = false;
  DateTime? _clearedAt;
  ChatMessage? _replyingTo;
  Timer? _readTimer;
  Timer? _inboxTimer;
  int _revision = 0;
  int _customerUnread = 0;

  /// Goes up on every change of the message list (screens use it to rebuild only the list).
  int get revision => _revision;
  String get partnerName => _partnerName;
  bool get partnerIsStaff => _partnerIsStaff;
  List<ChatMessage> get messages => _messages;
  List<Conversation> get inbox => List.unmodifiable(_inbox);
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMore => _hasMore;
  ChatMessage? get replyingTo => _replyingTo;
  int get unreadTotal => _isOwner ? _inbox.fold(0, (sum, c) => sum + c.unread) : _customerUnread;

  void _changed() {
    _revision++;
    notifyListeners();
  }

  // ------------------------------------------------------------------ unread badge + owner inbox

  Future<void> _loadCustomerUnread() async {
    if (_userId == null || _isOwner) return;
    try {
      final rows = await supabase.from('messages').select('id').eq('sender_role', 'owner').isFilter('read_at', null);
      _customerUnread = rows.length;
      notifyListeners();
    } catch (_) {/* the badge is a nicety; ignore errors */}
  }

  void bindUser(String? userId, {required bool isOwner}) {
    if (userId == _userId && isOwner == _isOwner) return;
    // Only close an open chat when somebody else (or nobody) was signed in before: the FIRST sign-in
    // must not close a chat the screen has just opened.
    final switchedAccount = _userId != null;
    _userId = userId;
    _isOwner = isOwner;
    Future.microtask(() {
      if (switchedAccount || userId == null) {
        close();
        _messages = [];
      }
      _inboxChannel?.unsubscribe();
      _inboxChannel = null;
      _inbox = [];
      _customerUnread = 0;
      notifyListeners();
      if (userId != null && !isOwner) {
        _loadCustomerUnread();
        _inboxChannel = supabase
            .channel('unread-$userId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'messages',
              filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'customer_id', value: userId),
              callback: (_) => _loadCustomerUnread(),
            )
            .subscribe();
      }
      if (userId != null && isOwner) {
        loadInbox();
        _inboxChannel = supabase
            .channel('inbox-$userId')
            .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'messages', callback: (_) => _loadInboxSoon())
            .subscribe();
      }
    });
  }

  /// Many events can arrive together: reload the inbox once, a moment later.
  void _loadInboxSoon() {
    _inboxTimer?.cancel();
    _inboxTimer = Timer(const Duration(milliseconds: 700), () => loadInbox(silent: true));
  }

  Future<void> loadInbox({bool silent = false}) async {
    if (!_isOwner) return;
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }
    try {
      final rows = await supabase.rpc('owner_conversations') as List;
      _inbox = rows.map((r) => Conversation.fromMap(r as Map<String, dynamic>)).toList();
      _error = null;
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  // ------------------------------------------------------------------ one conversation

  /// Opens a conversation. A customer opens their own (no id needed); the owner passes the id.
  Future<void> open({String? customerId}) async {
    final id = _isOwner ? customerId : _userId;
    if (id == null) return;
    close();
    _openCustomerId = id;
    _isLoading = true;
    _error = null;
    _messages = [];
    _replyingTo = null;
    _clearedAt = null;
    _partnerName = _isOwner ? '' : 'Moments Salon';
    _partnerIsStaff = false;
    _changed();
    try {
      if (_isOwner) {
        try {
          final p = await supabase.from('profiles').select('full_name, role').eq('id', id).single();
          _partnerName = (p['full_name'] as String?) ?? 'Customer';
          _partnerIsStaff = p['role'] == 'staff';
        } catch (_) {
          _partnerName = 'Customer';
        }
      }
      final clear = await supabase.from('chat_clears').select('cleared_at').eq('user_id', _userId!).eq('customer_id', id).maybeSingle();
      if (clear != null) _clearedAt = DateTime.parse(clear['cleared_at'] as String);
      await _loadLatest(id);
      _chatChannel = supabase
          .channel('chat-$id')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'messages',
            filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'customer_id', value: id),
            callback: (p) => _onInsert(p.newRecord),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'messages',
            filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'customer_id', value: id),
            callback: (p) => _onUpdate(p.newRecord),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: 'messages',
            callback: (p) => _onDelete(p.oldRecord['id'] as String?),
          )
          .subscribe();
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    _changed();
  }

  /// Stops listening (called when the chat screen closes).
  void close() {
    final c = _chatChannel;
    _chatChannel = null;
    _openCustomerId = null;
    _readTimer?.cancel();
    if (c != null) supabase.removeChannel(c);
  }

  Future<List<ChatMessage>> _fetch(String id, {DateTime? before}) async {
    var q = supabase.from('messages').select().eq('customer_id', id);
    if (_clearedAt != null) q = q.gt('created_at', _clearedAt!.toIso8601String());
    if (before != null) q = q.lt('created_at', before.toUtc().toIso8601String());
    // postgrest sorts DESCENDING unless told otherwise: newest first, then we flip the page.
    final rows = await q.order('created_at', ascending: false).limit(_pageSize);
    _hasMore = rows.length == _pageSize;
    return rows.map(ChatMessage.fromMap).toList().reversed.toList();
  }

  Future<void> _loadLatest(String id) async {
    _messages = await _fetch(id);
    _scheduleRead();
  }

  /// Called when the user scrolls to the top: shows older messages.
  Future<void> loadOlder() async {
    final id = _openCustomerId;
    if (id == null || !_hasMore || _loadingOlder || _messages.isEmpty) return;
    _loadingOlder = true;
    try {
      final older = await _fetch(id, before: _messages.first.sentAt);
      _messages = [...older, ..._messages];
      _changed();
    } catch (_) {/* try again on the next scroll */}
    _loadingOlder = false;
  }

  // ---- live events ----

  bool _contains(String id) => _messages.any((m) => m.id == id);

  void _onInsert(Map<String, dynamic> row) {
    if (row['id'] == null || _contains(row['id'] as String)) return;
    final m = ChatMessage.fromMap(row);
    if (_clearedAt != null && !m.sentAt.isAfter(_clearedAt!.toLocal())) return;
    _messages = [..._messages, m];
    _changed();
    if (m.fromOwner != _isOwner) _scheduleRead(); // a message from the other person: mark it seen
  }

  void _onUpdate(Map<String, dynamic> row) {
    final id = row['id'] as String?;
    if (id == null) return;
    final i = _messages.indexWhere((m) => m.id == id);
    if (i < 0) return;
    final updated = ChatMessage.fromMap(row);
    if (updated.readAt == _messages[i].readAt) return; // nothing visible changed
    final copy = [..._messages];
    copy[i] = updated;
    _messages = copy;
    _changed();
  }

  void _onDelete(String? id) {
    if (id == null || !_contains(id)) return;
    _messages = _messages.where((m) => m.id != id).toList();
    _changed();
  }

  /// Marks the other person's messages as seen, once, shortly after they arrive.
  void _scheduleRead() {
    _readTimer?.cancel();
    _readTimer = Timer(const Duration(milliseconds: 500), () async {
      final id = _openCustomerId;
      if (id == null) return;
      try {
        await supabase.rpc('mark_messages_read', params: {'p_customer': _isOwner ? id : null});
        if (_isOwner) {
          _loadInboxSoon();
        } else {
          _loadCustomerUnread();
        }
      } catch (_) {}
    });
  }

  // ------------------------------------------------------------------ sending

  void setReply(ChatMessage? m) {
    _replyingTo = m;
    notifyListeners();
  }

  Map<String, dynamic> _base() => {
        'customer_id': _openCustomerId,
        'sender_id': _userId,
        'sender_role': _isOwner ? 'owner' : 'customer',
        if (_replyingTo != null) ...{
          'reply_to': _replyingTo!.id,
          'reply_preview': _replyingTo!.previewText,
          'reply_role': _replyingTo!.fromOwner ? 'owner' : 'customer',
        },
      };

  Future<String?> _insert(Map<String, dynamic> extra) async {
    final id = _openCustomerId;
    if (id == null || _userId == null) return 'The chat is not ready yet. Please close it and open it again.';
    try {
      final row = await supabase.from('messages').insert({..._base(), ...extra}).select().single();
      _replyingTo = null;
      _onInsert(row); // show it at once; the live event for the same message is ignored
      notifyListeners();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Returns an error message, or null when the message was sent.
  Future<String?> send(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;
    return _insert({'body': clean});
  }

  /// Uploads a recorded voice note and sends it. Returns an error message or null.
  Future<String?> sendVoice(Uint8List bytes, int seconds) async {
    final id = _openCustomerId;
    if (id == null || _userId == null) return 'The chat is not ready yet. Please close it and open it again.';
    try {
      final path = '$id/${DateTime.now().millisecondsSinceEpoch}.m4a';
      await supabase.storage.from('chat-audio').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'audio/mp4'));
      return await _insert({'body': '', 'audio_path': path, 'audio_seconds': seconds.clamp(1, 300)});
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Deletes one of MY messages for both people. Returns an error message or null.
  Future<String?> deleteMessage(ChatMessage m) async {
    try {
      final gone = await supabase.from('messages').delete().eq('id', m.id).select('id');
      if (gone.isEmpty) return 'You can only delete your own messages.';
      _onDelete(m.id);
      if (_isOwner) _loadInboxSoon();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// "Clear chat": hides the messages that exist now, for me only (the other person keeps them).
  Future<String?> clearChat() async {
    final id = _openCustomerId;
    if (id == null) return 'The chat is not ready yet.';
    try {
      await supabase.rpc('clear_chat', params: {'p_customer': _isOwner ? id : null});
      _clearedAt = DateTime.now().toUtc();
      _messages = [];
      _hasMore = false;
      _replyingTo = null;
      _changed();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// A short-lived link to play a voice note (the bucket is private).
  Future<String> audioUrl(String path) => supabase.storage.from('chat-audio').createSignedUrl(path, 3600);

  @override
  void dispose() {
    close();
    _inboxTimer?.cancel();
    _inboxChannel?.unsubscribe();
    super.dispose();
  }
}
