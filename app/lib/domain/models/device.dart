import 'json_fields.dart';

final class Device {
  const Device({
    required this.id,
    required this.owner,
    required this.name,
    required this.activeSessionId,
    required this.enrollSpeakerId,
    required this.lastSeen,
  });
  final String id;
  final String? owner;
  final String? name;
  final String? activeSessionId;
  final String? enrollSpeakerId;
  final DateTime? lastSeen;
  factory Device.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    return Device(
      id: j.string('id'),
      owner: j.optionalString('owner'),
      name: j.optionalString('name'),
      activeSessionId: j.optionalString('active_session_id'),
      enrollSpeakerId: j.optionalString('enroll_speaker_id'),
      lastSeen: j.optionalDate('last_seen'),
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'owner': owner,
    'name': name,
    'active_session_id': activeSessionId,
    'enroll_speaker_id': enrollSpeakerId,
    'last_seen': lastSeen?.toIso8601String(),
  };
}
