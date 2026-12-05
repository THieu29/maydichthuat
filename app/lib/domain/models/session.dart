import 'json_fields.dart';

final class Session {
  const Session({
    required this.id,
    required this.owner,
    required this.title,
    required this.translateMode,
    required this.historyTurns,
    required this.langLock,
    required this.createdAt,
    required this.endedAt,
    this.summary,
    this.minutesMd,
    this.summarizedAt,
  });
  final String id;
  final String owner;
  final String title;
  final String translateMode;
  final int historyTurns;
  final String? langLock;
  final DateTime createdAt;
  final DateTime? endedAt;
  final String? summary;
  final String? minutesMd;
  final DateTime? summarizedAt;
  factory Session.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    if (j.string('title').length > 200) {
      throw const FormatException('Title too long');
    }
    return Session(
      id: j.string('id'),
      owner: j.string('owner'),
      title: j.string('title'),
      translateMode: j.string(
        'translate_mode',
        allowed: ['independent', 'glossary', 'glossary_history'],
      ),
      historyTurns: j.integer('history_turns', min: 0),
      langLock: j.optionalString('lang_lock', allowed: ['vi', 'en']),
      createdAt: j.date('created_at'),
      endedAt: j.optionalDate('ended_at'),
      summary: j.optionalString('summary'),
      minutesMd: j.optionalString('minutes_md'),
      summarizedAt: j.optionalDate('summarized_at'),
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'owner': owner,
    'title': title,
    'translate_mode': translateMode,
    'history_turns': historyTurns,
    'lang_lock': langLock,
    'created_at': createdAt.toIso8601String(),
    'ended_at': endedAt?.toIso8601String(),
    'summary': summary,
    'minutes_md': minutesMd,
    'summarized_at': summarizedAt?.toIso8601String(),
  };
}
