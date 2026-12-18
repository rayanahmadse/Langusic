import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'player_screen.dart';
import 'setup_screen.dart';

/// PID3: home with song search and paste-a-link (SP-01, SP-02, SP-03).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _query = TextEditingController();
  List<Song>? _results;
  String? _error;
  bool _busy = false;
  String _lastQuery = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _query.text.trim();
    if (q.isEmpty) {
      setState(() => _error = 'Type a song title or artist, or paste a YouTube link.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await AppScope.of(context).api.searchSongs(q);
      if (!mounted) return;
      if (res.isLink && res.songs.isNotEmpty) {
        setState(() => _results = null);
        _open(res.songs.first);
      } else {
        setState(() {
          _results = res.songs;
          _lastQuery = q;
        });
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(Song song) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(song: song)));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = state.profile!;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      const Expanded(child: LogoMark()),
                      PopupMenuButton<String>(
                        tooltip: 'Account',
                        icon: const Icon(Icons.account_circle_outlined),
                        onSelected: (v) {
                          if (v == 'out') state.logOut();
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(enabled: false, child: Text(state.user?.email ?? '')),
                          const PopupMenuItem(value: 'out', child: Text('Log out')),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('What do you want to sing today?', style: t.headlineMedium),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SetupScreen(editing: true))),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: LColors.violetTint, borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Learning: ${p.targetLanguage}, ${p.level.label}',
                              key: const Key('learningChip'),
                              style: const TextStyle(color: LColors.violetText, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.edit_outlined, size: 16, color: LColors.violetText),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    key: const Key('searchField'),
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      hintText: 'Search a song or paste a YouTube link',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        key: const Key('searchButton'),
                        tooltip: 'Search',
                        onPressed: _busy ? null : _search,
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_error != null) MessageBanner(key: const Key('searchError'), text: _error!, tone: Tone.wrong),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
            if (!_busy && _results != null && _results!.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: MessageBanner(
                    key: const Key('noResults'),
                    text: 'No songs found for "$_lastQuery". Check the spelling or try the artist\'s name.',
                    tone: Tone.warn,
                  ),
                ),
              ),
            if (!_busy && _results != null && _results!.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                sliver: SliverList.separated(
                  itemCount: _results!.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _SongTile(song: _results![i], onTap: () => _open(_results![i])),
                ),
              ),
            if (!_busy && _results == null && _error == null)
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: MessageBanner(
                    text: 'Tip: songs with synced lyrics work best. Try "Despacito" or paste a link from the YouTube app.',
                    tone: Tone.info,
                    icon: Icons.lightbulb_outline,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  const _SongTile({required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  song.thumbnailUrl,
                  width: 96,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      Container(width: 96, height: 54, color: LColors.violetTint, child: const Icon(Icons.music_note)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: LColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_fill_rounded, color: LColors.violet, size: 32),
            ],
          ),
        ),
      ),
    );
  }
}
