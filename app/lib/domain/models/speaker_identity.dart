import 'speaker.dart';
import 'turn.dart';

/// A profile owner can manage many speakers. Only the selected one is "me".
class SpeakerIdentity {
  const SpeakerIdentity({required this.accountId, required this.speakerId})
    : _demo = false;
  const SpeakerIdentity.demo({this.speakerId}) : _demo = true, accountId = null;

  final String? accountId, speakerId;
  final bool _demo;

  bool owns(Speaker speaker) => _demo || speaker.owner == accountId;

  bool _legacySelf(String? role) => _demo
      ? Speaker.isSelfRole(role)
      : const {
          'self',
          'me',
          'tôi',
          'toi',
          'phía tôi',
          'phia toi',
        }.contains(role?.trim().toLowerCase());

  bool matches(Speaker speaker) =>
      owns(speaker) &&
      (speakerId != null ? speaker.id == speakerId : _legacySelf(speaker.role));

  bool isMine(Turn turn, Speaker? speaker) {
    if (speaker != null) return matches(speaker);
    if (turn.speakerId != null && speakerId != null) {
      return turn.speakerId == speakerId;
    }
    if (turn.deviceId == 'app-mic' || turn.deviceId == 'app-reply') return true;
    return speakerId == null && _legacySelf(turn.speakerRole);
  }
}
