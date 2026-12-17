import 'package:flutter_test/flutter_test.dart';
import 'package:langusic/core/lyrics_sync.dart';
import 'package:langusic/models/models.dart';

void main() {
  group('Synced lyrics (LY-01)', () {
    const lines = [LyricLine(1000, 'a'), LyricLine(4000, 'b'), LyricLine(9000, 'c')];

    test('no line before the first timestamp', () => expect(activeLineIndex(lines, 500), -1));
    test('line starts exactly on its timestamp', () => expect(activeLineIndex(lines, 4000), 1));
    test('middle of a line', () => expect(activeLineIndex(lines, 6500), 1));
    test('after the last line stays on it', () => expect(activeLineIndex(lines, 60000), 2));
    test('empty lyrics', () => expect(activeLineIndex(const [], 1000), -1));
    test('line window', () {
      expect(lineWindow(lines, 0), (1000, 4000));
      expect(lineWindow(lines, 2), (9000, 14000));
    });
  });
}
