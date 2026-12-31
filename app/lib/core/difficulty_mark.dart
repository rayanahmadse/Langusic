import '../models/models.dart';

/// How a song compares with the learner's own level (LY-04).
enum DifficultyMark { easier, suitable, harder }

extension DifficultyMarkLabel on DifficultyMark {
  String get label => switch (this) {
    DifficultyMark.easier => 'Easier',
    DifficultyMark.suitable => 'Suitable',
    DifficultyMark.harder => 'Harder',
  };
}

/// Follows the 'song difficulty mark' decision table. Null when the song is not rated or
/// the learner has no saved level, so no comparison can be made.
DifficultyMark? difficultyMark({required Level? learner, required Level? song}) {
  if (learner == null || song == null) return null;
  if (song.index < learner.index) return DifficultyMark.easier;
  if (song.index > learner.index) return DifficultyMark.harder;
  return DifficultyMark.suitable;
}
