import 'json_fields.dart';

final class GlossaryTerm {
  GlossaryTerm({
    required this.id,
    required this.vi,
    required this.en,
    required List<String> aliasesVi,
    required List<String> aliasesEn,
    this.abbr,
    required this.category,
    required this.note,
    this.owner,
  }) : aliasesVi = List<String>.unmodifiable(aliasesVi),
       aliasesEn = List<String>.unmodifiable(aliasesEn);

  final int id;
  final String vi;
  final String en;
  final List<String> aliasesVi;
  final List<String> aliasesEn;
  final String? abbr;
  final String? category;
  final String? note;
  final String? owner;

  static const int maxAbbrLength = 32;
  static const int maxTermLength = 120;
  static final RegExp _abbrCharPattern = RegExp(r'[A-Z0-9]');

  /// Uppercases the first Unicode character while preserving technical casing after it.
  static String capitalizeFirst(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final iterator = trimmed.runes.iterator;
    if (!iterator.moveNext()) return trimmed;
    final first = String.fromCharCode(iterator.current).toUpperCase();
    final restOffset = String.fromCharCode(iterator.current).length;
    return '$first${trimmed.substring(restOffset)}';
  }

  static final RegExp _wordTokenPattern = RegExp(r'[^\s\-/()]+');
  static final RegExp _unitPrefixMixedCasePattern = RegExp(
    r'^[a-z].*[A-Z]',
  );

  /// Title-cases every word in an English term while keeping unit prefixes like dB/kHz intact.
  static String capitalizeEnglishWords(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceAllMapped(_wordTokenPattern, (match) {
      final token = match.group(0)!;
      if (_unitPrefixMixedCasePattern.hasMatch(token)) return token;
      return capitalizeFirst(token);
    });
  }

  /// Validates and trims user input for adding a glossary term.
  static ({String? abbr, String en, String vi}) validateInput({
    String? abbreviation,
    required String en,
    required String vi,
  }) {
    final cleanAbbr = abbreviation?.trim();
    final normalizedAbbr = (cleanAbbr == null || cleanAbbr.isEmpty)
        ? null
        : cleanAbbr;
    if (normalizedAbbr != null && normalizedAbbr.length > maxAbbrLength) {
      throw const FormatException('Abbreviation must be at most 32 characters');
    }
    final cleanEn = en.trim();
    final cleanVi = vi.trim();
    if (cleanEn.isEmpty ||
        cleanEn.length > maxTermLength ||
        cleanVi.isEmpty ||
        cleanVi.length > maxTermLength) {
      throw const FormatException('Terms must be 1 to 120 characters');
    }
    return (abbr: normalizedAbbr, en: cleanEn, vi: cleanVi);
  }

  /// Resolves an explicit [abbr] or an acronym/code token from English/Vietnamese aliases.
  String? get displayAbbreviation {
    final explicit = abbr?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    final enLower = en.trim().toLowerCase();
    for (final raw in <String>[...aliasesEn, ...aliasesVi]) {
      final candidate = raw.trim();
      if (candidate.isEmpty || candidate.length > 16) continue;
      if (candidate.contains(RegExp(r'\s'))) continue;
      if (candidate.toLowerCase() == enLower) continue;
      if (_abbrCharPattern.hasMatch(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  factory GlossaryTerm.fromJson(Map<String, dynamic> json) {
    final j = JsonFields(json);
    return GlossaryTerm(
      id: j.integer('id'),
      vi: j.string('vi'),
      en: j.string('en'),
      aliasesVi: j.strings('aliases_vi'),
      aliasesEn: j.strings('aliases_en'),
      abbr: j.optionalString('abbr'),
      category: j.optionalString('category'),
      note: j.optionalString('note'),
      owner: j.optionalString('owner'),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'vi': vi,
    'en': en,
    'aliases_vi': aliasesVi,
    'aliases_en': aliasesEn,
    if (abbr != null) 'abbr': abbr,
    'category': category,
    'note': note,
    'owner': ?owner,
  };
}
