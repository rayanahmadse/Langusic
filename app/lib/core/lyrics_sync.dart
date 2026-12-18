import '../models/models.dart';

/// Index of the line being sung at [positionMs], or -1 before the first line (LY-01).
///
/// Lines are sorted by start time, so a binary search keeps this cheap enough to run
/// several times a second while the video plays.
int activeLineIndex(List<LyricLine> lines, int positionMs) {
  var lo = 0, hi = lines.length - 1, found = -1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    if (lines[mid].startMs <= positionMs) {
      found = mid;
      lo = mid + 1;
    } else {
      hi = mid - 1;
    }
  }
  return found;
}

/// Start and end of line [index] in milliseconds; the last line is given [fallbackMs] to run.
(int, int) lineWindow(List<LyricLine> lines, int index, {int fallbackMs = 5000}) {
  final start = lines[index].startMs;
  final end = index + 1 < lines.length ? lines[index + 1].startMs : start + fallbackMs;
  return (start, end);
}
