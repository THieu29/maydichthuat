import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/meeting_minutes.dart';
import '../../domain/models/app_config.dart';
import '../../domain/models/audio_segment.dart';
import '../../domain/models/audio_translation_result.dart';
import '../../domain/models/json_fields.dart';
import '../../domain/models/session.dart';
import '../../domain/models/turn.dart';

enum VtransErrorCode {
  invalidAudio,
  sessionExpired,
  notFound,
  deviceConflict,
  audioTooLarge,
  rejectedAudio,
  requestFailed,
}

final class VtransApiException implements Exception {
  const VtransApiException(this.code, {this.statusCode, this.detail});

  final VtransErrorCode code;
  final int? statusCode;
  final String? detail;

  @override
  String toString() =>
      'VtransApiException(${code.name}, status: $statusCode, detail: $detail)';
}

final class HealthStatus {
  HealthStatus({
    required this.ok,
    required this.vad,
    required this.speakerModel,
    required List<String> stt,
    required List<String> llm,
    required this.evalMode,
  }) : stt = List<String>.unmodifiable(stt),
       llm = List<String>.unmodifiable(llm);

  final bool ok;
  final String vad;
  final String? speakerModel;
  final List<String> stt;
  final List<String> llm;
  final bool evalMode;

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    if (json['ok'] is! bool || json['eval_mode'] is! bool) {
      throw const FormatException('Invalid health status flags');
    }
    return HealthStatus(
      ok: json['ok'] as bool,
      vad: j.string('vad'),
      speakerModel: j.optionalString('speaker_model'),
      stt: j.strings('stt'),
      llm: j.strings('llm'),
      evalMode: json['eval_mode'] as bool,
    );
  }
}

final class EnrollmentResult {
  const EnrollmentResult({
    required this.speakerId,
    required this.speechSeconds,
    required this.enrollSeconds,
  });

  final String speakerId;
  final double speechSeconds;
  final double enrollSeconds;

  factory EnrollmentResult.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    final speech = j.number('speech_seconds');
    final enroll = j.number('enroll_seconds');
    if (speech == null || enroll == null || speech < 0 || enroll < 0) {
      throw const FormatException('Invalid enrollment durations');
    }
    return EnrollmentResult(
      speakerId: j.string('speaker_id'),
      speechSeconds: speech,
      enrollSeconds: enroll,
    );
  }
}

final class SessionMinutesResult {
  const SessionMinutesResult({
    required this.sessionId,
    required this.summary,
    required this.minutesMd,
    required this.summarizedAt,
    this.model,
  });

  final String sessionId;
  final String summary;
  final String minutesMd;
  final DateTime summarizedAt;
  final String? model;

  factory SessionMinutesResult.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    return SessionMinutesResult(
      sessionId: j.string('session_id'),
      summary: j.string('summary'),
      minutesMd: j.string('minutes_md'),
      summarizedAt: j.date('summarized_at'),
      model: j.optionalString('model'),
    );
  }
}

final class VtransApiClient {
  VtransApiClient({
    required String baseUrl,
    required this.accessToken,
    http.Client? client,
  }) : _baseUri = _parseBaseUri(baseUrl),
       _client = client ?? http.Client();

  static const maxUploadBytes = 2621440;
  static const defaultLocalApiUrl = 'http://127.0.0.1:8000';
  static const defaultCloudApiUrl = 'https://vtrans-api.vercel.app';

  final Uri _baseUri;
  final String? Function() accessToken;
  final http.Client _client;

  static Uri _parseBaseUri(String raw) {
    if (AppConfig.validateEndpointUrl(raw) != null) {
      throw const FormatException('Unsafe VTrans API URL');
    }
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse(trimmed);
  }

  Uri _endpoint(String path) => _baseUri.replace(path: '${_baseUri.path}$path');

  Map<String, String> _authHeaders({bool json = false}) {
    final token = accessToken()?.trim();
    if (token == null || token.isEmpty) {
      throw const VtransApiException(
        VtransErrorCode.sessionExpired,
        statusCode: 401,
      );
    }
    return {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
    };
  }

  static void validateWavBytes(List<int> wavBytes) {
    if (wavBytes.length > maxUploadBytes) {
      throw const VtransApiException(
        VtransErrorCode.audioTooLarge,
        statusCode: 413,
      );
    }
    if (wavBytes.length < 44) {
      throw const VtransApiException(
        VtransErrorCode.invalidAudio,
        statusCode: 400,
      );
    }
    final riff = ascii.decode(wavBytes.sublist(0, 4), allowInvalid: true);
    final wave = ascii.decode(wavBytes.sublist(8, 12), allowInvalid: true);
    if (riff != 'RIFF' || wave != 'WAVE') {
      throw const VtransApiException(
        VtransErrorCode.invalidAudio,
        statusCode: 400,
      );
    }
  }

  Future<HealthStatus> healthz() async {
    final response = await _send(
      () => _client.get(
        _endpoint('/healthz'),
        headers: const {'Accept': 'application/json'},
      ),
    );
    final map = _decodeObject(response);
    try {
      return HealthStatus.fromJson(map);
    } on FormatException {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
  }

  Future<void> bindDeviceSession(String deviceId, String? sessionId) async {
    final id = Uri.encodeComponent(deviceId.trim());
    final response = await _send(
      () => _client.post(
        _endpoint('/v1/devices/$id/session'),
        headers: _authHeaders(json: true),
        body: jsonEncode({'session_id': sessionId}),
      ),
    );
    final map = _decodeObject(response);
    if (map['device_id'] != deviceId || map['active_session_id'] != sessionId) {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
  }

  Future<void> armDeviceEnrollment(String deviceId, String? speakerId) async {
    final id = Uri.encodeComponent(deviceId.trim());
    final response = await _send(
      () => _client.post(
        _endpoint('/v1/devices/$id/enroll'),
        headers: _authHeaders(json: true),
        body: jsonEncode({'speaker_id': speakerId}),
      ),
    );
    final map = _decodeObject(response);
    if (map['device_id'] != deviceId || map['enroll_speaker_id'] != speakerId) {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
  }

  Future<EnrollmentResult> enrollSpeaker(
    String speakerId,
    List<int> wavBytes, {
    String filename = 'enroll.wav',
  }) async {
    validateWavBytes(wavBytes);
    final id = Uri.encodeComponent(speakerId.trim());
    final response = await _sendMultipart(
      '/v1/speakers/$id/enroll',
      wavBytes: wavBytes,
      filename: filename,
    );
    final map = _decodeObject(response);
    try {
      return EnrollmentResult.fromJson(map);
    } on FormatException {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
  }

  Future<Turn> uploadSessionTurn(
    String sessionId,
    List<int> wavBytes, {
    String filename = 'turn.wav',
    DateTime? clock,
  }) async {
    validateWavBytes(wavBytes);
    final id = Uri.encodeComponent(sessionId.trim());
    final response = await _sendMultipart(
      '/v1/sessions/$id/turns',
      wavBytes: wavBytes,
      filename: filename,
    );
    final map = _decodeObject(response);
    try {
      return Turn.fromJson({
        'id': map['id'] ?? map['turn_id'],
        'session_id': map['session_id'],
        'idx': map['idx'],
        'device_id': map['device_id'],
        'speaker_id': map['speaker_id'],
        'speaker_name': map['speaker_name'] ?? map['speaker'],
        'speaker_role': map['speaker_role'] ?? map['role'],
        'spk_score': map['spk_score'],
        'spk_margin': map['spk_margin'],
        'src_lang': map['src_lang'],
        'tgt_lang': map['tgt_lang'],
        'lid_method': map['lid_method'],
        'audio_path': map['audio_path'],
        'duration_s': map['duration_s'],
        'asr_text': map['asr_text'],
        'translation': map['translation'],
        'mode': map['mode'],
        'stt_model': map['stt_model'],
        'llm_model': map['llm_model'],
        'glossary_hits': map['glossary_hits'] ?? const <Object?>[],
        't_vad_ms': map['t_vad_ms'],
        't_spk_ms': map['t_spk_ms'],
        't_stt_ms': map['t_stt_ms'],
        't_mt_ms': map['t_mt_ms'],
        't_total_ms': map['t_total_ms'],
        'status': map['status'],
        'error': map['error'],
        'created_at':
            map['created_at'] ??
            (clock ?? DateTime.now().toUtc()).toIso8601String(),
      });
    } on FormatException {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
  }

  Future<SessionMinutesResult> generateSessionMinutes(
    String sessionId, {
    String locale = 'vi',
  }) async {
    final id = Uri.encodeComponent(sessionId.trim());
    final lang = locale == 'en' ? 'en' : 'vi';
    final response = await _send(
      () => _client.post(
        _endpoint('/v1/sessions/$id/minutes'),
        headers: _authHeaders(json: true),
        body: jsonEncode({'locale': lang}),
      ),
    );
    final map = _decodeObject(response);
    try {
      return SessionMinutesResult.fromJson(map);
    } on FormatException {
      throw VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: response.statusCode,
      );
    }
  }

  bool get localMedia =>
      const {'127.0.0.1', 'localhost', '::1'}.contains(_baseUri.host);

  Map<String, String> _optionalAuthHeaders() {
    final token = accessToken()?.trim();
    return {
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static String _safeAudioFilename(String name) {
    final parts = name.split('.');
    final ext = parts.length > 1 ? parts.last.toLowerCase().trim() : 'wav';
    final cleanExt = RegExp(r'^[a-z0-9]{2,5}$').hasMatch(ext) ? ext : 'wav';
    return 'audio.$cleanExt';
  }

  AudioTranslationResult _parseAudioTranslationResult(
    String sourceFileName,
    Map<String, dynamic> map,
    String locale,
  ) {
    final rows = map['segments'] as List<dynamic>? ?? const [];
    final segments = rows
        .map((row) => AudioSegment.fromJson(row as Map<String, dynamic>))
        .toList();
    final serverSummary = (map['summary'] as String?)?.trim() ?? '';
    final serverMinutes = (map['minutes_md'] as String?)?.trim() ?? '';
    final rawTs = map['summarized_at'] as String?;
    final parsedTs = rawTs != null ? DateTime.tryParse(rawTs) : null;
    if (serverSummary.isNotEmpty && serverMinutes.isNotEmpty) {
      return AudioTranslationResult(
        sourceFileName: sourceFileName,
        segments: segments,
        summary: serverSummary,
        minutesMd: serverMinutes,
        generatedAt: (parsedTs ?? DateTime.now()).toUtc(),
      );
    }
    final generated = MeetingMinutesGenerator.generate(
      session: Session(
        id: 'audio-file',
        owner: 'local',
        title: sourceFileName,
        translateMode: 'glossary_history',
        historyTurns: 6,
        langLock: null,
        createdAt: DateTime.now().toUtc(),
        endedAt: null,
      ),
      turns: [for (final seg in segments) seg.turn],
      speakers: const [],
      locale: locale,
    );
    return AudioTranslationResult(
      sourceFileName: sourceFileName,
      segments: segments,
      summary: serverSummary.isNotEmpty ? serverSummary : generated.summary,
      minutesMd: serverMinutes.isNotEmpty
          ? serverMinutes
          : generated.minutesMd,
      generatedAt: (parsedTs ?? generated.generatedAt).toUtc(),
    );
  }

  Future<AudioTranslationResult> importAudio(
    String session,
    String name,
    Uint8List bytes, {
    String locale = 'vi',
  }) async {
    final response = await _sendMultipart(
      '/v1/sessions/${Uri.encodeComponent(session)}/audio-files',
      wavBytes: bytes,
      filename: _safeAudioFilename(name),
      follow: false,
      fields: {'locale': locale == 'en' ? 'en' : 'vi'},
    );
    final map = _decodeObject(response);
    return _parseAudioTranslationResult(name, map, locale);
  }

  Future<AudioTranslationResult> translateAudioFile(
    String name,
    Uint8List bytes, {
    String locale = 'vi',
  }) async {
    final response = await _sendMultipart(
      '/v1/audio-files/translate',
      wavBytes: bytes,
      filename: _safeAudioFilename(name),
      follow: false,
      requireAuth: false,
      fields: {'locale': locale == 'en' ? 'en' : 'vi'},
    );
    final map = _decodeObject(response);
    return _parseAudioTranslationResult(name, map, locale);
  }

  Future<Uint8List> renderVoice(
    String session,
    String turn,
    Uint8List reference, {
    required bool consent,
  }) async {
    if (!localMedia || !consent) {
      throw const VtransApiException(VtransErrorCode.requestFailed);
    }
    final response = await _sendMultipart(
      '/v1/sessions/${Uri.encodeComponent(session)}/voice',
      wavBytes: reference,
      filename: 'reference.wav',
      follow: false,
      fields: {'turn_id': turn, 'consent': 'true'},
    );
    final audio = response.bodyBytes;
    if (audio.length < 44 ||
        ascii.decode(audio.sublist(0, 4), allowInvalid: true) != 'RIFF') {
      throw const VtransApiException(VtransErrorCode.requestFailed);
    }
    return audio;
  }

  Future<http.Response> _sendMultipart(
    String path, {
    required List<int> wavBytes,
    required String filename,
    bool follow = true,
    bool requireAuth = true,
    Map<String, String> fields = const {},
  }) async {
    final headers = requireAuth ? _authHeaders() : _optionalAuthHeaders();
    return _send(() async {
      final request = http.MultipartRequest('POST', _endpoint(path))
        ..followRedirects = follow
        ..fields.addAll(fields)
        ..headers.addAll(headers)
        ..files.add(
          http.MultipartFile.fromBytes('file', wavBytes, filename: filename),
        );
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    });
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    final http.Response response;
    try {
      response = await call();
    } on VtransApiException {
      rethrow;
    } on Object {
      throw const VtransApiException(VtransErrorCode.requestFailed);
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    throw VtransApiException(
      _mapStatus(response.statusCode),
      statusCode: response.statusCode,
      detail: _extractDetail(response.body),
    );
  }

  static VtransErrorCode _mapStatus(int statusCode) => switch (statusCode) {
    400 => VtransErrorCode.invalidAudio,
    401 || 403 => VtransErrorCode.sessionExpired,
    404 => VtransErrorCode.notFound,
    409 => VtransErrorCode.deviceConflict,
    413 => VtransErrorCode.audioTooLarge,
    422 => VtransErrorCode.rejectedAudio,
    _ => VtransErrorCode.requestFailed,
  };

  static String? _extractDetail(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final detail =
            decoded['detail'] ?? decoded['message'] ?? decoded['error'];
        if (detail is String && detail.trim().isNotEmpty) return detail.trim();
      }
    } on Object {
      return null;
    }
    return null;
  }

  static Map<String, dynamic> _decodeObject(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } on Object {
      // Handled below.
    }
    throw VtransApiException(
      VtransErrorCode.requestFailed,
      statusCode: response.statusCode,
    );
  }
}
