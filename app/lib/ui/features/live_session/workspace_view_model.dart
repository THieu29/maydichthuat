import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/workspace_repository.dart';
import '../../../data/services/vtrans_api_client.dart';
import '../../../domain/meeting_minutes.dart';
import '../../../domain/models/audio_translation_result.dart';
import '../../../domain/models/models.dart';
import '../../../domain/turn_feed_merger.dart';
import '../../../domain/wav_codec.dart';

final class WorkspaceViewModel extends ChangeNotifier {
  WorkspaceViewModel(this._repository);
  static const Duration deviceOnlineWindow = Duration(minutes: 2);

  WorkspaceRepository _repository;
  WorkspaceRepository get repository => _repository;
  List<Session> sessions = [];
  List<Device> devices = [];
  List<Speaker> speakers = [];
  Set<String> attachedSpeakerIds = const {};
  List<GlossaryTerm> glossary = [];
  List<Turn> turns = [];
  final Map<String, ({String sessionId, Uint8List bytes})> _localTurnAudio = {};
  final Map<String, WaveformData> _waveformCache = {};
  final Map<String, ({String name, String role})> _preservedTurnSpeakers = {};
  String? sessionId;
  String? selectedTurnId;
  String? playingTurnId;
  double playbackProgress = 0.0;
  Uri? activeAudioUri;
  HealthStatus? lastHealth;
  bool loading = false, failed = false, hasOlder = false, loadingOlder = false;
  Object? lastError;
  StreamSubscription<Turn>? _subscription;
  int _generation = 0;
  bool _disposed = false;
  Session? get session => sessions.where((s) => s.id == sessionId).firstOrNull;
  Device? get activeDevice =>
      devices.where((d) => d.activeSessionId == sessionId).firstOrNull;
  bool isDeviceConnected({DateTime? now}) {
    final device = activeDevice;
    final seen = device?.lastSeen;
    if (device == null || seen == null) return false;
    final diff = (now ?? DateTime.now()).toUtc().difference(seen.toUtc());
    return diff <= deviceOnlineWindow;
  }

  Uint8List? localAudio(String turnId) => _localTurnAudio[turnId]?.bytes;

  WaveformData waveformForTurn(Turn turn) {
    final cached = _waveformCache[turn.id];
    if (cached != null) return cached;
    final bytes = _localTurnAudio[turn.id]?.bytes;
    final extracted = bytes != null ? WavCodec.extractWaveform(bytes) : null;
    final waveform =
        extracted ??
        WavCodec.buildPreviewWaveform(
          seed: '${turn.id}:${turn.idx}',
          durationSeconds: turn.durationS,
        );
    _waveformCache[turn.id] = waveform;
    return waveform;
  }

  bool hasPlayableAudio(Turn turn) =>
      _localTurnAudio.containsKey(turn.id) ||
      (!repository.isDemo && (turn.audioPath?.trim().isNotEmpty ?? false));

  Turn? get selectedTurn =>
      turns.where((t) => t.id == selectedTurnId).firstOrNull;
  Turn? turnById(String? id) =>
      id == null ? null : turns.where((t) => t.id == id).firstOrNull;
  Speaker? speaker(String? id) => speakers.where((s) => s.id == id).firstOrNull;

  SpeakerIdentity get identity => repository.identity;

  Future<void> setMySpeaker(String? id) async {
    if (id != null) {
      final candidate = speaker(id);
      if (candidate == null || !identity.owns(candidate)) {
        throw const VtransApiException(VtransErrorCode.notFound);
      }
    }
    final target = repository;
    await target.setMySpeaker(id);
    if (!_disposed && target == repository) notifyListeners();
  }

  Turn _withPreservedSpeaker(Turn turn) {
    if (turn.speakerId == null &&
        turn.speakerName == null &&
        turn.speakerRole == null) {
      final snap = _preservedTurnSpeakers[turn.id];
      if (snap != null) {
        return Turn.fromJson({
          ...turn.toJson(),
          'speaker_name': snap.name,
          'speaker_role': snap.role,
        });
      }
    }
    return turn;
  }

  void selectTurn(String? id) {
    selectedTurnId = id;
    notifyListeners();
  }

  Future<void> useRepository(WorkspaceRepository next) async {
    if (identical(_repository, next)) return;
    await _subscription?.cancel();
    _subscription = null;
    _repository = next;
    _localTurnAudio.clear();
    _waveformCache.clear();
    _preservedTurnSpeakers.clear();
    sessionId = null;
    selectedTurnId = null;
    playingTurnId = null;
    playbackProgress = 0.0;
    activeAudioUri = null;
    turns = [];
    sessions = [];
    devices = [];
    speakers = [];
    attachedSpeakerIds = const {};
    await refresh();
  }

  Future<void> refresh({String? selectSession}) async {
    final generation = ++_generation;
    loading = true;
    failed = false;
    lastError = null;
    notifyListeners();
    await _subscription?.cancel();
    try {
      final nextSessions = await repository.sessions();
      final nextDevices = await repository.devices();
      final nextSpeakers = await repository.speakers();
      final terms = await repository.glossary();
      if (_disposed || generation != _generation) return;
      final preferred =
          selectSession ??
          sessionId ??
          nextDevices
              .where((d) => d.activeSessionId != null)
              .firstOrNull
              ?.activeSessionId;
      final id = nextSessions.any((s) => s.id == preferred)
          ? preferred
          : nextSessions.firstOrNull?.id;
      sessions = nextSessions;
      devices = nextDevices;
      speakers = nextSpeakers;
      glossary = terms;
      if (id != sessionId) {
        turns = [];
        selectedTurnId = null;
        playingTurnId = null;
        playbackProgress = 0.0;
        activeAudioUri = null;
      }
      sessionId = id;
      final buffered = <Turn>[];
      var catchingUp = true;
      if (id != null) {
        attachedSpeakerIds = await repository.sessionSpeakerIds(id);
        if (_disposed || generation != _generation) return;
        _subscription = repository
            .watchTurns(id)
            .listen(
              (turn) {
                if (_disposed || generation != _generation) return;
                if (catchingUp) {
                  buffered.add(turn);
                  return;
                }
                turns = TurnFeedMerger.upsert(
                  turns,
                  _withPreservedSpeaker(turn),
                );
                notifyListeners();
              },
              onError: (Object error) {
                if (!_disposed && generation == _generation) {
                  lastError = error;
                  failed = true;
                  notifyListeners();
                }
              },
            );
        final rows = await repository.turns(id);
        if (_disposed || generation != _generation) return;
        turns = TurnFeedMerger.merge(
          rows.map(_withPreservedSpeaker),
          buffered.map(_withPreservedSpeaker),
        );
        hasOlder = rows.length == 50;
      } else {
        attachedSpeakerIds = const {};
        turns = [];
        hasOlder = false;
      }
      catchingUp = false;
    } on Object catch (error) {
      if (!_disposed && generation == _generation) {
        failed = true;
        lastError = error;
      }
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadOlder() async {
    if (!hasOlder || loadingOlder || turns.isEmpty || sessionId == null) return;
    final generation = _generation;
    loadingOlder = true;
    notifyListeners();
    try {
      final older = await repository.turns(
        sessionId!,
        beforeIndex: turns.first.idx,
      );
      if (!_disposed && generation == _generation) {
        turns = TurnFeedMerger.merge(older.map(_withPreservedSpeaker), turns);
        hasOlder = older.length == 50;
      }
    } on Object catch (error) {
      if (!_disposed) {
        lastError = error;
        failed = true;
      }
    } finally {
      if (!_disposed) {
        loadingOlder = false;
        notifyListeners();
      }
    }
  }

  Future<HealthStatus> checkHealth() async {
    final status = await repository.checkHealth();
    lastHealth = status;
    if (!_disposed) notifyListeners();
    return status;
  }

  Future<AudioTranslationResult> importAudio(
    String name,
    Uint8List bytes, {
    String locale = 'vi',
  }) async {
    final target = repository;
    final id = sessionId!;
    final result = await target.audioApi!.importAudio(
      id,
      name,
      bytes,
      locale: locale,
    );
    if (!_disposed && target == repository && id == sessionId) {
      for (final segment in result.segments) {
        turns = TurnFeedMerger.upsert(turns, segment.turn);
      }
      if (result.summary.isNotEmpty || result.minutesMd.isNotEmpty) {
        sessions = [
          for (final s in sessions)
            s.id == id
                ? Session.fromJson({
                    ...s.toJson(),
                    if (result.summary.isNotEmpty) 'summary': result.summary,
                    if (result.minutesMd.isNotEmpty)
                      'minutes_md': result.minutesMd,
                    'summarized_at': result.generatedAt
                        .toUtc()
                        .toIso8601String(),
                  })
                : s,
        ];
      }
      notifyListeners();
    }
    return result;
  }

  Future<Turn> uploadTurnAudio(
    List<int> wavBytes, {
    String filename = 'turn.wav',
    String? transcript,
    String? sourceLang,
    String? replyToTurnId,
  }) async {
    final id = sessionId;
    if (id == null) {
      throw const VtransApiException(VtransErrorCode.notFound, statusCode: 404);
    }
    final target = repository;
    final turn = await target.uploadTurnAudio(
      id,
      wavBytes,
      filename: filename,
      transcript: transcript,
      sourceLang: sourceLang,
      replyToTurnId: replyToTurnId,
    );
    if (_disposed || target != repository || id != sessionId) return turn;
    final raw = Uint8List.fromList(wavBytes);
    _localTurnAudio[turn.id] = (sessionId: turn.sessionId, bytes: raw);
    _waveformCache.remove(turn.id);
    if (!_disposed) {
      turns = TurnFeedMerger.upsert(turns, turn);
      notifyListeners();
    }
    return turn;
  }

  Future<Turn> createReplyTurn({
    required String text,
    required String replyToTurnId,
    String? sourceLang,
  }) async {
    final id = sessionId;
    if (id == null) {
      throw const VtransApiException(VtransErrorCode.notFound, statusCode: 404);
    }
    final reply = await repository.createReplyTurn(
      sessionId: id,
      text: text,
      replyToTurnId: replyToTurnId,
      sourceLang: sourceLang,
    );
    if (!_disposed) {
      turns = TurnFeedMerger.upsert(turns, reply);
      notifyListeners();
    }
    return reply;
  }

  Future<void> deleteTurn(String turnId) async {
    await repository.deleteTurn(turnId);
    _localTurnAudio.remove(turnId);
    _waveformCache.remove(turnId);
    _preservedTurnSpeakers.remove(turnId);
    if (selectedTurnId == turnId) {
      selectedTurnId = null;
    }
    if (playingTurnId == turnId) {
      playingTurnId = null;
      playbackProgress = 0.0;
      activeAudioUri = null;
    }
    turns = [
      for (final t in turns)
        if (t.id != turnId)
          if (t.replyToTurnId == turnId)
            Turn.fromJson({...t.toJson(), 'reply_to_turn_id': null})
          else
            t,
    ];
    if (!_disposed) notifyListeners();
  }

  Future<Speaker> createSpeaker({
    required String name,
    required String role,
    required String lang,
  }) async {
    final created = await repository.createSpeaker(
      name: name,
      role: role,
      lang: lang,
    );
    await refresh();
    return created;
  }

  Future<void> deleteSpeaker(String speakerId) async {
    final deleted = speaker(speakerId);
    if (deleted != null) {
      for (final t in turns) {
        if (t.speakerId == speakerId) {
          _preservedTurnSpeakers[t.id] = (
            name: deleted.name,
            role: deleted.role,
          );
        }
      }
    }
    await repository.deleteSpeaker(speakerId);
    await refresh();
  }

  Future<void> attachSpeaker(
    String speakerId, {
    String? targetSessionId,
  }) async {
    final id = targetSessionId ?? sessionId;
    if (id == null) {
      throw const VtransApiException(VtransErrorCode.notFound, statusCode: 404);
    }
    await repository.attachSpeaker(id, speakerId);
    if (id == sessionId) {
      attachedSpeakerIds = await repository.sessionSpeakerIds(id);
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> armDeviceEnrollment(String deviceId, String? speakerId) async {
    await repository.armDeviceEnrollment(deviceId, speakerId);
    await refresh();
  }

  Future<EnrollmentResult> enrollSpeakerAudio(
    String speakerId,
    List<int> wavBytes, {
    String filename = 'enroll.wav',
  }) async {
    final result = await repository.enrollSpeakerAudio(
      speakerId,
      wavBytes,
      filename: filename,
    );
    await refresh();
    return result;
  }

  Future<void> deleteSessions(List<String> ids) async {
    if (ids.isEmpty) return;
    await repository.deleteSessions(ids);
    final deletedSet = ids.toSet();
    final removedTurnIds = _localTurnAudio.entries
        .where((e) => deletedSet.contains(e.value.sessionId))
        .map((e) => e.key)
        .toList();
    for (final turnId in removedTurnIds) {
      _localTurnAudio.remove(turnId);
      _waveformCache.remove(turnId);
    }
    if (sessionId != null && ids.contains(sessionId)) {
      sessionId = null;
      selectedTurnId = null;
      playingTurnId = null;
      playbackProgress = 0.0;
      activeAudioUri = null;
      turns = [];
    }
    await refresh();
  }

  Future<Session> generateAndSaveMinutes(
    String targetSessionId, {
    String locale = 'vi',
  }) async {
    final target = sessions.where((s) => s.id == targetSessionId).firstOrNull;
    if (target == null) {
      throw const VtransApiException(VtransErrorCode.notFound, statusCode: 404);
    }
    final source = repository;
    final serverResult = await source.generateServerMinutes(
      targetSessionId,
      locale: locale,
    );
    final Session saved;
    if (serverResult != null) {
      saved = Session.fromJson({
        ...target.toJson(),
        'summary': serverResult.summary,
        'minutes_md': serverResult.minutesMd,
        'summarized_at': serverResult.summarizedAt.toUtc().toIso8601String(),
      });
    } else {
      final sessionSpeakers = speakers;
      final sessionTurns = <Turn>[];
      int? beforeIndex;
      while (true) {
        final page = await source.turns(
          targetSessionId,
          beforeIndex: beforeIndex,
          limit: 500,
        );
        if (page.isEmpty) break;
        sessionTurns.addAll(page.map(_withPreservedSpeaker));
        // Both repositories return each page in ascending turn order.
        beforeIndex = page.first.idx;
      }
      final generated = MeetingMinutesGenerator.generate(
        session: target,
        turns: sessionTurns,
        speakers: sessionSpeakers,
        locale: locale,
      );
      saved = await source.saveSessionMinutes(
        sessionId: targetSessionId,
        summary: generated.summary,
        minutesMd: generated.minutesMd,
        summarizedAt: generated.generatedAt,
      );
    }
    if (_disposed || !identical(source, repository)) return saved;
    sessions = [for (final s in sessions) s.id == saved.id ? saved : s];
    notifyListeners();
    return saved;
  }

  Future<Session> clearSessionMinutes(String targetSessionId) async {
    final source = repository;
    final updated = await source.clearSessionMinutes(targetSessionId);
    if (_disposed || !identical(source, repository)) return updated;
    sessions = [for (final s in sessions) s.id == updated.id ? updated : s];
    notifyListeners();
    return updated;
  }

  Future<GlossaryTerm> createGlossaryTerm({
    String? abbreviation,
    required String en,
    required String vi,
  }) async {
    final source = repository;
    final created = await source.createGlossaryTerm(
      abbreviation: abbreviation,
      en: en,
      vi: vi,
    );
    if (_disposed || !identical(source, repository)) return created;
    glossary = [created, ...glossary];
    notifyListeners();
    return created;
  }

  Future<GlossaryTerm> updateGlossaryTerm(
    int id, {
    String? abbreviation,
    required String en,
    required String vi,
  }) async {
    final source = repository;
    final updated = await source.updateGlossaryTerm(
      id,
      abbreviation: abbreviation,
      en: en,
      vi: vi,
    );
    if (_disposed || !identical(source, repository)) return updated;
    glossary = [
      for (final t in glossary)
        if (t.id == id) updated else t,
    ];
    notifyListeners();
    return updated;
  }

  Future<void> deleteGlossaryTerm(int id) async {
    final source = repository;
    await source.deleteGlossaryTerm(id);
    if (_disposed || !identical(source, repository)) return;
    glossary = glossary.where((t) => t.id != id).toList();
    notifyListeners();
  }

  void updateAudioProgress(String turnId, double progress) {
    if (playingTurnId != turnId) return;
    final clamped = progress.clamp(0.0, 1.0);
    if ((clamped - playbackProgress).abs() < 0.01) return;
    playbackProgress = clamped;
    if (!_disposed) notifyListeners();
  }

  void finishAudioPlayback(String turnId) {
    if (playingTurnId != turnId) return;
    playingTurnId = null;
    playbackProgress = 0.0;
    activeAudioUri = null;
    if (!_disposed) notifyListeners();
  }

  Future<Uri?> toggleAudio(
    Turn turn, {
    double initialFraction = 0.0,
    Future<void> Function(Uri uri, double initialFraction)? onPlay,
    Future<void> Function(Uint8List wavBytes, double initialFraction)?
    onPlayBytes,
    Future<void> Function()? onStop,
  }) async {
    if (playingTurnId == turn.id) {
      await onStop?.call();
      playingTurnId = null;
      playbackProgress = 0.0;
      activeAudioUri = null;
      if (!_disposed) notifyListeners();
      return null;
    }
    await onStop?.call();
    final clamped = initialFraction.clamp(0.0, 1.0);
    final cached = _localTurnAudio[turn.id];
    if (cached != null && onPlayBytes != null) {
      playingTurnId = turn.id;
      playbackProgress = clamped;
      activeAudioUri = null;
      if (!_disposed) notifyListeners();
      try {
        await onPlayBytes(cached.bytes, clamped);
      } on Object {
        if (playingTurnId == turn.id) {
          playingTurnId = null;
          playbackProgress = 0.0;
          if (!_disposed) notifyListeners();
        }
        rethrow;
      }
      return null;
    }
    final uri = await repository.signAudioUrl(turn);
    if (uri == null) return null;
    if (onPlay != null) {
      await onPlay(uri, clamped);
    }
    playingTurnId = turn.id;
    playbackProgress = clamped;
    activeAudioUri = uri;
    if (!_disposed) notifyListeners();
    return uri;
  }

  Future<void> seekAudio(
    Turn turn,
    double fraction, {
    Future<void> Function(double fraction)? onSeek,
    Future<void> Function(Uri uri, double initialFraction)? onPlay,
    Future<void> Function(Uint8List wavBytes, double initialFraction)?
    onPlayBytes,
    Future<void> Function()? onStop,
  }) async {
    final clamped = fraction.clamp(0.0, 1.0);
    if (playingTurnId == turn.id) {
      playbackProgress = clamped;
      if (!_disposed) notifyListeners();
      await onSeek?.call(clamped);
      return;
    }
    await toggleAudio(
      turn,
      initialFraction: clamped,
      onPlay: onPlay,
      onPlayBytes: onPlayBytes,
      onStop: onStop,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
