import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:record/record.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../salon_settings/viewmodels/salon_settings_view_model.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/logo_mark.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../models/chat_message.dart';
import '../viewmodels/chat_view_model.dart';
import '../widgets/voice_player.dart';

/// Private chat between a customer and the salon owner.
/// The same screen serves both: [customerId] is given only when the OWNER opens a conversation.
class ChatScreen extends StatefulWidget {
  final String? customerId;
  const ChatScreen({super.key, this.customerId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const _maxSeconds = 120;

  final _controller = TextEditingController();
  final _recorder = AudioRecorder();
  late final ChatViewModel _chat;
  bool _recording = false;
  bool _sendingVoice = false;
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _chat = context.read<ChatViewModel>();
    _controller.addListener(() => setState(() {})); // swap mic <-> send button
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _chat.open(customerId: widget.customerId),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _chat.close(); // stop listening for live messages
    _controller.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _startRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        _toast('Please allow the microphone to send voice notes.');
        return;
      }
      final path =
          '${Directory.systemTemp.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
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
    setState(() {
      _recording = false;
      _sendingVoice = send;
    });
    try {
      final path = await _recorder.stop();
      if (path == null) return;
      final file = File(path);
      if (send && secs >= 1) {
        final error = await _chat.sendVoice(await file.readAsBytes(), secs);
        if (error != null) _toast(error);
      }
      if (await file.exists()) await file.delete();
    } catch (e) {
      _toast('Could not send the voice note.');
    } finally {
      if (mounted) setState(() => _sendingVoice = false);
    }
  }

  Future<void> _confirmDelete(ChatMessage m) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this message?'),
        content: const Text('It will be removed for both of you.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final error = await _chat.deleteMessage(m);
    if (error != null) _toast(error);
  }

  String _mmss(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  Future<void> _send() async {
    final text = _controller.text;
    _controller.clear();
    final error = await _chat.send(text);
    if (error != null && mounted) {
      _controller.text = text; // give the text back so nothing is lost
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isOwner = context.watch<AuthViewModel>().isOwner;
    final chat = context.watch<ChatViewModel>();
    final messages = chat.messages;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(
            icon: Icons.arrow_back,
            onTap: () => context.pop(),
          ),
        ),
        title: Row(
          children: [
            // Customer sees the salon logo; the owner sees the customer's initials.
            if (isOwner)
              InitialsAvatar(
                name: chat.partnerName.isEmpty ? '?' : chat.partnerName,
                size: 40,
                filled: true,
              )
            else
              const LogoMark(size: 44),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chat.partnerName.isEmpty ? '…' : chat.partnerName,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  isOwner ? (chat.partnerIsStaff ? 'Staff' : 'Customer') : 'Salon owner',
                  style: text.labelSmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Customers can call the salon (opens the normal phone dialer).
          if (!isOwner && !context.read<AuthViewModel>().isStaff)
            IconButton(
              tooltip: 'Call the salon',
              icon: const Icon(Icons.call_outlined, color: AppColors.deepRose),
              onPressed: () => callSalon(
                context,
                context.read<SalonSettingsViewModel>().settings.phone,
              ),
            ),
          const SizedBox(width: 4),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: chat.isLoading && messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                ? Center(
                    child: Text(
                      chat.error ?? 'No messages yet. Say hello!',
                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                  )
                // reverse: true makes the list start at the BOTTOM, like WhatsApp: the newest
                // message sits just above the text box and older ones stack upwards.
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final m = messages[messages.length - 1 - i];
                      // My messages sit on the right.
                      final mine = isOwner ? m.fromOwner : !m.fromOwner;
                      return _Bubble(
                        message: m,
                        mine: mine,
                        onDelete: mine ? () => _confirmDelete(m) : null,
                      );
                    },
                  ),
          ),
          BottomActionBar(
            child: _recording || _sendingVoice
                ? Row(
                    children: [
                      IconButton(
                        tooltip: 'Cancel',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.muted,
                        ),
                        onPressed: _sendingVoice
                            ? null
                            : () => _finishRecording(send: false),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.fiber_manual_record,
                        color: Colors.red,
                        size: 14,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _sendingVoice
                              ? 'Sending…'
                              : 'Recording  ${_mmss(_seconds)}',
                          style: text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Material(
                        color: AppColors.rose,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _sendingVoice
                              ? null
                              : () => _finishRecording(send: true),
                          child: const SizedBox(
                            width: 46,
                            height: 46,
                            child: Icon(
                              Icons.send,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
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
                          buildCounter: (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                          decoration: InputDecoration(
                            hintText: 'Type a message…',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Material(
                        color: AppColors.rose,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _controller.text.trim().isEmpty
                              ? _startRecording
                              : _send,
                          child: SizedBox(
                            width: 46,
                            height: 46,
                            child: Icon(
                              _controller.text.trim().isEmpty
                                  ? Icons.mic
                                  : Icons.send,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final VoidCallback? onDelete; // long-press to delete (my own messages only)
  const _Bubble({required this.message, required this.mine, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final maxWidth = MediaQuery.of(context).size.width * 0.72;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onLongPress: onDelete,
              child: Container(
                constraints: BoxConstraints(maxWidth: maxWidth),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: mine ? AppColors.rose : AppColors.paleRose,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(mine ? 18 : 4),
                    bottomRight: Radius.circular(mine ? 4 : 18),
                  ),
                ),
                child: message.isVoice
                    ? VoicePlayer(message: message, mine: mine)
                    : Text(
                        message.text,
                        style: text.bodySmall?.copyWith(
                          color: mine ? Colors.white : AppColors.charcoal,
                          height: 1.5,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              message.time,
              style: text.labelSmall?.copyWith(
                color: AppColors.muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
