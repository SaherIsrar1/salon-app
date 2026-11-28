import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../models/chat_message.dart';

/// Chat between a customer and the salon owner.
///  - A customer has exactly one conversation (their own).
///  - The owner has an inbox of conversations and opens one at a time.
/// New messages appear live through Supabase Realtime.
class ChatViewModel extends ChangeNotifier {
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

  /// Who you are talking to: the salon (for a customer) or the customer's name (for the owner).
  String get partnerName => _partnerName;
  bool _partnerIsStaff = false;

  /// The owner is chatting with a staff member (not a customer).
  bool get partnerIsStaff => _partnerIsStaff;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  List<Conversation> get inbox => List.unmodifiable(_inbox);
  bool get isLoading => _isLoading;
  String? get error => _error;
  int _customerUnread = 0;

  /// Unread messages for the badge on the chat icon: the owner counts all customers,
  /// a customer counts the salon's replies.
  int get unreadTotal => _isOwner ? _inbox.fold(0, (sum, c) => sum + c.unread) : _customerUnread;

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
    // True when somebody else (or nobody) was signed in before. Only then must an open
    // conversation be closed. The FIRST sign-in must not close a chat the screen has just opened:
    // this view model is created the moment the chat screen asks for it.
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
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'messages',
              callback: (_) => loadInbox(silent: true),
            )
            .subscribe();
      }
    });
  }

  // ---- owner inbox ----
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

  // ---- one conversation ----

  /// Opens a conversation. A customer opens their own (no id needed);
  /// the owner passes the customer's id.
  Future<void> open({String? customerId}) async {
    final id = _isOwner ? customerId : _userId;
    if (id == null) return;
    close();
    _openCustomerId = id;
    _isLoading = true;
    _error = null;
    _partnerName = _isOwner ? '' : 'Moments Salon';
    _partnerIsStaff = false;
    notifyListeners();
    if (_isOwner) {
      try {
        final p = await supabase.from('profiles').select('full_name, role').eq('id', id).single();
        _partnerName = (p['full_name'] as String?) ?? 'Customer';
        _partnerIsStaff = p['role'] == 'staff';
      } catch (_) {
        _partnerName = 'Customer';
      }
    }
    await _loadMessages();
    _chatChannel = supabase
        .channel('chat-$id')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'customer_id', value: id),
          callback: (_) => _loadMessages(),
        )
        // The other person deleted a message: refresh (delete events carry no customer filter).
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'messages',
          callback: (_) => _loadMessages(),
        )
        .subscribe();
  }

  /// Stops listening (called when the chat screen closes).
  void close() {
    final c = _chatChannel;
    _chatChannel = null;
    _openCustomerId = null;
    if (c != null) supabase.removeChannel(c);
  }

  Future<void> _loadMessages() async {
    final id = _openCustomerId;
    if (id == null) return;
    try {
      final rows = await supabase.from('messages').select().eq('customer_id', id).order('created_at', ascending: true);
      _messages = rows.map(ChatMessage.fromMap).toList();
      _error = null;
      await supabase.rpc('mark_messages_read', params: {'p_customer': _isOwner ? id : null});
      if (_isOwner) {
        loadInbox(silent: true);
      } else {
        _loadCustomerUnread();
      }
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Returns an error message, or null when the message was sent.
  Future<String?> send(String text) async {
    final clean = text.trim();
    final id = _openCustomerId;
    if (clean.isEmpty) return null;
    // Never swallow a message silently: tell the user if the conversation is not ready.
    if (id == null || _userId == null) return 'The chat is not ready yet. Please close it and open it again.';
    try {
      await supabase.from('messages').insert({
        'customer_id': id,
        'sender_id': _userId,
        'sender_role': _isOwner ? 'owner' : 'customer',
        'body': clean,
      });
      await _loadMessages();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Uploads a recorded voice note and sends it. Returns an error message or null.
  Future<String?> sendVoice(Uint8List bytes, int seconds) async {
    final id = _openCustomerId;
    if (id == null || _userId == null) return 'The chat is not ready yet. Please close it and open it again.';
    try {
      final path = '$id/${DateTime.now().millisecondsSinceEpoch}.m4a';
      await supabase.storage.from('chat-audio').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'audio/mp4'),
          );
      await supabase.from('messages').insert({
        'customer_id': id,
        'sender_id': _userId,
        'sender_role': _isOwner ? 'owner' : 'customer',
        'body': '',
        'audio_path': path,
        'audio_seconds': seconds.clamp(1, 300),
      });
      await _loadMessages();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Deletes one of MY messages for both people. Returns an error message or null.
  Future<String?> deleteMessage(ChatMessage m) async {
    try {
      final gone = await supabase.from('messages').delete().eq('id', m.id).select('id');
      if (gone.isEmpty) return 'You can only delete your own messages.';
      _messages = _messages.where((x) => x.id != m.id).toList();
      notifyListeners();
      if (_isOwner) {
        loadInbox(silent: true);
      }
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
    _inboxChannel?.unsubscribe();
    super.dispose();
  }
}
