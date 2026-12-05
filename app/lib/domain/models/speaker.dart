import 'json_fields.dart';

final class Speaker {
  const Speaker({
    required this.id,
    required this.owner,
    required this.name,
    required this.role,
    required this.lang,
    required this.embModel,
    required this.enrollSeconds,
    required this.createdAt,
  });
  final String id;
  final String owner;
  final String name;
  final String role;
  final String lang;
  final String? embModel;
  final double enrollSeconds;
  final DateTime createdAt;
  factory Speaker.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    if (j.string('name').length > 100) {
      throw const FormatException('Name too long');
    }
    final role = j.string('role').trim();
    if (role.isEmpty || role.length > 60) {
      throw const FormatException('Invalid role');
    }
    return Speaker(
      id: j.string('id'),
      owner: j.string('owner'),
      name: j.string('name'),
      role: role,
      lang: j.string('lang', allowed: ['vi', 'en', 'auto']),
      embModel: j.optionalString('emb_model'),
      enrollSeconds: j.number('enroll_seconds') ?? 0,
      createdAt: j.date('created_at'),
    );
  }

  static const Set<String> _selfRoles = {
    'student',
    'sinh viên',
    'sinh vien',
    'tôi',
    'toi',
    'phía tôi',
    'phia toi',
    'me',
    'self',
  };

  static const Set<String> _teacherRoles = {
    'teacher',
    'giảng viên',
    'giang vien',
    'thầy',
    'thay',
    'thầy giáo',
    'thay giao',
    'cô giáo',
    'co giao',
    'giáo viên',
    'giao vien',
    'lecturer',
    'professor',
    'advisor',
    'gvhd',
  };

  static bool isSelfRole(String? role) =>
      role != null && _selfRoles.contains(role.trim().toLowerCase());

  static bool isTeacherRole(String? role) =>
      role != null && _teacherRoles.contains(role.trim().toLowerCase());
  Map<String, dynamic> toJson() => {
    'id': id,
    'owner': owner,
    'name': name,
    'role': role,
    'lang': lang,
    'emb_model': embModel,
    'enroll_seconds': enrollSeconds,
    'created_at': createdAt.toIso8601String(),
  };
}
