import 'turn.dart';

class AudioSegment {
  const AudioSegment(this.turn, this.start, this.end);
  final Turn turn;
  final Duration start, end;
  factory AudioSegment.fromJson(Map<String, dynamic> row) => AudioSegment(
    Turn.fromJson({
      ...row,
      'created_at':
          row['created_at'] ?? DateTime.now().toUtc().toIso8601String(),
    }),
    Duration(milliseconds: row['start_ms'] as int),
    Duration(milliseconds: row['end_ms'] as int),
  );
  String get range => '${_stamp(start)} – ${_stamp(end)}';
  static String _stamp(Duration d) =>
      "${d.inMinutes.toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}";
}
