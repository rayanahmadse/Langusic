import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../core/words.dart';
import '../models/lesson.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import 'common.dart';
import 'native_text.dart';
import 'word_card.dart';

/// Synced lyrics: the line being sung is highlighted and kept in view (LY-01).
/// Tap a word for its meaning (LY-05), or the rest of the line for a full translation (LY-06).
class LyricsView extends StatefulWidget {
  const LyricsView({
    super.key,
    required this.lines,
    required this.active,
    required this.api,
    required this.songLanguage,
    required this.nativeLanguage,
    required this.onPlayFrom,
    required this.onNeedLanguage,
  });

  final List<LyricLine> lines;
  final int active;
  final ApiClient api;

  /// Null until the song's language is known.
  final String? songLanguage;
  final String nativeLanguage;
  final ValueChanged<int> onPlayFrom;

  /// Called when a translation is asked for before the language is known.
  final VoidCallback onNeedLanguage;

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  late List<GlobalKey> _keys;

  /// The one line whose translation is open.
  int? _open;
  String? _error;
  final _meanings = <String, LineMeaning>{};

  @override
  void initState() {
    super.initState();
    _keys = List.generate(widget.lines.length, (_) => GlobalKey());
  }

  @override
  void didUpdateWidget(LyricsView old) {
    super.didUpdateWidget(old);
    if (old.lines != widget.lines) {
      _keys = List.generate(widget.lines.length, (_) => GlobalKey());
      _open = null;
    }
    if (old.songLanguage != widget.songLanguage) _meanings.clear();
    if (old.active != widget.active && widget.active >= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive());
    }
  }

  void _scrollToActive() {
    if (!mounted || widget.active < 0 || widget.active >= _keys.length) return;
    final ctx = _keys[widget.active].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, alignment: 0.3, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  void _toggleLine(int i) {
    if (widget.lines[i].text.trim().isEmpty) return;
    if (widget.songLanguage == null) return widget.onNeedLanguage();
    if (_open == i) {
      setState(() => _open = null);
      return;
    }
    setState(() => _open = i);
    _loadLine(i);
  }

  Future<void> _loadLine(int i) async {
    setState(() => _error = null);
    final text = widget.lines[i].text;
    final language = widget.songLanguage!;
    if (_meanings.containsKey(text)) return;
    try {
      final m = await widget.api.translateLine(line: text, songLanguage: language, nativeLanguage: widget.nativeLanguage);
      if (mounted && language == widget.songLanguage) setState(() => _meanings[text] = m);
    } on ApiException catch (e) {
      // The learner may have opened another line while this one was loading.
      if (mounted && _open == i) setState(() => _error = 'The translation could not load. ${e.message}');
    }
  }

  void _openWord(String word, String line) {
    final language = widget.songLanguage;
    if (language == null) return widget.onNeedLanguage();
    showWordCard(
      context,
      word: word,
      nativeLanguage: widget.nativeLanguage,
      load: () => widget.api.translateWord(word: word, line: line, songLanguage: language, nativeLanguage: widget.nativeLanguage),
    );
  }

  @override
  Widget build(BuildContext context) {
    // All lines are built, not only the visible ones, so the view can scroll to any line after a jump.
    return SingleChildScrollView(
      key: const Key('lyrics'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (var i = 0; i < widget.lines.length; i++) _line(i)]),
    );
  }

  Widget _line(int i) {
    final line = widget.lines[i];
    final isActive = i == widget.active;
    final isPast = widget.active >= 0 && i < widget.active;
    final hasWords = line.text.trim().isNotEmpty;
    final style = TextStyle(
      fontSize: isActive ? 20 : 17,
      height: 1.35,
      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
      color: isActive ? LColors.violetText : (isPast ? LColors.faded : LColors.ink),
    );
    return AnimatedContainer(
      key: _keys[i],
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(color: isActive ? LColors.violetTint : Colors.transparent, borderRadius: BorderRadius.circular(12)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('line-$i'),
          borderRadius: BorderRadius.circular(12),
          onTap: hasWords ? () => _toggleLine(i) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      key: Key('play-$i'),
                      tooltip: 'Play from this line',
                      onPressed: () => widget.onPlayFrom(i),
                      icon: const Icon(Icons.play_arrow_rounded, color: LColors.faded),
                    ),
                    Expanded(
                      child: hasWords
                          ? Wrap(
                              children: [
                                for (final piece in splitLine(line.text, language: widget.songLanguage))
                                  if (piece.isWord)
                                    InkWell(
                                      borderRadius: BorderRadius.circular(6),
                                      onTap: () => _openWord(piece.text, line.text),
                                      child: Text(piece.text, style: style),
                                    )
                                  else
                                    Text(piece.text, style: style),
                              ],
                            )
                          : Text('♪', style: style),
                    ),
                    if (hasWords)
                      IconButton(
                        key: Key('translate-$i'),
                        tooltip: _open == i ? 'Hide translation' : 'Translate this line',
                        onPressed: () => _toggleLine(i),
                        icon: Icon(Icons.translate_rounded, size: 20, color: _open == i ? LColors.violet : LColors.faded),
                      ),
                  ],
                ),
                if (_open == i) Padding(padding: const EdgeInsets.fromLTRB(48, 0, 12, 8), child: _translation(i)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _translation(int i) {
    final m = _meanings[widget.lines[i].text];
    if (m != null) {
      return Column(
        key: const Key('lineTranslation'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NativeText(
            m.translation,
            language: widget.nativeLanguage,
            style: const TextStyle(color: LColors.muted, fontSize: 16, height: 1.4),
          ),
          if (m.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: NativeText(
                m.note,
                language: widget.nativeLanguage,
                style: const TextStyle(color: LColors.muted, fontSize: 14, fontStyle: FontStyle.italic),
              ),
            ),
        ],
      );
    }
    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MessageBanner(text: _error!, tone: Tone.wrong),
          TextButton(key: const Key('retryLine'), onPressed: () => _loadLine(i), child: const Text('Retry')),
        ],
      );
    }
    return const Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }
}
