import '../../domain/models/models.dart';
import '../services/vtrans_api_client.dart';

abstract interface class DeviceSessionRepository {
  Future<List<Session>> sessions();
  Future<List<Device>> devices();
  Future<List<Speaker>> speakers();
  Future<Set<String>> sessionSpeakerIds(String sessionId);
  Future<Session> saveSession({
    String? id,
    required String title,
    required String mode,
    required int historyTurns,
    String? langLock,
  });
  Future<void> deleteSessions(List<String> sessionIds);
  Future<Session> saveSessionMinutes({
    required String sessionId,
    required String summary,
    required String minutesMd,
    required DateTime summarizedAt,
  });
  Future<Session> clearSessionMinutes(String sessionId);
  Future<SessionMinutesResult?> generateServerMinutes(
    String sessionId, {
    String locale = 'vi',
  });
  Future<Speaker> createSpeaker({
    required String name,
    required String role,
    required String lang,
  });
  Future<void> deleteSpeaker(String speakerId);
  Future<void> attachSpeaker(String sessionId, String speakerId);
  Future<void> bindDevice(String deviceId, String? sessionId);
  Future<void> armDeviceEnrollment(String deviceId, String? speakerId);
  Future<EnrollmentResult> enrollSpeakerAudio(
    String speakerId,
    List<int> wavBytes, {
    String filename = 'enroll.wav',
  });
}

abstract interface class TurnRepository {
  Future<List<Turn>> turns(
    String sessionId, {
    int? beforeIndex,
    int limit = 50,
  });
  Stream<Turn> watchTurns(String sessionId);
  Future<Turn> uploadTurnAudio(
    String sessionId,
    List<int> wavBytes, {
    String filename = 'turn.wav',
    String? transcript,
    String? sourceLang,
    String? replyToTurnId,
  });
  Future<Turn> createReplyTurn({
    required String sessionId,
    required String text,
    required String replyToTurnId,
    String? sourceLang,
  });
  Future<void> deleteTurn(String turnId);
  Future<Uri?> signAudioUrl(Turn turn);
  Future<HealthStatus> checkHealth();
}

abstract interface class GlossarySearchRepository {
  Future<List<GlossaryTerm>> glossary();
  Future<GlossaryTerm> createGlossaryTerm({
    String? abbreviation,
    required String en,
    required String vi,
  });
  Future<GlossaryTerm> updateGlossaryTerm(
    int id, {
    String? abbreviation,
    required String en,
    required String vi,
  });
  Future<void> deleteGlossaryTerm(int id);
  Future<List<Turn>> searchTurns(String query, {String? sessionId});
}

abstract class WorkspaceRepository
    implements
        DeviceSessionRepository,
        TurnRepository,
        GlossarySearchRepository {
  bool get isDemo;
  SpeakerIdentity get identity;
  Future<void> setMySpeaker(String? id);
  bool get canTranslateAudioFile => false;
  VtransApiClient? get audioApi => null;
  VtransApiClient? get localAudioApi => null;
  Future<void> dispose();
}
