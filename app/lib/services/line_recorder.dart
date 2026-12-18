import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records the learner singing one lyric line (SS-01). Scoring arrives in Sprint 3.
class LineRecorder {
  LineRecorder({AudioRecorder? recorder}) : _rec = recorder ?? AudioRecorder();

  final AudioRecorder _rec;
  DateTime? _startedAt;

  /// Asks for microphone access if needed. False means the learner said no.
  Future<bool> ensurePermission() => _rec.hasPermission();

  Future<void> start() async {
    final path = kIsWeb ? 'langusic_line.wav' : '${(await getTemporaryDirectory()).path}/line_${DateTime.now().millisecondsSinceEpoch}.m4a';
    final encoder = kIsWeb ? AudioEncoder.wav : AudioEncoder.aacLc;
    await _rec.start(RecordConfig(encoder: encoder, numChannels: 1, sampleRate: 16000, noiseSuppress: true), path: path);
    _startedAt = DateTime.now();
  }

  /// Stops and returns the recording's location (a file path, or a blob URL on the web) and its length.
  Future<(String?, Duration)> stop() async {
    final path = await _rec.stop();
    final length = _startedAt == null ? Duration.zero : DateTime.now().difference(_startedAt!);
    _startedAt = null;
    return (path, length);
  }

  Future<void> dispose() => _rec.dispose();
}
