import 'audio_segment.dart';
import 'speaker.dart';
import 'speaker_identity.dart';

final class AudioSpeakerOption {
  const AudioSpeakerOption({
    required this.key,
    required this.label,
    required this.turnCount,
  });

  final String key;
  final String label;
  final int turnCount;
}

final class AudioTranslationResult {
  AudioTranslationResult({
    required this.sourceFileName,
    required List<AudioSegment> segments,
    required this.summary,
    required this.minutesMd,
    required this.generatedAt,
  }) : segments = List<AudioSegment>.unmodifiable(segments);

  final String sourceFileName;
  final List<AudioSegment> segments;
  final String summary;
  final String minutesMd;
  final DateTime generatedAt;

  static String speakerKey(AudioSegment segment) {
    final id = segment.turn.speakerId?.trim();
    if (id != null && id.isNotEmpty) return 'id:$id';
    final name = segment.turn.speakerName?.trim();
    if (name != null && name.isNotEmpty) return 'name:${name.toLowerCase()}';
    return 'unidentified';
  }

  static List<AudioSpeakerOption> speakerOptions(
    List<AudioSegment> segments, {
    String fallbackLabel = 'Chưa xác định',
  }) {
    final counts = <String, int>{};
    final labels = <String, String>{};
    for (final segment in segments) {
      final key = speakerKey(segment);
      counts[key] = (counts[key] ?? 0) + 1;
      final name = segment.turn.speakerName?.trim();
      labels.putIfAbsent(
        key,
        () => (name != null && name.isNotEmpty) ? name : fallbackLabel,
      );
    }
    return [
      for (final entry in counts.entries)
        AudioSpeakerOption(
          key: entry.key,
          label: labels[entry.key]!,
          turnCount: entry.value,
        ),
    ];
  }

  static String? defaultSelfKey(
    List<AudioSegment> segments, {
    required SpeakerIdentity identity,
    List<Speaker> speakers = const [],
  }) {
    final byId = {for (final sp in speakers) sp.id: sp};
    for (final segment in segments) {
      final sp = segment.turn.speakerId == null
          ? null
          : byId[segment.turn.speakerId!];
      if (identity.isMine(segment.turn, sp)) {
        return speakerKey(segment);
      }
    }
    return null;
  }

  static bool isMineSegment(
    AudioSegment segment, {
    required String? selectedSelfKey,
    required SpeakerIdentity identity,
    List<Speaker> speakers = const [],
  }) {
    if (selectedSelfKey != null) {
      return speakerKey(segment) == selectedSelfKey;
    }
    final sp = segment.turn.speakerId == null
        ? null
        : speakers.where((s) => s.id == segment.turn.speakerId).firstOrNull;
    return identity.isMine(segment.turn, sp);
  }
}
