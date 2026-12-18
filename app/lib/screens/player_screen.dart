import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:youtube_player/youtube_player.dart';

import '../core/lyrics_sync.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'sing_screen.dart';

/// PID4: the embedded YouTube player with synced, highlighted lyrics (SP-04, SP-05, SP-06, LY-01).
/// "Sing along" opens [SingScreen], where recording happens.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.song});

  final Song song;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final YoutubePlayerController _player;
  Timer? _ticker;

  SongLyrics? _lyrics;
  String? _lyricsError;
  bool _loadingLyrics = true;

  int _active = -1;
  final _lineKeys = <GlobalKey>[];

  @override
  void initState() {
    super.initState();
    _player = YoutubePlayerController.fromVideoId(videoId: widget.song.videoId);
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLyrics());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _player.close();
    super.dispose();
  }

  Future<void> _loadLyrics() async {
    setState(() {
      _loadingLyrics = true;
      _lyricsError = null;
    });
    try {
      final lyrics = await AppScope.of(context).api.lyrics(widget.song);
      if (!mounted) return;
      _lineKeys
        ..clear()
        ..addAll(List.generate(lyrics.lines.length, (_) => GlobalKey()));
      setState(() => _lyrics = lyrics);
    } on ApiException catch (e) {
      if (mounted) setState(() => _lyricsError = e.message);
    } finally {
      if (mounted) setState(() => _loadingLyrics = false);
    }
  }

  void _tick() {
    final lines = _lyrics?.lines;
    if (lines == null || lines.isEmpty || !mounted) return;
    final idx = activeLineIndex(lines, (_player.currentTime * 1000).round());
    if (idx != _active) {
      setState(() => _active = idx);
      if (idx >= 0 && idx < _lineKeys.length) {
        final ctx = _lineKeys[idx].currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx, alignment: 0.3, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      }
    }
  }

  void _seekTo(int index) {
    final start = _lyrics!.lines[index].startMs / 1000.0;
    _player.seekTo(seconds: start, allowSeekAhead: true);
    _player.playVideo();
    setState(() => _active = index);
  }

  void _singAlong() {
    _player.pauseVideo();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SingScreen(song: widget.song, lines: _lyrics!.lines, startIndex: _active < 0 ? 0 : _active),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final lines = _lyrics?.lines ?? const <LyricLine>[];
    final hasLines = _lyrics?.supported == true && lines.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(widget.song.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: YoutubePlayer(controller: _player),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.song.artist,
                        style: t.bodyMedium?.copyWith(color: LColors.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasLines) Text('${lines.length} lines', style: t.bodySmall?.copyWith(color: LColors.muted)),
                  ],
                ),
              ),
              Expanded(child: _body(lines, hasLines)),
              if (hasLines) _singBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(List<LyricLine> lines, bool hasLines) {
    if (_loadingLyrics) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [CircularProgressIndicator(), SizedBox(height: 12), Text('Finding synced lyrics…')],
        ),
      );
    }
    if (_lyricsError != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            MessageBanner(text: _lyricsError!, tone: Tone.wrong),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _loadLyrics, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (!hasLines) {
      return ListView(
        key: const Key('unsupported'),
        padding: const EdgeInsets.all(20),
        children: [
          const MessageBanner(
            tone: Tone.warn,
            text:
                'This song is not supported yet: we could not find synced lyrics for it, so a lesson cannot be made. '
                'You can still watch the video.',
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Search another song')),
        ],
      );
    }
    return ListView.builder(
      key: const Key('lyrics'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: lines.length,
      itemBuilder: (_, i) {
        final line = lines[i];
        final isActive = i == _active;
        final isPast = _active >= 0 && i < _active;
        return InkWell(
          key: _lineKeys.length > i ? _lineKeys[i] : null,
          borderRadius: BorderRadius.circular(12),
          onTap: () => _seekTo(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: isActive ? LColors.violetTint : Colors.transparent, borderRadius: BorderRadius.circular(12)),
            child: Text(
              line.text.isEmpty ? '♪' : line.text,
              style: TextStyle(
                fontSize: isActive ? 20 : 17,
                height: 1.35,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? LColors.violetText : (isPast ? LColors.faded : LColors.ink),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _singBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: LColors.surface,
        border: Border(top: BorderSide(color: Color(0xFFEEECF5))),
      ),
      child: SafeArea(
        top: false,
        child: FilledButton.icon(
          key: const Key('singAlongButton'),
          onPressed: _singAlong,
          icon: const Icon(Icons.mic_rounded),
          label: const Text('Sing along'),
        ),
      ),
    );
  }
}
