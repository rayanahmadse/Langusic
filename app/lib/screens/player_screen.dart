import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_player/youtube_player.dart';

import '../core/lyrics_sync.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/song_badges.dart';
import 'lesson_screen.dart';
import 'sing_screen.dart';

/// PID4: the embedded YouTube player with synced, highlighted lyrics (SP-04, SP-05, SP-06, LY-01).
/// Words and lines can be tapped for translations; the bar opens the lesson, quiz and [SingScreen].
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
      final api = AppScope.of(context).api;
      // A language the learner picked for this song before is used again.
      final prefs = await SharedPreferences.getInstance();
      final lyrics = await api.lyrics(widget.song, language: prefs.getString(_languageKey));
      if (!mounted) return;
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
    if (idx != _active) setState(() => _active = idx);
  }

  String get _languageKey => 'songLanguage:${widget.song.videoId}';

  Future<void> _pickLanguage() async {
    final code = await pickSongLanguage(context);
    if (code == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, code);
    if (mounted) await _loadLyrics();
  }

  Future<void> _openLesson(LessonTab tab) async {
    if (_lyrics!.languageCode == null) {
      await _pickLanguage();
      if (!mounted || _lyrics?.languageCode == null) return;
    }
    _player.pauseVideo();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LessonScreen(song: widget.song, lines: _lyrics!.lines, songLanguage: _lyrics!.languageCode!, initialTab: tab),
      ),
    );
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
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: hasLines
                      ? SongBadges(lyrics: _lyrics!, profile: AppScope.of(context).profile, onPickLanguage: _pickLanguage)
                      : Text(
                          widget.song.artist,
                          style: const TextStyle(color: LColors.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
              ),
              Expanded(child: _body(lines, hasLines)),
              if (hasLines) _actions(),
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
    final state = AppScope.of(context);
    return LyricsView(
      lines: lines,
      active: _active,
      api: state.api,
      songLanguage: _lyrics!.languageCode,
      nativeLanguage: state.profile?.nativeLanguage ?? 'English',
      onPlayFrom: _seekTo,
      onNeedLanguage: _pickLanguage,
    );
  }

  Widget _actions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        color: LColors.surface,
        border: Border(top: BorderSide(color: Color(0xFFEEECF5))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _action('Flashcards', Icons.style_outlined, () => _openLesson(LessonTab.flashcards), const Key('flashcardsButton')),
            _action('Lesson', Icons.menu_book_outlined, () => _openLesson(LessonTab.lesson), const Key('lessonButton')),
            _action('Quiz', Icons.quiz_outlined, () => _openLesson(LessonTab.quiz), const Key('quizButton')),
            _action('Sing along', Icons.mic_rounded, _singAlong, const Key('singAlongButton')),
          ],
        ),
      ),
    );
  }

  Widget _action(String label, IconData icon, VoidCallback onTap, Key key) => Expanded(
    child: InkWell(
      key: key,
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: LColors.violet),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: LColors.violetText, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ],
        ),
      ),
    ),
  );
}
