import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:youtube_player/youtube_player.dart';

import '../core/lyrics_sync.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/line_recorder.dart';
import '../widgets/common.dart';

/// PID7 (first version): sing one lyric line at a time and record it (SS-01, microphone permission).
/// Scoring the recording is added in Sprint 3.
class SingScreen extends StatefulWidget {
  const SingScreen({super.key, required this.song, required this.lines, this.startIndex = 0, this.recorder});

  final Song song;
  final List<LyricLine> lines;
  final int startIndex;
  final LineRecorder? recorder;

  @override
  State<SingScreen> createState() => _SingScreenState();
}

class _SingScreenState extends State<SingScreen> {
  late final YoutubePlayerController _player;
  late final LineRecorder _recorder;
  late int _index;
  Timer? _stopAt;

  bool _recording = false;
  String? _note;
  Tone _tone = Tone.info;
  bool _explainedMic = false;

  /// Lines with words in them; instrumental breaks are skipped.
  late final List<int> _singable;

  @override
  void initState() {
    super.initState();
    _singable = [
      for (var i = 0; i < widget.lines.length; i++)
        if (widget.lines[i].text.trim().isNotEmpty) i,
    ];
    final start = _singable.indexWhere((i) => i >= widget.startIndex);
    _index = start < 0 ? 0 : start;
    _recorder = widget.recorder ?? LineRecorder();
    _player = YoutubePlayerController.fromVideoId(videoId: widget.song.videoId, startSeconds: _lineStart / 1000.0);
  }

  @override
  void dispose() {
    _stopAt?.cancel();
    _player.close();
    if (_recording) _recorder.stop();
    _recorder.dispose();
    super.dispose();
  }

  int get _lineIndex => _singable[_index];
  int get _lineStart => lineWindow(widget.lines, _lineIndex).$1;

  /// Plays just this line, then pauses, so the learner hears how it goes.
  void _playLine() {
    final (start, end) = lineWindow(widget.lines, _lineIndex);
    _stopAt?.cancel();
    _player.seekTo(seconds: start / 1000.0, allowSeekAhead: true);
    _player.playVideo();
    _stopAt = Timer(Duration(milliseconds: end - start + 300), _player.pauseVideo);
  }

  void _go(int delta) {
    if (_recording) return;
    final next = (_index + delta).clamp(0, _singable.length - 1);
    if (next == _index) return;
    _stopAt?.cancel();
    _player.pauseVideo();
    setState(() {
      _index = next;
      _note = null;
    });
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      final (_, length) = await _recorder.stop();
      setState(() {
        _recording = false;
        _tone = Tone.correct;
        _note =
            'Recorded ${(length.inMilliseconds / 1000).toStringAsFixed(1)} s. Your score for each line will appear here in a later version.';
      });
      return;
    }
    if (!_explainedMic) {
      final ok = await showDialog<bool>(context: context, builder: (_) => const _MicDialog());
      if (ok != true) return;
      _explainedMic = true;
    }
    final allowed = await _recorder.ensurePermission();
    if (!allowed) {
      setState(() {
        _tone = Tone.warn;
        _note = 'Microphone access is off, so recording is not available. Turn it on in your device or browser settings to sing along.';
      });
      return;
    }
    try {
      _stopAt?.cancel();
      _player.pauseVideo();
      await _recorder.start();
      setState(() {
        _recording = true;
        _tone = Tone.info;
        _note = 'Recording… sing the line, then tap Stop.';
      });
    } catch (_) {
      setState(() {
        _tone = Tone.wrong;
        _note = 'Could not start the microphone. Close other apps using it and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_singable.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sing along')),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: MessageBanner(text: 'This song has no lines to sing.', tone: Tone.warn),
        ),
      );
    }
    final line = widget.lines[_lineIndex].text;
    final prev = _index > 0 ? widget.lines[_singable[_index - 1]].text : null;
    final next = _index < _singable.length - 1 ? widget.lines[_singable[_index + 1]].text : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Sing along')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Kept small: here the video is only a way to hear the line.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: SizedBox(
                    width: 280,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: YoutubePlayer(controller: _player),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  children: [
                    Text(
                      'Line ${_index + 1} of ${_singable.length}',
                      key: const Key('lineCounter'),
                      textAlign: TextAlign.center,
                      style: t.bodyMedium?.copyWith(color: LColors.muted, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    if (prev != null)
                      Text(
                        prev,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: LColors.faded, fontSize: 16),
                      ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      decoration: BoxDecoration(color: LColors.violetTint, borderRadius: BorderRadius.circular(18)),
                      child: Text(
                        line,
                        key: const Key('currentLine'),
                        textAlign: TextAlign.center,
                        style: t.headlineSmall?.copyWith(color: LColors.violetText, height: 1.3),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (next != null)
                      Text(
                        next,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: LColors.faded, fontSize: 16),
                      ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        IconButton.outlined(
                          key: const Key('prevLine'),
                          tooltip: 'Previous line',
                          onPressed: _index > 0 && !_recording ? () => _go(-1) : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('playLine'),
                            onPressed: _recording ? null : _playLine,
                            icon: const Icon(Icons.volume_up_rounded),
                            label: const Text('Play this line'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          key: const Key('nextLine'),
                          tooltip: 'Next line',
                          onPressed: _index < _singable.length - 1 && !_recording ? () => _go(1) : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    if (_note != null) ...[
                      const SizedBox(height: 14),
                      MessageBanner(key: const Key('recordNote'), text: _note!, tone: _tone),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: SafeArea(
                  top: false,
                  child: FilledButton.icon(
                    key: const Key('recordButton'),
                    style: _recording ? FilledButton.styleFrom(backgroundColor: LColors.coral, foregroundColor: LColors.ink) : null,
                    onPressed: _toggleRecording,
                    icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded),
                    label: Text(_recording ? 'Stop recording' : 'Record'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explains why the microphone is needed before the system asks (NFR privacy).
class _MicDialog extends StatelessWidget {
  const _MicDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.mic_rounded, color: LColors.violet, size: 36),
      title: const Text('Allow the microphone?'),
      content: const Text(
        'Langusic records you only while you press Record, to check your singing. '
        'Recordings stay on this device and are not shared.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
