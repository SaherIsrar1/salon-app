import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/logo_mark.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../salon_settings/viewmodels/salon_settings_view_model.dart';
import '../models/chat_message.dart';
import '../viewmodels/chat_view_model.dart';
import '../widgets/voice_player.dart';

/// Private chat between a customer (or staff member) and the salon owner.
/// The same screen serves both: [customerId] is given only when the OWNER opens a conversation.
class ChatScreen extends StatefulWidget {
  final String? customerId;
  const ChatScreen({super.key, this.customerId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatViewModel _chat;

  @override
  void initState() {
    super.initState();
    _chat = context.read<ChatViewModel>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _chat.open(customerId: widget.customerId));
  }

  @override
  void dispose() {
    _chat.close(); // stop listening for live messages
    super.dispose();
  }

  Future<void> _clear() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear this chat?'),
        content: const Text('The messages disappear from YOUR phone only. The other person still has them.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Clear chat'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final error = await _chat.clearChat();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Chat cleared')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final auth = context.read<AuthViewModel>();
    final isOwner = auth.isOwner;
    // Only the header listens to the name; the message list and the input bar do not rebuild with it.
    final name = context.select<ChatViewModel, String>((c) => c.partnerName);
    final partnerIsStaff = context.select<ChatViewModel, bool>((c) => c.partnerIsStaff);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: Row(
          children: [
            if (isOwner) InitialsAvatar(name: name.isEmpty ? '?' : name, size: 40, filled: true) else const LogoMark(size: 44),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.isEmpty ? '…' : name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                Text(
                  isOwner ? (partnerIsStaff ? 'Staff' : 'Customer') : 'Salon owner',
                  style: text.labelSmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (!isOwner && !auth.isStaff)
            IconButton(
              tooltip: 'Call the salon',
              icon: const Icon(Icons.call_outlined, color: AppColors.deepRose),
              onPressed: () => callSalon(context, context.read<SalonSettingsViewModel>().settings.phone),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.charcoal),
            onSelected: (v) {
              if (v == 'clear') _clear();
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'clear', child: Text('Clear chat'))],
          ),
        ],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
      ),
      body: const Column(
        children: [
          Expanded(child: _MessageList()),
          _ReplyBar(),
          _InputBar(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- message list

class _MessageList extends StatelessWidget {
  const _MessageList();

  @override
  Widget build(BuildContext context) {
    context.select<ChatViewModel, int>((c) => c.revision); // rebuild only when the messages change
    final chat = context.read<ChatViewModel>();
    final isOwner = context.read<AuthViewModel>().isOwner;
    final messages = chat.messages;
    final text = Theme.of(context).textTheme;

    if (chat.isLoading && messages.isEmpty) return const Center(child: CircularProgressIndicator());
    if (messages.isEmpty) {
      return Center(child: Text(chat.error ?? 'No messages yet. Say hello!', style: text.bodyMedium?.copyWith(color: AppColors.muted)));
    }
    // reverse: true starts at the BOTTOM like WhatsApp: the newest message sits above the text box.
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.extentAfter < 400) chat.loadOlder(); // near the top: fetch older messages
        return false;
      },
      child: ListView.builder(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        itemCount: messages.length,
        findChildIndexCallback: (key) {
          if (key is ValueKey<String>) {
            final i = messages.indexWhere((m) => m.id == key.value);
            return i < 0 ? null : messages.length - 1 - i;
          }
          return null;
        },
        itemBuilder: (context, i) {
          final m = messages[messages.length - 1 - i];
          final mine = isOwner ? m.fromOwner : !m.fromOwner;
          return _SwipeToReply(
            key: ValueKey(m.id),
            onReply: () => chat.setReply(m),
            child: _Bubble(message: m, mine: mine, isOwner: isOwner),
          );
        },
      ),
    );
  }
}

/// Drag a message to the right to reply to it (like WhatsApp).
class _SwipeToReply extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;
  const _SwipeToReply({super.key, required this.child, required this.onReply});

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  double _dx = 0;
  bool _fired = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (d) {
        final v = (_dx + d.delta.dx).clamp(0.0, 70.0);
        if (v != _dx) setState(() => _dx = v);
        if (v >= 56 && !_fired) {
          _fired = true;
          HapticFeedback.lightImpact();
        }
      },
      onHorizontalDragEnd: (_) {
        if (_fired) widget.onReply();
        _fired = false;
        setState(() => _dx = 0);
      },
      onHorizontalDragCancel: () {
        _fired = false;
        setState(() => _dx = 0);
      },
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (_dx > 8) Opacity(opacity: (_dx / 56).clamp(0.0, 1.0), child: const Icon(Icons.reply, color: AppColors.muted)),
          Transform.translate(offset: Offset(_dx, 0), child: widget.child),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final bool isOwner;
  const _Bubble({required this.message, required this.mine, required this.isOwner});

  Future<void> _actions(BuildContext context) async {
    final chat = context.read<ChatViewModel>();
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.reply), title: const Text('Reply'), onTap: () => Navigator.pop(ctx, 'reply')),
            if (!message.isVoice && message.text.isNotEmpty)
              ListTile(leading: const Icon(Icons.copy_outlined), title: const Text('Copy'), onTap: () => Navigator.pop(ctx, 'copy')),
            if (mine)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text('Delete', style: TextStyle(color: AppColors.danger)),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case 'reply':
        chat.setReply(message);
      case 'copy':
        await Clipboard.setData(ClipboardData(text: message.text));
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied')));
      case 'delete':
        final yes = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete this message?'),
            content: const Text('It will be removed for both of you.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (yes != true) return;
        final error = await chat.deleteMessage(message);
        if (error != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final maxWidth = MediaQuery.of(context).size.width * 0.74;
    final fg = mine ? Colors.white : AppColors.charcoal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: GestureDetector(
          onLongPress: () => _actions(context),
          child: Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            decoration: BoxDecoration(
              color: mine ? AppColors.rose : AppColors.paleRose,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(mine ? 18 : 4),
                bottomRight: Radius.circular(mine ? 4 : 18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.isReply) _Quote(message: message, mine: mine, isOwner: isOwner),
                message.isVoice
                    ? VoicePlayer(message: message, mine: mine)
                    : Text(message.text, style: text.bodySmall?.copyWith(color: fg, height: 1.45)),
                const SizedBox(height: 3),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(message.time, style: text.labelSmall?.copyWith(color: mine ? Colors.white70 : AppColors.muted, fontSize: 10)),
                      if (mine) ...[
                        const SizedBox(width: 3),
                        // one tick = sent, two light-blue ticks = seen
                        Icon(
                          message.isSeen ? Icons.done_all : Icons.done,
                          size: 14,
                          color: message.isSeen ? const Color(0xFFBFE9FF) : Colors.white70,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The quoted message inside a reply.
class _Quote extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final bool isOwner;
  const _Quote({required this.message, required this.mine, required this.isOwner});

  @override
  Widget build(BuildContext context) {
    // Who wrote the quoted message, from MY point of view.
    final quotedMine = isOwner ? message.replyFromOwner : !message.replyFromOwner;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
      decoration: BoxDecoration(
        color: mine ? Colors.black.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: mine ? Colors.white : AppColors.rose, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(quotedMine ? 'You' : (isOwner ? 'Customer' : 'Salon'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: mine ? Colors.white : AppColors.deepRose)),
          Text(message.replyPreview ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: mine ? Colors.white70 : AppColors.muted)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- reply bar + input

class _ReplyBar extends StatelessWidget {
  const _ReplyBar();

  @override
  Widget build(BuildContext context) {
    final r = context.select<ChatViewModel, ChatMessage?>((c) => c.replyingTo);
    if (r == null) return const SizedBox.shrink();
    final isOwner = context.read<AuthViewModel>().isOwner;
    final mine = isOwner ? r.fromOwner : !r.fromOwner;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: const BoxDecoration(color: AppColors.paleRose, border: Border(top: BorderSide(color: AppColors.border))),
      child: Row(
        children: [
          Container(width: 3, height: 36, color: AppColors.rose),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Replying to ${mine ? 'yourself' : (isOwner ? 'customer' : 'the salon')}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.deepRose)),
                Text(r.previewText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () => context.read<ChatViewModel>().setReply(null)),
        ],
      ),
    );
  }
}

class _InputBar extends StatefulWidget {
  const _InputBar();

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  static const _maxSeconds = 120;

  final _controller = TextEditingController();
  final _recorder = AudioRecorder();
  bool _recording = false;
  bool _sendingVoice = false;
  int _seconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    final error = await context.read<ChatViewModel>().send(text);
    if (error != null && mounted) {
      _controller.text = text; // give the text back so nothing is lost
      _toast(error);
    }
  }

  Future<void> _startRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        _toast('Please allow the microphone to send voice notes.');
        return;
      }
      final path = '${Directory.systemTemp.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      setState(() {
        _recording = true;
        _seconds = 0;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        setState(() => _seconds++);
        if (_seconds >= _maxSeconds) _finishRecording(send: true);
      });
    } catch (e) {
      _toast('Could not start recording.');
    }
  }

  Future<void> _finishRecording({required bool send}) async {
    if (!_recording) return;
    _timer?.cancel();
    final secs = _seconds;
    final chat = context.read<ChatViewModel>();
    setState(() {
      _recording = false;
      _sendingVoice = send;
    });
    try {
      final path = await _recorder.stop();
      if (path == null) return;
      final file = File(path);
      if (send && secs >= 1) {
        final error = await chat.sendVoice(await file.readAsBytes(), secs);
        if (error != null) _toast(error);
      }
      if (await file.exists()) await file.delete();
    } catch (e) {
      _toast('Could not send the voice note.');
    } finally {
      if (mounted) setState(() => _sendingVoice = false);
    }
  }

  String _mmss(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BottomActionBar(
      child: _recording || _sendingVoice
          ? Row(
              children: [
                IconButton(
                  tooltip: 'Cancel',
                  icon: const Icon(Icons.delete_outline, color: AppColors.muted),
                  onPressed: _sendingVoice ? null : () => _finishRecording(send: false),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.fiber_manual_record, color: Colors.red, size: 14),
                const SizedBox(width: 8),
                Expanded(child: Text(_sendingVoice ? 'Sending…' : 'Recording  ${_mmss(_seconds)}', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
                _RoundButton(icon: Icons.send, onTap: _sendingVoice ? null : () => _finishRecording(send: true)),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    maxLength: 2000,
                    minLines: 1,
                    maxLines: 4,
                    buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                    decoration: InputDecoration(
                      hintText: 'Type a message…',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: AppColors.border)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: AppColors.border)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Only this little button listens to the text box, so typing never rebuilds the chat.
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (_, v, _) {
                    final empty = v.text.trim().isEmpty;
                    return _RoundButton(icon: empty ? Icons.mic : Icons.send, onTap: empty ? _startRecording : _send);
                  },
                ),
              ],
            ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _RoundButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.rose,
      shape: const CircleBorder(),
      child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 46, height: 46, child: Icon(icon, color: Colors.white, size: 20))),
    );
  }
}
