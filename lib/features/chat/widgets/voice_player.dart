import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../models/chat_message.dart';
import '../viewmodels/chat_view_model.dart';

/// A voice-note bubble: play / pause button, a progress bar and the length.
class VoicePlayer extends StatefulWidget {
  final ChatMessage message;
  final bool mine;
  const VoicePlayer({super.key, required this.message, required this.mine});

  @override
  State<VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<VoicePlayer> {
  final _player = AudioPlayer();
  bool _playing = false;
  bool _loading = false;
  Duration _position = Duration.zero;
  Duration? _total;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _playing = s == PlayerState.playing);
    });
    _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _total = d);
    });
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _position = Duration.zero);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
        return;
      }
      if (_player.source == null) {
        setState(() => _loading = true);
        final url = await context.read<ChatViewModel>().audioUrl(widget.message.audioPath!);
        await _player.play(UrlSource(url));
      } else {
        await _player.resume();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not play this voice note.')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _mmss(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final fg = widget.mine ? Colors.white : AppColors.deepRose;
    final totalSecs = (_total?.inSeconds ?? widget.message.audioSeconds).clamp(1, 100000);
    final progress = (_position.inMilliseconds / (totalSecs * 1000)).clamp(0.0, 1.0);
    final shown = _playing || _position > Duration.zero ? _position.inSeconds : widget.message.audioSeconds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: _toggle,
          child: SizedBox(
            width: 36,
            height: 36,
            child: _loading
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                : Icon(_playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: fg, size: 34),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 110,
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            color: fg,
            backgroundColor: fg.withValues(alpha: 0.3),
          ),
        ),
        const SizedBox(width: 8),
        Text(_mmss(shown), style: TextStyle(color: fg, fontSize: 12)),
      ],
    );
  }
}
