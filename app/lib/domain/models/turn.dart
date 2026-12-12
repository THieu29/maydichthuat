import 'json_fields.dart';

final class Turn {
  Turn({
    required this.id,
    required this.sessionId,
    required this.idx,
    required this.deviceId,
    required this.speakerId,
    required this.spkScore,
    required this.spkMargin,
    required this.srcLang,
    required this.tgtLang,
    required this.lidMethod,
    required this.audioPath,
    required this.durationS,
    required this.asrText,
    required this.translation,
    required this.mode,
    required this.sttModel,
    required this.llmModel,
    required List<List<String>> glossaryHits,
    required this.tVadMs,
    required this.tSpkMs,
    required this.tSttMs,
    required this.tMtMs,
    required this.tTotalMs,
    required this.status,
    required this.error,
    required this.createdAt,
    this.replyToTurnId,
    this.speakerName,
    this.speakerRole,
  }) : glossaryHits = List<List<String>>.unmodifiable(
         glossaryHits.map((pair) => List<String>.unmodifiable(pair)),
       );
  final String id;
  final String sessionId;
  final int idx;
  final String? deviceId;
  final String? speakerId;
  final double? spkScore;
  final double? spkMargin;
  final String? srcLang;
  final String? tgtLang;
  final String? lidMethod;
  final String? audioPath;
  final double? durationS;
  final String? asrText;
  final String? translation;
  final String? mode;
  final String? sttModel;
  final String? llmModel;
  final List<List<String>> glossaryHits;
  final int? tVadMs;
  final int? tSpkMs;
  final int? tSttMs;
  final int? tMtMs;
  final int? tTotalMs;
  final String status;
  final String? error;
  final DateTime createdAt;
  final String? replyToTurnId;
  final String? speakerName;
  final String? speakerRole;
  factory Turn.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    return Turn(
      id: j.string('id'),
      sessionId: j.string('session_id'),
      idx: j.integer('idx', min: 0),
      deviceId: j.optionalString('device_id'),
      speakerId: j.optionalString('speaker_id'),
      spkScore: j.number('spk_score'),
      spkMargin: j.number('spk_margin'),
      srcLang: j.optionalString('src_lang', allowed: ['vi', 'en']),
      tgtLang: j.optionalString('tgt_lang', allowed: ['vi', 'en']),
      lidMethod: j.optionalString(
        'lid_method',
        allowed: ['speaker', 'whisper', 'heuristic', 'lock'],
      ),
      audioPath: j.optionalString('audio_path'),
      durationS: j.number('duration_s'),
      asrText: j.optionalString('asr_text'),
      translation: j.optionalString('translation'),
      mode: j.optionalString('mode'),
      sttModel: j.optionalString('stt_model'),
      llmModel: j.optionalString('llm_model'),
      glossaryHits: j.hits('glossary_hits'),
      tVadMs: j.optionalInt('t_vad_ms'),
      tSpkMs: j.optionalInt('t_spk_ms'),
      tSttMs: j.optionalInt('t_stt_ms'),
      tMtMs: j.optionalInt('t_mt_ms'),
      tTotalMs: j.optionalInt('t_total_ms'),
      status: j.string(
        'status',
        allowed: ['processing', 'ok', 'no_speech', 'error'],
      ),
      error: j.optionalString('error'),
      createdAt: j.date('created_at'),
      replyToTurnId: j.optionalString('reply_to_turn_id'),
      speakerName: j.optionalString('speaker_name'),
      speakerRole: j.optionalString('speaker_role'),
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'session_id': sessionId,
    'idx': idx,
    'device_id': deviceId,
    'speaker_id': speakerId,
    'spk_score': spkScore,
    'spk_margin': spkMargin,
    'src_lang': srcLang,
    'tgt_lang': tgtLang,
    'lid_method': lidMethod,
    'audio_path': audioPath,
    'duration_s': durationS,
    'asr_text': asrText,
    'translation': translation,
    'mode': mode,
    'stt_model': sttModel,
    'llm_model': llmModel,
    'glossary_hits': glossaryHits,
    't_vad_ms': tVadMs,
    't_spk_ms': tSpkMs,
    't_stt_ms': tSttMs,
    't_mt_ms': tMtMs,
    't_total_ms': tTotalMs,
    'status': status,
    'error': error,
    'created_at': createdAt.toIso8601String(),
    'reply_to_turn_id': replyToTurnId,
    if (speakerName != null) 'speaker_name': speakerName,
    if (speakerRole != null) 'speaker_role': speakerRole,
  };
}
