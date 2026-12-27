import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/glossary_matcher.dart';
import '../../domain/language_detector.dart';
import '../../domain/models/models.dart';
import '../../domain/search_text.dart';
import '../../domain/turn_feed_merger.dart';
import '../../domain/wav_codec.dart';
import '../services/app_translator.dart';
import '../services/vtrans_api_client.dart';
import 'workspace_repository.dart';

abstract interface class DemoStateStore {
  Future<String?> read();
  Future<void> write(String payload);
  Future<void> clear();
}

final class SharedPrefsDemoStateStore implements DemoStateStore {
  SharedPrefsDemoStateStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const key = 'vtrans.demo_state.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read() => _preferences.getString(key);

  @override
  Future<void> write(String payload) => _preferences.setString(key, payload);

  @override
  Future<void> clear() => _preferences.remove(key);
}

final class DemoRepository extends WorkspaceRepository {
  DemoRepository._(
    this._sessions,
    this._devices,
    this._speakers,
    this._turns,
    this._glossary,
    AppTranslator? translator, {
    this._store,
    Turn? fallbackTemplateTurn,
    this._sequence = 100,
    Map<String, Set<String>>? sessionSpeakers,
  }) : _translator = translator ?? createAppTranslator(),
       _defaultOwner =
           _sessions.firstOrNull?.owner ??
           '22222222-2222-4222-8222-222222222222',
       _templateTurn =
           fallbackTemplateTurn ??
           _turns.firstOrNull ??
           _buildDefaultTemplateTurn() {
    if (sessionSpeakers != null) {
      _sessionSpeakers.addAll(sessionSpeakers);
    } else {
      final firstSessionId = _sessions.firstOrNull?.id;
      if (firstSessionId != null) {
        _sessionSpeakers[firstSessionId] = {
          for (final speaker in _speakers) speaker.id,
        };
      }
    }
  }

  static Turn _buildDefaultTemplateTurn() => Turn(
    id: 'demo-template-turn',
    sessionId: 'demo-session',
    idx: 1,
    deviceId: 'desk-demo',
    speakerId: null,
    spkScore: null,
    spkMargin: null,
    srcLang: 'en',
    tgtLang: 'vi',
    lidMethod: null,
    audioPath: null,
    durationS: 2.0,
    asrText: 'Demo sample turn',
    translation: 'Lượt nói mẫu demo',
    mode: 'glossary_history',
    sttModel: null,
    llmModel: null,
    glossaryHits: const [],
    tVadMs: null,
    tSpkMs: null,
    tSttMs: null,
    tMtMs: null,
    tTotalMs: null,
    status: 'ok',
    error: null,
    createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

  static Future<DemoRepository> load({
    AppTranslator? translator,
    DemoStateStore? store,
  }) async {
    final seedJson =
        jsonDecode(await rootBundle.loadString('assets/demo.json'))
            as Map<String, dynamic>;
    final seedSpeakersById = <String, Map<String, dynamic>>{
      for (final raw in seedJson['speakers'] as List<dynamic>? ?? const [])
        if (raw is Map && raw['id'] is String)
          raw['id'] as String: Map<String, dynamic>.from(raw),
    };
    final seedTurnsRaw = seedJson['turns'] as List<dynamic>? ?? const [];
    final seedTurnsById = <String, Map<String, dynamic>>{
      for (final raw in seedTurnsRaw)
        if (raw is Map && raw['id'] is String)
          raw['id'] as String: Map<String, dynamic>.from(raw),
    };
    final Turn? seedTemplateTurn;
    if (seedTurnsRaw.isNotEmpty) {
      final firstRaw = Map<String, dynamic>.from(seedTurnsRaw.first as Map);
      final firstSpeaker = seedSpeakersById[firstRaw['speaker_id']];
      if (firstSpeaker != null) {
        firstRaw['speaker_name'] ??= firstSpeaker['name'];
        firstRaw['speaker_role'] ??= firstSpeaker['role'];
      }
      seedTemplateTurn = Turn.fromJson(firstRaw);
    } else {
      seedTemplateTurn = null;
    }
    final stateStore = store ?? SharedPrefsDemoStateStore();
    try {
      final raw = await stateStore.read();
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final healed = _healDeletedSeedTurnSpeakers(
            decoded,
            seedSpeakersById: seedSpeakersById,
            seedTurnsById: seedTurnsById,
          );
          final repo = DemoRepository.fromJson(
            decoded,
            translator: translator,
            store: stateStore,
            fallbackTemplateTurn: seedTemplateTurn,
          );
          if (healed) {
            await repo._persist();
          }
          return repo;
        }
        await stateStore.clear();
      }
    } on Object {
      try {
        await stateStore.clear();
      } on Object {
        // Ignore storage errors when clearing corrupted state.
      }
    }
    return DemoRepository.fromJson(
      seedJson,
      translator: translator,
      store: stateStore,
      fallbackTemplateTurn: seedTemplateTurn,
    );
  }

  static bool _healDeletedSeedTurnSpeakers(
    Map<String, dynamic> decoded, {
    required Map<String, Map<String, dynamic>> seedSpeakersById,
    required Map<String, Map<String, dynamic>> seedTurnsById,
  }) {
    final turnsRaw = decoded['turns'];
    if (turnsRaw is! List) return false;
    final speakersRaw = decoded['speakers'];
    final activeSpeakerIds = <String>{
      if (speakersRaw is List)
        for (final sp in speakersRaw)
          if (sp is Map && sp['id'] is String) sp['id'] as String,
    };
    var healed = false;
    for (final item in turnsRaw) {
      if (item is! Map) continue;
      final speakerId = item['speaker_id'] as String?;
      final hasName =
          item['speaker_name'] is String &&
          (item['speaker_name'] as String).trim().isNotEmpty;
      final hasRole =
          item['speaker_role'] is String &&
          (item['speaker_role'] as String).trim().isNotEmpty;
      final missingSpeaker =
          speakerId == null ||
          speakerId.trim().isEmpty ||
          !activeSpeakerIds.contains(speakerId);
      if (!missingSpeaker || hasName || hasRole) continue;

      final seedTurn = seedTurnsById[item['id']];
      final seedSpeakerId = seedTurn?['speaker_id'] as String?;
      final seedSpeaker = seedSpeakerId == null
          ? null
          : seedSpeakersById[seedSpeakerId];
      if (seedSpeaker != null) {
        item['speaker_name'] = seedSpeaker['name'];
        item['speaker_role'] = seedSpeaker['role'];
        healed = true;
      } else if (item['device_id'] == 'app-mic' ||
          item['device_id'] == 'app-reply') {
        item['speaker_role'] = 'student';
        healed = true;
      }
    }
    return healed;
  }

  factory DemoRepository.fromJson(
    Map<String, dynamic> json, {
    AppTranslator? translator,
    DemoStateStore? store,
    Turn? fallbackTemplateTurn,
  }) {
    List<T> rows<T>(String key, T Function(Map<String, dynamic>) parse) =>
        (json[key] as List<dynamic>)
            .map((Object? row) => parse(row as Map<String, dynamic>))
            .toList();
    final sequenceRaw = json['sequence'];
    final sequence = sequenceRaw is int ? sequenceRaw : 100;
    Map<String, Set<String>>? parsedSessionSpeakers;
    if (json.containsKey('session_speakers')) {
      final rawMap = json['session_speakers'];
      if (rawMap is! Map<String, dynamic>) {
        throw const FormatException('Invalid session_speakers');
      }
      parsedSessionSpeakers = <String, Set<String>>{
        for (final entry in rawMap.entries)
          entry.key: {
            for (final item in entry.value as List<dynamic>) item as String,
          },
      };
    }
    return DemoRepository._(
      rows('sessions', Session.fromJson),
      rows('devices', Device.fromJson),
      rows('speakers', Speaker.fromJson),
      rows('turns', Turn.fromJson),
      rows('glossary', GlossaryTerm.fromJson),
      translator,
      store: store,
      fallbackTemplateTurn: fallbackTemplateTurn,
      sequence: sequence,
      sessionSpeakers: parsedSessionSpeakers,
    );
  }

  final List<Session> _sessions;
  final List<Device> _devices;
  final List<Speaker> _speakers;
  final List<Turn> _turns;
  final List<GlossaryTerm> _glossary;
  final AppTranslator _translator;
  final DemoStateStore? _store;
  final String _defaultOwner;
  final Turn _templateTurn;
  final Map<String, Set<String>> _sessionSpeakers = {};
  final _events = StreamController<Turn>.broadcast();
  final List<Timer> _timers = [];
  Future<void> _persistQueue = Future<void>.value();
  int _sequence;

  Map<String, dynamic> toSnapshotJson() => {
    'version': 1,
    'sequence': _sequence,
    'sessions': [for (final s in _sessions) s.toJson()],
    'devices': [for (final d in _devices) d.toJson()],
    'speakers': [for (final sp in _speakers) sp.toJson()],
    'turns': [for (final t in _turns) t.toJson()],
    'glossary': [for (final g in _glossary) g.toJson()],
    'session_speakers': {
      for (final entry in _sessionSpeakers.entries)
        entry.key: entry.value.toList(),
    },
  };

  Future<void> _persist() {
    final store = _store;
    if (store == null) return Future<void>.value();
    final payload = jsonEncode(toSnapshotJson());
    _persistQueue = _persistQueue.then((_) async {
      try {
        await store.write(payload);
      } on Object {
        // Keep in-memory state responsive if browser storage rejects writes.
      }
    });
    return _persistQueue;
  }
  @override
  bool get isDemo => true;

  String? _mySpeakerId;
  @override
  SpeakerIdentity get identity => SpeakerIdentity.demo(speakerId: _mySpeakerId);

  @override
  Future<void> setMySpeaker(String? id) async {
    _mySpeakerId = id;
  }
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    final deleted = _speakers.removeAt(index);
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
          'speaker_name': _turns[i].speakerName ?? deleted.name,
          'speaker_role': _turns[i].speakerRole ?? deleted.role,
        });
      }
    }
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    await _persist();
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
    final me = _speakers.where(identity.matches).firstOrNull;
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
        'speaker_id': me?.id,
        if (me != null) 'speaker_name': me.name,
        'speaker_role': me?.role ?? 'student',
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
        'speaker_id': me?.id,
        if (me != null) 'speaker_name': me.name,
        'speaker_role': me?.role ?? 'student',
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
    await _persist();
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
    final me = _speakers.where(identity.matches).firstOrNull;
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
      'speaker_id': me?.id,
      if (me != null) 'speaker_name': me.name,
      'speaker_role': me?.role ?? 'student',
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
    await _persist();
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
    await _persist();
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
    unawaited(_persist());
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
        unawaited(_persist());
      }),
    );
  }

  @override
  Future<void> dispose() async {
    for (final timer in _timers) {
      timer.cancel();
    }
    if (_store != null) {
      try {
        await _persistQueue;
      } on Object {
        // Ignore pending storage errors on disposal.
      }
    }
    _translator.dispose();
    await _events.close();
  }
}
