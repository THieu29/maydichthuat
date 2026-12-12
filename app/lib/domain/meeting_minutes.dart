import 'formal_translation_formatter.dart';
import 'models/models.dart';
import 'search_text.dart';

final class MeetingMinutes {
  MeetingMinutes({
    required this.summary,
    required this.minutesMd,
    required this.generatedAt,
    required this.validTurnCount,
    required List<List<String>> topTerms,
  }) : topTerms = List<List<String>>.unmodifiable(
         topTerms.map((pair) => List<String>.unmodifiable(pair)),
       );

  final String summary;
  final String minutesMd;
  final DateTime generatedAt;
  final int validTurnCount;
  final List<List<String>> topTerms;
}

abstract final class MeetingMinutesGenerator {
  // Use whitespace/punctuation boundaries instead of \b so Vietnamese diacritics match reliably.
  static final _actionPattern = RegExp(
    r'(?:^|[\s,.;:!?()])('
    r'cần|nên|sẽ|nhớ(?:\s+giữ)?|kiểm\s+tra(?:\s+lại)?|đo\s+lại|thử\s+lại|'
    r'cập\s+nhật|hoàn\s+thiện|bổ\s+sung|sửa\s+lại|chạy\s+mô\s+phỏng|gửi|'
    r'tuần\s+sau|buổi\s+sau|tiếp\s+theo|double-check|re-measure|re-run|'
    r'revise|verify|update|measure|check|should|need\s+to|will|must|next|'
    r'action|follow\s+up'
    r')(?=$|[\s,.;:!?()])',
    caseSensitive: false,
  );

  static final _viLeadingGreeting = RegExp(
    r'^(?:xin\s+chào|chào)\s+[^.!?,:;]{1,40}[.,!]\s*',
    caseSensitive: false,
  );
  static final _viLeadingFiller = RegExp(
    r'^(?:dạ\s+thưa\s+(?:thầy|cô|anh|chị|giảng\s+viên)|thưa\s+(?:thầy|cô|hội\s+đồng)|'
    r'dạ\s+vâng|dạ\s+đúng(?:\s+rồi)?(?:\s+ạ)?|dạ\s+em\s+ghi\s+lại(?:\s+rồi)?(?:\s+ạ)?|'
    r'vâng(?:\s+ạ)?|dạ(?:\s+rồi)?(?:\s+ạ)?|tốt\s+rồi|được\s+rồi|'
    r'trong\s+buổi\s+[^,]{1,80},)\s*[.,!:]?\s*',
    caseSensitive: false,
  );
  static final _enLeadingGreeting = RegExp(
    r'^(?:good\s+morning|good\s+afternoon|good\s+evening|hello|hi)\s+[^.!?,:;]{1,40}[.,!]\s*',
    caseSensitive: false,
  );
  static final _enLeadingFiller = RegExp(
    r'^(?:yes\s+sir|yes\s+ma\x27am|yes|sure|certainly|of\s+course|good|great|okay|ok|alright|'
    r'also|i\s+noted\s+it\s+down|for\s+today\x27?s\s+[^,]{1,80},)\s*[.,!:]?\s*',
    caseSensitive: false,
  );
  static final _viMidFiller = RegExp(
    r'(?:^|\s+)(?:giúp\s+thầy|giúp\s+em|cho\s+thầy\s+xem\s+trước|'
    r'thực\s+ra|thật\s+ra|về\s+cơ\s+bản|nói\s+chung\s+là|hãy)(?=$|[\s,.!?])',
    caseSensitive: false,
  );
  static final _viTrailingPolite = RegExp(
    r'\s+(?:nhé|nha|ạ)(?=$|[.,!?])',
    caseSensitive: false,
  );
  static final _enMidFiller = RegExp(
    r'\b(?:just|really|basically|actually|simply|essentially|generally|please)\b\s*',
    caseSensitive: false,
  );
  static final _numberPattern = RegExp(r'\d');

  static MeetingMinutes generate({
    required Session session,
    required List<Turn> turns,
    required List<Speaker> speakers,
    String locale = 'vi',
    DateTime? now,
  }) {
    final isVi = locale == 'vi';
    final generatedAt = (now ?? DateTime.now()).toUtc();
    final speakerById = {for (final s in speakers) s.id: s};
    final validTurns = turns
        .where(
          (t) =>
              t.status == 'ok' &&
              ((t.asrText?.trim().isNotEmpty ?? false) ||
                  (t.translation?.trim().isNotEmpty ?? false)),
        )
        .toList()
      ..sort((a, b) => a.idx.compareTo(b.idx));

    // Unique participants in order of first appearance (falling back to session roster).
    final participantLabels = <String>[];
    final seenParticipants = <String>{};
    for (final t in validTurns) {
      final label = _speakerLabel(t, speakerById, isVi: isVi);
      if (seenParticipants.add(label)) {
        participantLabels.add(label);
      }
    }

    // Technical glossary hit frequencies.
    final termCounts = <String, int>{};
    final termPair = <String, List<String>>{};
    for (final t in validTurns) {
      for (final hit in t.glossaryHits) {
        if (hit.length < 2) continue;
        final key = '${hit[0].toLowerCase()}::${hit[1].toLowerCase()}';
        termCounts[key] = (termCounts[key] ?? 0) + 1;
        termPair[key] = [hit[0], hit[1]];
      }
    }
    final rankedKeys = termCounts.keys.toList()
      ..sort((a, b) => termCounts[b]!.compareTo(termCounts[a]!));
    final topTerms = [
      for (final k in rankedKeys.take(10)) termPair[k]!,
    ];

    final actionTurns = _selectActionTurns(validTurns, isVi: isVi);
    final actionIds = {for (final t in actionTurns) t.id};
    final keyPointTurns = _selectKeyPointTurns(
      validTurns,
      speakerById: speakerById,
      actionIds: actionIds,
      isVi: isVi,
    );

    final summary = _buildConciseSummary(
      session: session,
      validTurns: validTurns,
      participantLabels: participantLabels,
      keyPointTurns: keyPointTurns,
      actionTurns: actionTurns,
      topTerms: topTerms,
      isVi: isVi,
    );

    final minutesMd = _buildFormalMinutes(
      session: session,
      validTurns: validTurns,
      speakerById: speakerById,
      participantLabels: participantLabels,
      actionTurns: actionTurns,
      topTerms: topTerms,
      generatedAt: generatedAt,
      isVi: isVi,
    );

    return MeetingMinutes(
      summary: summary,
      minutesMd: minutesMd,
      generatedAt: generatedAt,
      validTurnCount: validTurns.length,
      topTerms: topTerms,
    );
  }

  static String _buildConciseSummary({
    required Session session,
    required List<Turn> validTurns,
    required List<String> participantLabels,
    required List<Turn> keyPointTurns,
    required List<Turn> actionTurns,
    required List<List<String>> topTerms,
    required bool isVi,
  }) {
    if (validTurns.isEmpty) {
      return isVi
          ? 'Chưa có lượt nói hoàn tất cho "${session.title}".'
          : 'No completed turns for "${session.title}".';
    }

    final paragraphs = <String>[];
    final whoJoined = _joinNaturalList(participantLabels, isVi: isVi);
    paragraphs.add(
      isVi
          ? 'Cuộc họp về "${session.title}" có sự tham gia của $whoJoined.'
          : 'The discussion on "${session.title}" included $whoJoined.',
    );

    final keyClauses = <String>[];
    for (final t in keyPointTurns.take(4)) {
      final clause = _toNarrativeClause(
        _preferredText(t, isVi: isVi),
        isVi: isVi,
        keepTrailingPeriod: false,
      );
      if (clause.isNotEmpty) keyClauses.add(_lowercaseInitial(clause));
    }
    if (keyClauses.isNotEmpty) {
      final joined = _joinClausesIntoSentences(keyClauses, isVi: isVi);
      paragraphs.add(
        isVi ? 'Nội dung chính: $joined' : 'Key points: $joined',
      );
    }

    final actionClauses = <String>[];
    for (final t in actionTurns.take(4)) {
      final clause = _toNarrativeClause(
        _preferredText(t, isVi: isVi),
        isVi: isVi,
        keepTrailingPeriod: false,
      );
      if (clause.isNotEmpty) actionClauses.add(_lowercaseInitial(clause));
    }
    if (actionClauses.isNotEmpty) {
      final joined = _joinClausesIntoSentences(actionClauses, isVi: isVi);
      paragraphs.add(
        isVi ? 'Hướng xử lý tiếp theo: $joined' : 'Next steps: $joined',
      );
    } else if (topTerms.isNotEmpty) {
      final termsText = topTerms
          .take(5)
          .map(
            (p) => isVi
                ? GlossaryTerm.capitalizeFirst(p[0])
                : GlossaryTerm.capitalizeEnglishWords(p[1]),
          )
          .join(', ');
      paragraphs.add(
        isVi
            ? 'Thuật ngữ trọng tâm gồm $termsText.'
            : 'Focus areas covered $termsText.',
      );
    }

    return paragraphs.join('\n\n');
  }

  static String _buildFormalMinutes({
    required Session session,
    required List<Turn> validTurns,
    required Map<String, Speaker> speakerById,
    required List<String> participantLabels,
    required List<Turn> actionTurns,
    required List<List<String>> topTerms,
    required DateTime generatedAt,
    required bool isVi,
  }) {
    final doc = StringBuffer();
    doc.writeln(isVi ? 'BIÊN BẢN CUỘC HỌP' : 'MEETING MINUTES');
    doc.writeln(
      isVi ? 'Chủ đề: ${session.title}' : 'Topic: ${session.title}',
    );
    doc.writeln();

    // Section I
    doc.writeln(isVi ? 'I. THÔNG TIN CHUNG' : 'I. GENERAL INFORMATION');
    doc.writeln(
      isVi
          ? '- Thời gian hội thoại (UTC): ${_formatUtc(session.createdAt)}'
          : '- Conversation time (UTC): ${_formatUtc(session.createdAt)}',
    );
    doc.writeln(
      isVi
          ? '- Thời điểm lập biên bản (UTC): ${_formatUtc(generatedAt)}'
          : '- Minutes generated (UTC): ${_formatUtc(generatedAt)}',
    );
    doc.writeln(
      isVi
          ? '- Thành phần tham dự: ${participantLabels.isEmpty ? 'Chưa xác định' : participantLabels.join(', ')}'
          : '- Participants: ${participantLabels.isEmpty ? 'Unspecified' : participantLabels.join(', ')}',
    );
    doc.writeln();

    // Section II: Thematic narrative blocks instead of turn-by-turn transcript dump.
    doc.writeln(
      isVi
          ? 'II. NỘI DUNG THẢO LUẬN CHÍNH'
          : 'II. KEY DISCUSSION',
    );
    if (validTurns.isEmpty) {
      doc.writeln(
        isVi
            ? 'Chưa ghi nhận nội dung trao đổi.'
            : 'No discussion recorded.',
      );
    } else {
      final blocks = _groupIntoThematicBlocks(
        validTurns,
        speakerById: speakerById,
        isVi: isVi,
      );
      for (var i = 0; i < blocks.length; i++) {
        final block = blocks[i];
        final heading = _blockHeading(block, index: i, isVi: isVi);
        final narrative = _narrateBlock(
          block,
          speakerById: speakerById,
          isVi: isVi,
        );
        doc.writeln('${i + 1}. $heading');
        doc.writeln('   $narrative');
        if (i < blocks.length - 1) doc.writeln();
      }
    }
    doc.writeln();

    // Section III: Action items consolidated by speaker.
    doc.writeln(
      isVi
          ? 'III. KẾT LUẬN & CÔNG VIỆC TIẾP THEO'
          : 'III. CONCLUSIONS & ACTION ITEMS',
    );
    if (actionTurns.isEmpty) {
      doc.writeln(
        isVi
            ? '- Chưa phát sinh yêu cầu hoặc đầu việc cụ thể.'
            : '- No explicit action items were assigned.',
      );
    } else {
      final groupedActions = <String, List<String>>{};
      for (final t in actionTurns) {
        final sp = _speakerShort(t, speakerById, isVi: isVi);
        final clause = _toNarrativeClause(
          _preferredText(t, isVi: isVi),
          isVi: isVi,
          keepTrailingPeriod: false,
        );
        if (clause.isEmpty) continue;
        groupedActions.putIfAbsent(sp, () => []).add(_lowercaseInitial(clause));
      }
      if (groupedActions.isEmpty) {
        doc.writeln(
          isVi
              ? '- Chưa phát sinh yêu cầu hoặc đầu việc cụ thể.'
              : '- No explicit action items were assigned.',
        );
      } else {
        for (final entry in groupedActions.entries) {
          final merged = _joinClausesIntoSentences(entry.value, isVi: isVi);
          doc.writeln('- ${entry.key}: $merged');
        }
      }
    }

    if (topTerms.isNotEmpty) {
      doc.writeln();
      doc.writeln(
        isVi
            ? 'IV. THUẬT NGỮ CHUYÊN NGÀNH TRỌNG TÂM'
            : 'IV. KEY TERMINOLOGY',
      );
      final termLine = topTerms
          .take(10)
          .map((p) {
            final vi = GlossaryTerm.capitalizeFirst(p[0]);
            final en = GlossaryTerm.capitalizeEnglishWords(p[1]);
            return '$vi ($en)';
          })
          .join(', ');
      doc.writeln('$termLine.');
    }

    doc.writeln();
    doc.writeln(
      isVi
          ? 'Biên bản được tổng hợp tự động từ nội dung trao đổi trên VTrans.'
          : 'Minutes synthesized automatically from the VTrans discussion.',
    );

    return doc.toString().trim();
  }

  /// Groups deduplicated substantive turns into up to 4 coherent thematic blocks.
  static List<List<Turn>> _groupIntoThematicBlocks(
    List<Turn> validTurns, {
    required Map<String, Speaker> speakerById,
    required bool isVi,
  }) {
    final substantive = <Turn>[];
    final seenTokens = <Set<String>>[];

    for (var i = 0; i < validTurns.length; i++) {
      final t = validTurns[i];
      final preferred = _preferredText(t, isVi: isVi);
      final isQuestion = preferred.trimRight().endsWith('?');
      final nextIsAnswer =
          i + 1 < validTurns.length &&
          _speakerIdentityKey(validTurns[i + 1], speakerById) !=
              _speakerIdentityKey(t, speakerById) &&
          !_preferredText(validTurns[i + 1], isVi: isVi)
              .trimRight()
              .endsWith('?');
      // Skip prompt-only questions when the immediately following answer covers them.
      if (isQuestion && nextIsAnswer) continue;

      final clause = _toNarrativeClause(preferred, isVi: isVi);
      final tokens = _tokenSet(clause);
      if (_isNearDuplicate(tokens, seenTokens)) continue;
      seenTokens.add(tokens);
      substantive.add(t);
    }

    if (substantive.isEmpty) {
      substantive.add(validTurns.first);
    }

    // Target 2..4 thematic blocks depending on how many unique substantive points exist.
    final blockCount = substantive.length <= 2
        ? 1
        : substantive.length <= 4
        ? 2
        : substantive.length <= 7
        ? 3
        : 4;
    final perBlock = (substantive.length / blockCount).ceil();
    final blocks = <List<Turn>>[];
    for (var i = 0; i < substantive.length; i += perBlock) {
      final end = (i + perBlock).clamp(0, substantive.length);
      blocks.add(substantive.sublist(i, end));
    }
    return blocks;
  }

  static String _blockHeading(
    List<Turn> block, {
    required int index,
    required bool isVi,
  }) {
    final labels = <String>[];
    final seen = <String>{};
    for (final t in block) {
      for (final hit in t.glossaryHits) {
        if (hit.length < 2) continue;
        final text = isVi
            ? GlossaryTerm.capitalizeFirst(hit[0])
            : GlossaryTerm.capitalizeEnglishWords(hit[1]);
        final key = text.toLowerCase();
        if (seen.add(key)) {
          labels.add(text);
          if (labels.length >= 2) break;
        }
      }
      if (labels.length >= 2) break;
    }
    if (labels.isNotEmpty) {
      return labels.join(' & ');
    }
    return isVi
        ? 'Nội dung trao đổi phần ${index + 1}'
        : 'Discussion Part ${index + 1}';
  }

  static String _narrateBlock(
    List<Turn> block, {
    required Map<String, Speaker> speakerById,
    required bool isVi,
  }) {
    final parts = <String>[];
    for (final t in block.take(3)) {
      final who = _speakerShort(t, speakerById, isVi: isVi);
      final clause = _toNarrativeClause(
        _preferredText(t, isVi: isVi),
        isVi: isVi,
        keepTrailingPeriod: false,
      );
      if (clause.isEmpty) continue;
      final lowered = _lowercaseInitial(clause);
      parts.add(
        isVi ? '$who cho biết $lowered' : '$who noted that $lowered',
      );
    }
    if (parts.isEmpty) {
      return isVi ? 'Trao đổi nội dung liên quan.' : 'Covered related topics.';
    }
    return '${parts.join('. ')}.';
  }

  static String _formatUtc(DateTime dt) {
    final utc = dt.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${utc.year}-${two(utc.month)}-${two(utc.day)} '
        '${two(utc.hour)}:${two(utc.minute)}';
  }

  static String _joinNaturalList(List<String> items, {required bool isVi}) {
    if (items.isEmpty) return isVi ? 'chưa rõ thành viên' : 'unspecified participants';
    if (items.length == 1) return items.first;
    final conj = isVi ? ' và ' : ' and ';
    if (items.length == 2) return '${items[0]}$conj${items[1]}';
    return '${items.sublist(0, items.length - 1).join(', ')}$conj${items.last}';
  }

  static String _joinClausesIntoSentences(
    List<String> clauses, {
    required bool isVi,
  }) {
    if (clauses.isEmpty) return '';
    final normalized = <String>[];
    for (var i = 0; i < clauses.length; i++) {
      final trimmed = clauses[i].trim().replaceAll(RegExp(r'[.!;]+$'), '');
      if (trimmed.isEmpty) continue;
      normalized.add(i == 0 ? _capitalizeInitial(trimmed) : trimmed);
    }
    if (normalized.isEmpty) return '';
    return '${normalized.join('; ')}.';
  }

  static String _capitalizeInitial(String s) {
    if (s.isEmpty) return '';
    final it = s.runes.iterator;
    if (!it.moveNext()) return s;
    final ch = String.fromCharCode(it.current);
    return '${ch.toUpperCase()}${s.substring(ch.length)}';
  }

  static String _lowercaseInitial(String s) {
    if (s.isEmpty) return '';
    // Keep uppercase acronyms like SNR, LNA, PCB, FFT, I2S, AWGN intact.
    if (RegExp(r'^[A-Z0-9]{2,}\b').hasMatch(s)) return s;
    final it = s.runes.iterator;
    if (!it.moveNext()) return s;
    final ch = String.fromCharCode(it.current);
    return '${ch.toLowerCase()}${s.substring(ch.length)}';
  }

  static String _roleName(String role, bool isVi) {
    final trimmed = role.trim();
    return switch (trimmed.toLowerCase()) {
      'teacher' => isVi ? 'Giảng viên' : 'Lecturer',
      'student' => isVi ? 'Sinh viên' : 'Student',
      'other' => isVi ? 'Người nói' : 'Speaker',
      '' => isVi ? 'Người nói' : 'Speaker',
      _ => trimmed,
    };
  }

  static ({String? name, String? role, bool isSelf}) _resolveSpeakerMeta(
    Turn t,
    Map<String, Speaker> speakerById,
  ) {
    final sp = t.speakerId == null ? null : speakerById[t.speakerId!];
    final rawName = (sp?.name ?? t.speakerName)?.trim();
    final rawRole = (sp?.role ?? t.speakerRole)?.trim();
    final name = (rawName != null && rawName.isNotEmpty) ? rawName : null;
    final role = (rawRole != null && rawRole.isNotEmpty) ? rawRole : null;
    final isSelf =
        Speaker.isSelfRole(role) ||
        t.deviceId == 'app-mic' ||
        t.deviceId == 'app-reply';
    return (name: name, role: role, isSelf: isSelf);
  }

  static String _speakerIdentityKey(
    Turn t,
    Map<String, Speaker> speakerById,
  ) {
    final id = t.speakerId?.trim();
    if (id != null && id.isNotEmpty) return 'id:$id';
    final meta = _resolveSpeakerMeta(t, speakerById);
    if (meta.isSelf) return 'self:${meta.name ?? ''}';
    if (meta.name != null || meta.role != null) {
      return 'meta:${meta.name ?? ''}:${meta.role ?? ''}';
    }
    return 'turn:${t.id}';
  }

  static String _speakerLabel(
    Turn t,
    Map<String, Speaker> speakerById, {
    required bool isVi,
  }) {
    final meta = _resolveSpeakerMeta(t, speakerById);
    if (meta.name != null) {
      return meta.role != null
          ? '${meta.name} (${_roleName(meta.role!, isVi)})'
          : meta.name!;
    }
    if (meta.isSelf) return isVi ? 'Tôi' : 'Me';
    if (meta.role != null) return _roleName(meta.role!, isVi);
    return isVi ? 'Người nói' : 'Speaker';
  }

  static String _speakerShort(
    Turn t,
    Map<String, Speaker> speakerById, {
    required bool isVi,
  }) {
    final meta = _resolveSpeakerMeta(t, speakerById);
    if (meta.name != null) return meta.name!;
    if (meta.isSelf) return isVi ? 'Tôi' : 'Me';
    return isVi ? 'Người nói' : 'Speaker';
  }

  static String _preferredText(Turn t, {required bool isVi}) {
    final targetLang = isVi ? 'vi' : 'en';
    if (t.srcLang == targetLang && (t.asrText?.trim().isNotEmpty ?? false)) {
      return t.asrText!.trim();
    }
    final rawTranslation = t.translation?.trim();
    if (rawTranslation != null && rawTranslation.isNotEmpty) {
      return FormalTranslationFormatter.format(
        rawTranslation,
        targetLang: targetLang,
        sourceText: t.asrText,
        glossaryHits: t.glossaryHits,
      );
    }
    return t.asrText?.trim() ?? '';
  }

  /// Strips conversational fillers and first/second-person phrasing for formal synthesis.
  static String _toNarrativeClause(
    String raw, {
    required bool isVi,
    bool keepTrailingPeriod = true,
  }) {
    var text = _compressUtterance(raw, isVi: isVi);
    if (text.isEmpty) return '';

    if (isVi) {
      text = text
          .replaceFirst(RegExp(r'^ở\s+tầng\s+đầu\s+em\s+dùng\s+', caseSensitive: false), 'tầng đầu sử dụng ')
          .replaceFirst(RegExp(r'^em\s+cũng\s+', caseSensitive: false), 'cần ')
          .replaceFirst(RegExp(r'^em\s+nhớ\s+', caseSensitive: false), 'cần ')
          .replaceFirst(RegExp(r'^em\s+sẽ\s+', caseSensitive: false), '')
          .replaceFirst(RegExp(r'^em\s+dùng\s+', caseSensitive: false), 'dùng ')
          .replaceFirst(RegExp(r'^em\s+đặt\s+', caseSensitive: false), 'đặt ')
          .replaceFirst(RegExp(r'^tối\s+nay\s+em\s+', caseSensitive: false), 'tối nay ')
          .replaceAll(RegExp(r'\bem\s+nhớ\s+', caseSensitive: false), 'cần ')
          .replaceAll(RegExp(r'\bcho\s+thầy\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\b(?:em|tôi|mình)\b\s*', caseSensitive: false), '');
    } else {
      text = text
          .replaceFirst(RegExp(r'^tonight\s+i\s+will\s+', caseSensitive: false), 'tonight will ')
          .replaceFirst(RegExp(r'^i\s+will\s+', caseSensitive: false), 'will ')
          .replaceFirst(RegExp(r'^i\s+use\s+', caseSensitive: false), 'uses ')
          .replaceFirst(RegExp(r'^i\s+used\s+', caseSensitive: false), 'used ')
          .replaceFirst(RegExp(r'^i\s+placed\s+', caseSensitive: false), 'placed ')
          .replaceAll(RegExp(r'\bbefore\s+you\s+send\b', caseSensitive: false), 'before sending')
          .replaceAll(RegExp(r'\bsend\s+you\b', caseSensitive: false), 'send')
          .replaceAll(RegExp(r'\s+\b(?:sir|ma\x27am)\b', caseSensitive: false), '');
    }

    text = text
        .replaceAllMapped(RegExp(r'\s+([.,!?])'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (!keepTrailingPeriod) {
      text = text.replaceAll(RegExp(r'[.!;]+$'), '').trim();
    }
    if (text.isEmpty) return '';
    return _capitalizeInitial(text);
  }

  /// Applies caveman-compress prose reduction without touching terms, numbers, or negations.
  static String _compressUtterance(String raw, {required bool isVi}) {
    var text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return '';

    for (var pass = 0; pass < 4; pass++) {
      final before = text;
      if (isVi) {
        text = text.replaceFirst(_viLeadingGreeting, '');
        text = text.replaceFirst(_viLeadingFiller, '');
      } else {
        text = text.replaceFirst(_enLeadingGreeting, '');
        text = text.replaceFirst(_enLeadingFiller, '');
      }
      text = text.trim();
      if (text == before) break;
    }

    if (isVi) {
      text = text.replaceAll(_viTrailingPolite, '');
      text = text.replaceAll(_viMidFiller, ' ');
      text = text.replaceAll(RegExp(r'\bđể có thể\b', caseSensitive: false), 'để');
    } else {
      text = text.replaceAll(RegExp(r'\bin order to\b', caseSensitive: false), 'to');
      text = text.replaceAll(RegExp(r'\bmake sure to\b', caseSensitive: false), 'ensure');
      text = text.replaceAll(_enMidFiller, '');
    }

    text = text
        .replaceAllMapped(RegExp(r'\s+([.,!?])'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'([.,!?]){2,}'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'^[.,!?:;\s]+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (text.isEmpty) return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    return _capitalizeInitial(text);
  }

  static Set<String> _tokenSet(String text) => searchText(text)
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.length >= 2)
      .toSet();

  static bool _isNearDuplicate(Set<String> candidate, List<Set<String>> seen) {
    if (candidate.isEmpty) return false;
    for (final existing in seen) {
      final overlap = candidate.intersection(existing).length;
      final union = candidate.length + existing.length - overlap;
      if (union > 0 && overlap / union >= 0.65) return true;
    }
    return false;
  }

  static List<Turn> _selectActionTurns(
    List<Turn> validTurns, {
    required bool isVi,
  }) {
    final matched = <Turn>[];
    final seenTokens = <Set<String>>[];
    for (final t in validTurns) {
      final combined = '${t.asrText ?? ''} ${t.translation ?? ''}';
      if (!_actionPattern.hasMatch(combined)) continue;
      final compressed = _compressUtterance(
        _preferredText(t, isVi: isVi),
        isVi: isVi,
      );
      final tokens = _tokenSet(compressed);
      if (_isNearDuplicate(tokens, seenTokens)) continue;
      seenTokens.add(tokens);
      matched.add(t);
    }
    if (matched.length <= 6) return matched;
    return matched.sublist(matched.length - 6);
  }

  static List<Turn> _selectKeyPointTurns(
    List<Turn> validTurns, {
    required Map<String, Speaker> speakerById,
    required Set<String> actionIds,
    required bool isVi,
  }) {
    if (validTurns.isEmpty) return const [];

    final candidates = <Turn>[];
    final seenTokens = <Set<String>>[];

    for (var i = 0; i < validTurns.length; i++) {
      final t = validTurns[i];
      final preferred = _preferredText(t, isVi: isVi);
      final isQuestion = preferred.trimRight().endsWith('?');
      final nextIsAnswer =
          i + 1 < validTurns.length &&
          _speakerIdentityKey(validTurns[i + 1], speakerById) !=
              _speakerIdentityKey(t, speakerById) &&
          !_preferredText(validTurns[i + 1], isVi: isVi).trimRight().endsWith('?');

      // Skip prompt-only questions immediately answered in the next turn.
      if (isQuestion && nextIsAnswer) continue;

      // Exclude turns already placed in Action Items to avoid duplicate bullets.
      if (actionIds.contains(t.id)) continue;

      final compressed = _compressUtterance(preferred, isVi: isVi);
      final tokens = _tokenSet(compressed);
      if (_isNearDuplicate(tokens, seenTokens)) continue;
      seenTokens.add(tokens);
      candidates.add(t);
    }

    if (candidates.isEmpty) {
      // Fallback when every turn is a question or pure action item.
      for (final t in validTurns) {
        final tokens = _tokenSet(
          _compressUtterance(_preferredText(t, isVi: isVi), isVi: isVi),
        );
        if (_isNearDuplicate(tokens, seenTokens)) continue;
        seenTokens.add(tokens);
        candidates.add(t);
        if (candidates.length >= 6) break;
      }
    }

    if (candidates.length <= 4) return candidates;

    int score(Turn t) {
      final text = _preferredText(t, isVi: isVi);
      final nums = _numberPattern.allMatches(text).length;
      return t.glossaryHits.length * 3 + nums * 2;
    }

    final ranked = [...candidates]
      ..sort((a, b) => score(b).compareTo(score(a)));
    final picked = ranked.take(4).toList()
      ..sort((a, b) => a.idx.compareTo(b.idx));
    return picked;
  }
}
