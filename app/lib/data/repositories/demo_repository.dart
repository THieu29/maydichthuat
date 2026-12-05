import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/glossary_matcher.dart';
import '../../domain/language_detector.dart';
import '../../domain/models/models.dart';
import '../../domain/search_text.dart';
import '../../domain/turn_feed_merger.dart';
import '../../domain/wav_codec.dart';
import '../services/app_translator.dart';
import '../services/vtrans_api_client.dart';
import 'workspace_repository.dart';

final class DemoRepository extends WorkspaceRepository {
  DemoRepository._(
    this._sessions,
    this._devices,
    this._speakers,
    this._turns,
    this._glossary,
    AppTranslator? translator,
  ) : _translator = translator ?? createAppTranslator(),
      _defaultOwner =
          _sessions.firstOrNull?.owner ??
          '22222222-2222-4222-8222-222222222222',
      _templateTurn = _turns.first {
    final firstSessionId = _sessions.firstOrNull?.id;
    if (firstSessionId != null) {
      _sessionSpeakers[firstSessionId] = {
        for (final speaker in _speakers) speaker.id,
      };
    }
  }
  static Future<DemoRepository> load({AppTranslator? translator}) async =>
      DemoRepository.fromJson(
        jsonDecode(await rootBundle.loadString('assets/demo.json'))
            as Map<String, dynamic>,
        translator: translator,
      );
  factory DemoRepository.fromJson(
    Map<String, dynamic> json, {
    AppTranslator? translator,
  }) {
    List<T> rows<T>(String key, T Function(Map<String, dynamic>) parse) =>
        (json[key] as List<dynamic>)
            .map((Object? row) => parse(row as Map<String, dynamic>))
            .toList();
    return DemoRepository._(
      rows('sessions', Session.fromJson),
      rows('devices', Device.fromJson),
      rows('speakers', Speaker.fromJson),
      rows('turns', Turn.fromJson),
      rows('glossary', GlossaryTerm.fromJson),
      translator,
    );
  }
  final List<Session> _sessions;
  final List<Device> _devices;
  final List<Speaker> _speakers;
  final List<Turn> _turns;
  final List<GlossaryTerm> _glossary;
  final AppTranslator _translator;
  final String _defaultOwner;
  final Turn _templateTurn;
  final Map<String, Set<String>> _sessionSpeakers = {};
  final _events = StreamController<Turn>.broadcast();
  final List<Timer> _timers = [];
  int _sequence = 100;
  @override
  bool get isDemo => true;
  @override
  Future<List<Session>> sessions() async => List.unmodifiable(_sessions);
  @override
  Future<List<Device>> devices() async => List.unmodifiable(_devices);
  @override
  Future<List<Speaker>> speakers() async => List.unmodifiable(_speakers);
  @override
  Future<Set<String>> sessionSpeakerIds(String sessionId) async =>
      Set<String>.unmodifiable(_sessionSpeakers[sessionId] ?? const <String>{});
  @override
  Future<List<GlossaryTerm>> glossary() async => List.unmodifiable(_glossary);

  @override
  Future<GlossaryTerm> createGlossaryTerm({
    String? abbreviation,
    required String en,
    required String vi,
  }) async {
    final valid = GlossaryTerm.validateInput(
      abbreviation: abbreviation,
      en: en,
      vi: vi,
    );
    final enLower = valid.en.toLowerCase();
    final viLower = valid.vi.toLowerCase();
    final duplicate = _glossary.any(
      (t) =>
          t.en.trim().toLowerCase() == enLower &&
          t.vi.trim().toLowerCase() == viLower,
    );
    if (duplicate) {
      throw const VtransApiException(
        VtransErrorCode.deviceConflict,
        statusCode: 409,
      );
    }
    final nextId =
        (_glossary.isEmpty
            ? 0
            : _glossary.map((t) => t.id).reduce((a, b) => a > b ? a : b)) +
        1;
    final created = GlossaryTerm(
      id: nextId,
      vi: valid.vi,
      en: valid.en,
      abbr: valid.abbr,
      aliasesVi: const <String>[],
      aliasesEn: valid.abbr == null ? const <String>[] : <String>[valid.abbr!],
      category: null,
      note: null,
    );
    _glossary.insert(0, created);
    return created;
  }

  @override
  Future<GlossaryTerm> updateGlossaryTerm(
    int id, {
    String? abbreviation,
    required String en,
    required String vi,
  }) async {
    final valid = GlossaryTerm.validateInput(
      abbreviation: abbreviation,
      en: en,
      vi: vi,
    );
    final idx = _glossary.indexWhere((t) => t.id == id);
    if (idx < 0) {
      throw const VtransApiException(
        VtransErrorCode.notFound,
        statusCode: 404,
      );
    }
    final enLower = valid.en.toLowerCase();
    final viLower = valid.vi.toLowerCase();
    final duplicate = _glossary.any(
      (t) =>
          t.id != id &&
          t.en.trim().toLowerCase() == enLower &&
          t.vi.trim().toLowerCase() == viLower,
    );
    if (duplicate) {
      throw const VtransApiException(
        VtransErrorCode.deviceConflict,
        statusCode: 409,
      );
    }
    final existing = _glossary[idx];
    final previousAbbr = existing.abbr?.trim();
    final updatedAliasesEn = <String>[
      for (final alias in existing.aliasesEn)
        if (previousAbbr == null ||
            alias.trim().toLowerCase() != previousAbbr.toLowerCase())
          alias,
    ];
    if (valid.abbr != null &&
        !updatedAliasesEn.any(
          (a) => a.trim().toLowerCase() == valid.abbr!.toLowerCase(),
        )) {
      updatedAliasesEn.insert(0, valid.abbr!);
    }
    final updated = GlossaryTerm(
      id: existing.id,
      vi: valid.vi,
      en: valid.en,
      abbr: valid.abbr,
      aliasesVi: existing.aliasesVi,
      aliasesEn: updatedAliasesEn,
      category: existing.category,
      note: existing.note,
      owner: existing.owner,
    );
    _glossary[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteGlossaryTerm(int id) async {
    final idx = _glossary.indexWhere((t) => t.id == id);
    if (idx < 0) {
      throw const VtransApiException(
        VtransErrorCode.notFound,
        statusCode: 404,
      );
    }
    _glossary.removeAt(idx);
  }
  @override
  Future<List<Turn>> turns(
    String sessionId, {
    int? beforeIndex,
    int limit = 50,
  }) async {
    final rows = TurnFeedMerger.merge(
      [],
      _turns.where(
        (t) =>
            t.sessionId == sessionId &&
            (beforeIndex == null || t.idx < beforeIndex),
      ),
    );
    return List.unmodifiable(
      rows.skip(rows.length > limit ? rows.length - limit : 0),
    );
  }

  @override
  Stream<Turn> watchTurns(String sessionId) =>
      _events.stream.where((t) => t.sessionId == sessionId);
  @override
  Future<List<Turn>> searchTurns(String query, {String? sessionId}) async {
    final q = searchText(query);
    return List.unmodifiable(
      _turns.where(
        (t) =>
            (sessionId == null || t.sessionId == sessionId) &&
            searchText('${t.asrText ?? ''} ${t.translation ?? ''}').contains(q),
      ),
    );
  }

  @override
  Future<Session> saveSession({
    String? id,
    required String title,
    required String mode,
    required int historyTurns,
    String? langLock,
  }) async {
    final existing = _sessions.where((s) => s.id == id).firstOrNull;
    final session = Session.fromJson({
      'id': id ?? 'demo-session-${++_sequence}',
      'owner': _sessions.firstOrNull?.owner ?? '22222222-2222-4222-8222-222222222222',
      'title': title.trim(),
      'translate_mode': mode,
      'history_turns': historyTurns,
      'lang_lock': langLock,
      'created_at': (existing?.createdAt ?? DateTime.now().toUtc())
          .toIso8601String(),
      'ended_at': existing?.endedAt?.toIso8601String(),
      'summary': existing?.summary,
      'minutes_md': existing?.minutesMd,
      'summarized_at': existing?.summarizedAt?.toIso8601String(),
    });
    _sessions.removeWhere((s) => s.id == session.id);
    _sessions.insert(0, session);
    return session;
  }

  @override
  Future<void> deleteSessions(List<String> sessionIds) async {
    final ids = sessionIds.toSet();
    if (ids.isEmpty) return;
    _sessions.removeWhere((s) => ids.contains(s.id));
    _turns.removeWhere((t) => ids.contains(t.sessionId));
    for (final id in ids) {
      _sessionSpeakers.remove(id);
    }
    for (var i = 0; i < _devices.length; i++) {
      if (ids.contains(_devices[i].activeSessionId)) {
        _devices[i] = Device.fromJson({
          ..._devices[i].toJson(),
          'active_session_id': null,
        });
      }
    }
  }

  @override
  Future<Session> saveSessionMinutes({
    required String sessionId,
    required String summary,
    required String minutesMd,
    required DateTime summarizedAt,
  }) => _patchSession(sessionId, {
    'summary': summary,
    'minutes_md': minutesMd,
    'summarized_at': summarizedAt.toUtc().toIso8601String(),
  });

  @override
  Future<Session> clearSessionMinutes(String sessionId) =>
      _patchSession(sessionId, const {
        'summary': null,
        'minutes_md': null,
        'summarized_at': null,
      });

  Future<Session> _patchSession(
    String sessionId,
    Map<String, Object?> patch,
  ) async {
    final idx = _sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) {
      throw const VtransApiException(
        VtransErrorCode.notFound,
        statusCode: 404,
      );
    }
    final updated = Session.fromJson({
      ..._sessions[idx].toJson(),
      ...patch,
    });
    _sessions[idx] = updated;
    return updated;
  }

  @override
  Future<SessionMinutesResult?> generateServerMinutes(
    String sessionId, {
    String locale = 'vi',
  }) async => null;

  @override
  Future<Speaker> createSpeaker({
    required String name,
    required String role,
    required String lang,
  }) async {
    final speaker = Speaker.fromJson({
      'id': 'demo-speaker-${++_sequence}',
      'owner': _defaultOwner,
      'name': name.trim(),
      'role': role.trim(),
      'lang': lang,
      'emb_model': null,
      'enroll_seconds': 0.0,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    _speakers.add(speaker);
    return speaker;
  }

  @override
  Future<void> deleteSpeaker(String speakerId) async {
    final index = _speakers.indexWhere((s) => s.id == speakerId);
    if (index < 0) {
      throw const VtransApiException(
        VtransErrorCode.notFound,
        statusCode: 404,
      );
    }
    _speakers.removeAt(index);
    for (final set in _sessionSpeakers.values) {
      set.remove(speakerId);
    }
    for (var i = 0; i < _devices.length; i++) {
      if (_devices[i].enrollSpeakerId == speakerId) {
        _devices[i] = Device.fromJson({
          ..._devices[i].toJson(),
          'enroll_speaker_id': null,
        });
      }
    }
    for (var i = 0; i < _turns.length; i++) {
      if (_turns[i].speakerId == speakerId) {
        _turns[i] = Turn.fromJson({
          ..._turns[i].toJson(),
          'speaker_id': null,
        });
      }
    }
  }

  @override
  Future<void> attachSpeaker(String sessionId, String speakerId) async {
    if (!_sessions.any((s) => s.id == sessionId) ||
        !_speakers.any((s) => s.id == speakerId)) {
      throw const VtransApiException(
        VtransErrorCode.notFound,
        statusCode: 404,
      );
    }
    _sessionSpeakers.putIfAbsent(sessionId, () => <String>{}).add(speakerId);
  }

  @override
  Future<void> bindDevice(String deviceId, String? sessionId) async {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index < 0 ||
        (sessionId != null && !_sessions.any((s) => s.id == sessionId))) {
      throw StateError('Not found');
    }
    _devices[index] = Device.fromJson({
      ..._devices[index].toJson(),
      'active_session_id': sessionId,
    });
  }

  @override
  Future<void> armDeviceEnrollment(String deviceId, String? speakerId) async {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index < 0 ||
        (speakerId != null && !_speakers.any((s) => s.id == speakerId))) {
      throw const VtransApiException(
        VtransErrorCode.notFound,
        statusCode: 404,
      );
    }
    _devices[index] = Device.fromJson({
      ..._devices[index].toJson(),
      'enroll_speaker_id': speakerId,
    });
  }

  @override
  Future<EnrollmentResult> enrollSpeakerAudio(
    String speakerId,
    List<int> wavBytes, {
    String filename = 'enroll.wav',
  }) async {
    VtransApiClient.validateWavBytes(wavBytes);
    final index = _speakers.indexWhere((s) => s.id == speakerId);
    if (index < 0) {
      throw const VtransApiException(
        VtransErrorCode.notFound,
        statusCode: 404,
      );
    }
    final nextSeconds = _speakers[index].enrollSeconds + 3.5;
    _speakers[index] = Speaker.fromJson({
      ..._speakers[index].toJson(),
      'emb_model': '3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k',
      'enroll_seconds': nextSeconds,
    });
    return EnrollmentResult(
      speakerId: speakerId,
      speechSeconds: 3.5,
      enrollSeconds: nextSeconds,
    );
  }

  @override
  Future<Turn> uploadTurnAudio(
    String sessionId,
    List<int> wavBytes, {
    String filename = 'turn.wav',
    String? transcript,
    String? sourceLang,
    String? replyToTurnId,
  }) async {
    VtransApiClient.validateWavBytes(wavBytes);
    final duration = WavCodec.estimateDurationSeconds(wavBytes) ?? 1.0;
    final me = _speakers.where((s) => Speaker.isSelfRole(s.role)).firstOrNull;
    final session = _sessions.where((s) => s.id == sessionId).firstOrNull;
    final inSession = _turns.where((t) => t.sessionId == sessionId).toList();
    final idx = inSession.isEmpty
        ? 1
        : inSession.map((t) => t.idx).reduce((a, b) => a > b ? a : b) + 1;
    final seq = ++_sequence;

    final cleanedTranscript = transcript?.trim();
    final preferred = (sourceLang ?? session?.langLock ?? 'vi') == 'en'
        ? 'en'
        : 'vi';

    final Map<String, dynamic> turnJson;
    if (cleanedTranscript == null || cleanedTranscript.isEmpty) {
      turnJson = {
        'id': 'demo-turn-$seq',
        'session_id': sessionId,
        'idx': idx,
        'device_id': 'app-mic',
        'speaker_id': me?.id ?? _templateTurn.speakerId,
        'src_lang': preferred,
        'tgt_lang': preferred == 'en' ? 'vi' : 'en',
        'audio_path': 'local/demo-turn-$seq.wav',
        'duration_s': double.parse(duration.toStringAsFixed(2)),
        'asr_text': null,
        'translation': null,
        'mode': session?.translateMode ?? 'glossary_history',
        'glossary_hits': const <Object?>[],
        'status': 'no_speech',
        'error': WavCodec.isSilentWav(wavBytes)
            ? 'no_speech'
            : 'speech_recognition_unavailable',
        'reply_to_turn_id': ?replyToTurnId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      };
    } else {
      final srcLang = LanguageDetector.detect(
        cleanedTranscript,
        preferredLang: preferred,
      );
      final tgtLang = srcLang == 'en' ? 'vi' : 'en';
      final hits = GlossaryMatcher.findHits(
        cleanedTranscript,
        srcLang,
        _glossary,
      );
      final sw = Stopwatch()..start();
      final translated = await _translator.translate(
        text: cleanedTranscript,
        sourceLang: srcLang,
        targetLang: tgtLang,
        glossary: _glossary,
      );
      sw.stop();

      turnJson = {
        'id': 'demo-turn-$seq',
        'session_id': sessionId,
        'idx': idx,
        'device_id': 'app-mic',
        'speaker_id': me?.id ?? _templateTurn.speakerId,
        'src_lang': srcLang,
        'tgt_lang': tgtLang,
        'audio_path': 'local/demo-turn-$seq.wav',
        'duration_s': double.parse(duration.toStringAsFixed(2)),
        'asr_text': cleanedTranscript,
        'translation': translated?.text,
        'mode': session?.translateMode ?? 'glossary_history',
        'glossary_hits': hits,
        't_mt_ms': translated?.latencyMs,
        't_total_ms': sw.elapsedMilliseconds,
        'status': translated != null ? 'ok' : 'error',
        if (translated == null) 'error': 'translation_unavailable',
        'reply_to_turn_id': ?replyToTurnId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      };
    }

    final turn = Turn.fromJson(turnJson);
    _turns.add(turn);
    _events.add(turn);
    return turn;
  }

  @override
  Future<Turn> createReplyTurn({
    required String sessionId,
    required String text,
    required String replyToTurnId,
    String? sourceLang,
  }) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty || replyToTurnId.trim().isEmpty) {
      throw const FormatException('Reply text is required');
    }
    final me = _speakers.where((s) => Speaker.isSelfRole(s.role)).firstOrNull;
    final session = _sessions.where((s) => s.id == sessionId).firstOrNull;
    final parent = _turns.where((t) => t.id == replyToTurnId).firstOrNull;
    final inSession = _turns.where((t) => t.sessionId == sessionId).toList();
    final idx = inSession.isEmpty
        ? 1
        : inSession.map((t) => t.idx).reduce((a, b) => a > b ? a : b) + 1;
    final seq = ++_sequence;

    final preferred =
        (sourceLang ?? session?.langLock ?? parent?.tgtLang ?? 'vi') == 'en'
        ? 'en'
        : 'vi';
    final srcLang = LanguageDetector.detect(cleaned, preferredLang: preferred);
    final tgtLang = srcLang == 'en' ? 'vi' : 'en';
    final hits = GlossaryMatcher.findHits(cleaned, srcLang, _glossary);
    final sw = Stopwatch()..start();
    final translated = await _translator.translate(
      text: cleaned,
      sourceLang: srcLang,
      targetLang: tgtLang,
      glossary: _glossary,
    );
    sw.stop();

    final turn = Turn.fromJson({
      'id': 'demo-turn-$seq',
      'session_id': sessionId,
      'idx': idx,
      'device_id': 'app-reply',
      'speaker_id': me?.id ?? _templateTurn.speakerId,
      'src_lang': srcLang,
      'tgt_lang': tgtLang,
      'asr_text': cleaned,
      'translation': translated?.text,
      'mode': session?.translateMode ?? 'glossary_history',
      'glossary_hits': hits,
      't_mt_ms': translated?.latencyMs,
      't_total_ms': sw.elapsedMilliseconds,
      'status': translated != null ? 'ok' : 'error',
      if (translated == null) 'error': 'translation_unavailable',
      'reply_to_turn_id': replyToTurnId,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    _turns.add(turn);
    _events.add(turn);
    return turn;
  }

  @override
  Future<void> deleteTurn(String turnId) async {
    _turns.removeWhere((t) => t.id == turnId);
    for (var i = 0; i < _turns.length; i++) {
      if (_turns[i].replyToTurnId == turnId) {
        _turns[i] = Turn.fromJson({
          ..._turns[i].toJson(),
          'reply_to_turn_id': null,
        });
      }
    }
  }

  @override
  Future<Uri?> signAudioUrl(Turn turn) async => null;

  @override
  Future<HealthStatus> checkHealth() async => HealthStatus(
    ok: true,
    vad: 'silero',
    speakerModel: '3dspeaker_speech_eres2net_base_sv_zh-cn_3dspeaker_16k',
    stt: const ['groq/whisper-large-v3'],
    llm: const ['groq/llama-3.3-70b-versatile'],
    evalMode: false,
  );

  /// Explicit UI action, never passed off as a hardware event.
  void addSampleTurn(String sessionId) {
    final template = _turns.firstOrNull ?? _templateTurn;
    final inSession = _turns.where((t) => t.sessionId == sessionId).toList();
    final idx = inSession.isEmpty
        ? 1
        : inSession.map((t) => t.idx).reduce((a, b) => a > b ? a : b) + 1;
    final json = {
      ...template.toJson(),
      'id': 'demo-turn-${++_sequence}',
      'session_id': sessionId,
      'idx': idx,
      'status': 'processing',
      'translation': null,
    };
    final processing = Turn.fromJson(json);
    _turns.add(processing);
    _events.add(processing);
    _timers.add(
      Timer(const Duration(milliseconds: 600), () {
        final index = _turns.indexWhere((turn) => turn.id == processing.id);
        if (index < 0) return; // The user deleted the session while processing.
        final complete = Turn.fromJson({
          ...json,
          'status': 'ok',
          'translation': template.translation,
        });
        _turns[index] = complete;
        _events.add(complete);
      }),
    );
  }

  @override
  Future<void> dispose() async {
    for (final timer in _timers) {
      timer.cancel();
    }
    _translator.dispose();
    await _events.close();
  }
}
