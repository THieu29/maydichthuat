import 'dart:async';

import '../../domain/glossary_matcher.dart';
import '../../domain/language_detector.dart';
import '../../domain/models/models.dart';
import '../../domain/wav_codec.dart';
import '../services/app_translator.dart';
import '../services/speaker_preferences.dart';
import '../services/supabase_gateway.dart';
import '../services/vtrans_api_client.dart';
import 'workspace_repository.dart';

final class LiveWorkspaceRepository extends WorkspaceRepository {
  LiveWorkspaceRepository({
    required this.gateway,
    this.api,
    this.speakerPreferences = const SpeakerPreferences(),
    AppTranslator? translator,
  }) : _translator = translator ?? createAppTranslator(),
       _ownsTranslator = translator == null;

  final SupabaseGateway gateway;
  final VtransApiClient? api;
  final AppTranslator _translator;
  final bool _ownsTranslator;
  final _localTurns = StreamController<Turn>.broadcast();

  @override
  bool get isDemo => false;

  final SpeakerPreferences speakerPreferences;
  String? _loadedAccount;
  String? _speakerId;

  @override
  SpeakerIdentity get identity {
    final account = gateway.userId;
    return SpeakerIdentity(
      accountId: account,
      speakerId: account != null && account == _loadedAccount ? _speakerId : null,
    );
  }

  @override
  Future<void> setMySpeaker(String? id) async {
    final account = gateway.userId;
    if (account == null) {
      throw const VtransApiException(VtransErrorCode.sessionExpired);
    }
    await speakerPreferences.save(gateway.projectUrl, account, id);
    if (account == gateway.userId) {
      _loadedAccount = account;
      _speakerId = id;
    }
  }

  @override
  bool get canTranslateAudioFile => api != null;
  @override
  VtransApiClient? get audioApi => api;
  @override
  VtransApiClient? get localAudioApi => api?.localMedia == true ? api : null;

  VtransApiClient _requireApi() {
    final client = api;
    if (client == null) {
      throw const VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: 503,
      );
    }
    return client;
  }

  @override
  Future<List<Session>> sessions() => gateway.sessions();

  @override
  Future<List<Device>> devices() => gateway.devices();

  @override
  Future<List<Speaker>> speakers() async {
    final account = gateway.userId;
    final profiles = await gateway.speakers();
    if (account != null && account != _loadedAccount) {
      final saved = await speakerPreferences.load(gateway.projectUrl, account);
      if (account == gateway.userId && account != _loadedAccount) {
        _speakerId = profiles.any((s) => s.owner == account && s.id == saved)
            ? saved
            : null;
        _loadedAccount = account;
      }
    }
    return profiles;
  }

  @override
  Future<Set<String>> sessionSpeakerIds(String sessionId) =>
      gateway.sessionSpeakerIds(sessionId);

  @override
  Future<Session> saveSession({
    String? id,
    required String title,
    required String mode,
    required int historyTurns,
    String? langLock,
  }) => gateway.saveSession(
    id: id,
    title: title,
    mode: mode,
    historyTurns: historyTurns,
    langLock: langLock,
  );

  @override
  Future<void> deleteSessions(List<String> sessionIds) =>
      gateway.deleteSessions(sessionIds);

  @override
  Future<Session> saveSessionMinutes({
    required String sessionId,
    required String summary,
    required String minutesMd,
    required DateTime summarizedAt,
  }) => gateway.saveSessionMinutes(
    sessionId: sessionId,
    summary: summary,
    minutesMd: minutesMd,
    summarizedAt: summarizedAt,
  );

  @override
  Future<Session> clearSessionMinutes(String sessionId) =>
      gateway.clearSessionMinutes(sessionId);

  @override
  Future<SessionMinutesResult?> generateServerMinutes(
    String sessionId, {
    String locale = 'vi',
  }) async {
    final client = api;
    if (client == null) return null;
    try {
      return await client.generateSessionMinutes(sessionId, locale: locale);
    } on VtransApiException catch (error) {
      if (error.code == VtransErrorCode.sessionExpired) rethrow;
      return null;
    } on Object {
      return null;
    }
  }

  @override
  Future<Speaker> createSpeaker({
    required String name,
    required String role,
    required String lang,
  }) => gateway.createSpeaker(name: name, role: role, lang: lang);

  @override
  Future<void> deleteSpeaker(String speakerId) async {
    await gateway.deleteSpeaker(speakerId);
    if (identity.speakerId == speakerId) {
      _speakerId = null;
      // A missing profile is also ignored when restoring on another device.
      try {
        await setMySpeaker(null);
      } on Object {
        // Deletion already succeeded even if local storage is unavailable.
      }
    }
  }

  @override
  Future<void> attachSpeaker(String sessionId, String speakerId) =>
      gateway.attachSpeaker(sessionId, speakerId);

  @override
  Future<void> bindDevice(String deviceId, String? sessionId) =>
      _requireApi().bindDeviceSession(deviceId, sessionId);

  @override
  Future<void> armDeviceEnrollment(String deviceId, String? speakerId) =>
      _requireApi().armDeviceEnrollment(deviceId, speakerId);

  @override
  Future<EnrollmentResult> enrollSpeakerAudio(
    String speakerId,
    List<int> wavBytes, {
    String filename = 'enroll.wav',
  }) => _requireApi().enrollSpeaker(speakerId, wavBytes, filename: filename);

  @override
  Future<List<Turn>> turns(
    String sessionId, {
    int? beforeIndex,
    int limit = 50,
  }) => gateway.turns(sessionId, beforeIndex: beforeIndex, limit: limit);

  @override
  Stream<Turn> watchTurns(String sessionId) {
    late final StreamController<Turn> controller;
    StreamSubscription<Turn>? remoteSub;
    StreamSubscription<Turn>? localSub;
    controller = StreamController<Turn>(
      onListen: () {
        remoteSub = gateway.watchTurns(sessionId).listen(
          controller.add,
          onError: controller.addError,
        );
        localSub = _localTurns.stream
            .where((t) => t.sessionId == sessionId)
            .listen(controller.add);
      },
      onCancel: () async {
        await remoteSub?.cancel();
        await localSub?.cancel();
      },
    );
    return controller.stream;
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
    final backend = api;
    final Turn turn;
    if (backend != null && replyToTurnId == null) {
      turn = await backend.uploadSessionTurn(
        sessionId,
        wavBytes,
        filename: filename,
      );
    } else {
      VtransApiClient.validateWavBytes(wavBytes);
      final duration = WavCodec.estimateDurationSeconds(wavBytes) ?? 1.0;
      final meta = await _loadInsertContext(sessionId);
      final cleaned = transcript?.trim();
      final preferred = (sourceLang ?? meta.langLock ?? 'vi') == 'en'
          ? 'en'
          : 'vi';

      if (cleaned == null || cleaned.isEmpty) {
        turn = await gateway.createTurn(
          sessionId: sessionId,
          idx: meta.nextIdx,
          deviceId: 'app-mic',
          speakerId: meta.selfSpeakerId,
          srcLang: preferred,
          tgtLang: preferred == 'en' ? 'vi' : 'en',
          lidMethod: 'heuristic',
          durationS: double.parse(duration.toStringAsFixed(2)),
          mode: meta.translateMode,
          status: 'no_speech',
          error: WavCodec.isSilentWav(wavBytes)
              ? 'no_speech'
              : 'speech_recognition_unavailable',
          replyToTurnId: replyToTurnId,
        );
      } else {
        final srcLang = LanguageDetector.detect(
          cleaned,
          preferredLang: preferred,
        );
        final tgtLang = srcLang == 'en' ? 'vi' : 'en';
        final hits = GlossaryMatcher.findHits(cleaned, srcLang, meta.glossary);
        final sw = Stopwatch()..start();
        final translated = await _translator.translate(
          text: cleaned,
          sourceLang: srcLang,
          targetLang: tgtLang,
          glossary: meta.glossary,
        );
        sw.stop();
        turn = await gateway.createTurn(
          sessionId: sessionId,
          idx: meta.nextIdx,
          deviceId: 'app-mic',
          speakerId: meta.selfSpeakerId,
          srcLang: srcLang,
          tgtLang: tgtLang,
          lidMethod: 'heuristic',
          durationS: double.parse(duration.toStringAsFixed(2)),
          asrText: cleaned,
          translation: translated?.text,
          mode: meta.translateMode,
          glossaryHits: hits,
          tMtMs: translated?.latencyMs,
          tTotalMs: sw.elapsedMilliseconds,
          status: translated != null ? 'ok' : 'error',
          error: translated == null ? 'translation_unavailable' : null,
          replyToTurnId: replyToTurnId,
        );
      }
    }
    if (!_localTurns.isClosed) {
      _localTurns.add(turn);
    }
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
    final meta = await _loadInsertContext(sessionId);
    final preferred = (sourceLang ?? meta.langLock ?? 'vi') == 'en'
        ? 'en'
        : 'vi';
    final srcLang = LanguageDetector.detect(cleaned, preferredLang: preferred);
    final tgtLang = srcLang == 'en' ? 'vi' : 'en';
    final hits = GlossaryMatcher.findHits(cleaned, srcLang, meta.glossary);
    final sw = Stopwatch()..start();
    final translated = await _translator.translate(
      text: cleaned,
      sourceLang: srcLang,
      targetLang: tgtLang,
      glossary: meta.glossary,
    );
    sw.stop();

    final turn = await gateway.createTurn(
      sessionId: sessionId,
      idx: meta.nextIdx,
      deviceId: 'app-reply',
      speakerId: meta.selfSpeakerId,
      srcLang: srcLang,
      tgtLang: tgtLang,
      lidMethod: 'heuristic',
      asrText: cleaned,
      translation: translated?.text,
      mode: meta.translateMode,
      glossaryHits: hits,
      tMtMs: translated?.latencyMs,
      tTotalMs: sw.elapsedMilliseconds,
      status: translated != null ? 'ok' : 'error',
      error: translated == null ? 'translation_unavailable' : null,
      replyToTurnId: replyToTurnId,
    );
    if (!_localTurns.isClosed) {
      _localTurns.add(turn);
    }
    return turn;
  }

  Future<
    ({
      int nextIdx,
      String? selfSpeakerId,
      String? langLock,
      String translateMode,
      List<GlossaryTerm> glossary,
    })
  >
  _loadInsertContext(String sessionId) async {
    final results = await Future.wait([
      gateway.turns(sessionId, limit: 1),
      gateway.speakers(),
      gateway.sessions(),
      gateway.glossary(),
    ]);
    final latestTurns = results[0] as List<Turn>;
    final speakers = results[1] as List<Speaker>;
    final sessions = results[2] as List<Session>;
    final terms = results[3] as List<GlossaryTerm>;
    final session = sessions.where((s) => s.id == sessionId).firstOrNull;
    final me = speakers.where(identity.matches).firstOrNull;
    final nextIdx = (latestTurns.isEmpty ? 0 : latestTurns.last.idx) + 1;
    return (
      nextIdx: nextIdx,
      selfSpeakerId: me?.id,
      langLock: session?.langLock,
      translateMode: session?.translateMode ?? 'glossary_history',
      glossary: terms,
    );
  }

  @override
  Future<void> deleteTurn(String turnId) => gateway.deleteTurn(turnId);

  @override
  Future<Uri?> signAudioUrl(Turn turn) async {
    final path = turn.audioPath?.trim();
    if (path == null || path.isEmpty) return null;
    return gateway.signAudioUrl(path);
  }

  @override
  Future<HealthStatus> checkHealth() => _requireApi().healthz();

  @override
  Future<List<GlossaryTerm>> glossary() => gateway.glossary();

  @override
  Future<GlossaryTerm> createGlossaryTerm({
    String? abbreviation,
    required String en,
    required String vi,
  }) => gateway.createGlossaryTerm(
    abbreviation: abbreviation,
    en: en,
    vi: vi,
  );

  @override
  Future<GlossaryTerm> updateGlossaryTerm(
    int id, {
    String? abbreviation,
    required String en,
    required String vi,
  }) => gateway.updateGlossaryTerm(
    id,
    abbreviation: abbreviation,
    en: en,
    vi: vi,
  );

  @override
  Future<void> deleteGlossaryTerm(int id) => gateway.deleteGlossaryTerm(id);

  @override
  Future<List<Turn>> searchTurns(String query, {String? sessionId}) =>
      gateway.searchTurns(query, sessionId: sessionId);

  @override
  Future<void> dispose() async {
    if (_ownsTranslator) {
      _translator.dispose();
    }
    await _localTurns.close();
  }
}
