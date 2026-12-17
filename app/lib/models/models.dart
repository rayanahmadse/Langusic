/// Data shapes shared by the app's screens and services.
class Song {
  const Song({required this.videoId, required this.title, required this.artist, required this.thumbnailUrl});

  final String videoId;
  final String title;
  final String artist;
  final String thumbnailUrl;

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    videoId: j['videoId'] as String,
    title: (j['title'] ?? '') as String,
    artist: (j['artist'] ?? '') as String,
    thumbnailUrl: (j['thumbnailUrl'] ?? '') as String,
  );
}

class LyricLine {
  const LyricLine(this.startMs, this.text);

  final int startMs;
  final String text;

  factory LyricLine.fromJson(Map<String, dynamic> j) => LyricLine((j['startMs'] as num).toInt(), (j['text'] ?? '') as String);
}

class SongLyrics {
  const SongLyrics({required this.supported, required this.lines, this.trackName = '', this.artistName = ''});

  final bool supported;
  final List<LyricLine> lines;
  final String trackName;
  final String artistName;

  factory SongLyrics.fromJson(Map<String, dynamic> j) => SongLyrics(
    supported: j['supported'] == true,
    trackName: (j['trackName'] ?? '') as String,
    artistName: (j['artistName'] ?? '') as String,
    lines: ((j['lines'] as List?) ?? const []).map((e) => LyricLine.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

enum Level { beginner, intermediate, advanced }

extension LevelLabel on Level {
  String get label => switch (this) {
    Level.beginner => 'Beginner',
    Level.intermediate => 'Intermediate',
    Level.advanced => 'Advanced',
  };
}

class UserProfile {
  const UserProfile({required this.nativeLanguage, required this.targetLanguage, required this.level});

  final String nativeLanguage;
  final String targetLanguage;
  final Level level;

  Map<String, dynamic> toJson() => {'nativeLanguage': nativeLanguage, 'targetLanguage': targetLanguage, 'level': level.name};

  static UserProfile? fromJson(Map<String, dynamic>? j) {
    if (j == null || j['targetLanguage'] == null) return null;
    return UserProfile(
      nativeLanguage: j['nativeLanguage'] as String,
      targetLanguage: j['targetLanguage'] as String,
      level: Level.values.firstWhere((l) => l.name == j['level'], orElse: () => Level.beginner),
    );
  }
}

/// Languages offered in setup. Target languages are those with good lyric coverage.
const nativeLanguages = ['English', 'Urdu', 'Hindi', 'Arabic', 'Spanish', 'French', 'German', 'Portuguese', 'Turkish'];
const targetLanguages = ['Spanish', 'French', 'German', 'Italian', 'Portuguese', 'Korean', 'Japanese', 'English'];
