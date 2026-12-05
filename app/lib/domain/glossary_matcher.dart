import 'models/glossary_term.dart';

/// Longest-match bilingual technical glossary term spotter for VI/EN text.
abstract final class GlossaryMatcher {
  static final RegExp _nonWord = RegExp(r'[^\p{L}\p{N}\s\-+/.#]', unicode: true);
  static final RegExp _spaces = RegExp(r'\s+');
  static final RegExp _acronymRe = RegExp(r'^[A-Za-z0-9\-/+#.]{2,10}$');
  static final RegExp _upperRe = RegExp(r'[A-Z]');

  static const Map<int, String> _foldCodeUnits = {
    // a
    0x00e0: 'a', 0x00e1: 'a', 0x1ea3: 'a', 0x00e3: 'a', 0x1ea1: 'a',
    0x0103: 'a', 0x1eb1: 'a', 0x1eaf: 'a', 0x1eb3: 'a', 0x1eb5: 'a', 0x1eb7: 'a',
    0x00e2: 'a', 0x1ea7: 'a', 0x1ea5: 'a', 0x1ea9: 'a', 0x1eab: 'a', 0x1ead: 'a',
    // d
    0x0111: 'd',
    // e
    0x00e8: 'e', 0x00e9: 'e', 0x1ebb: 'e', 0x1ebd: 'e', 0x1eb9: 'e',
    0x00ea: 'e', 0x1ec1: 'e', 0x1ebf: 'e', 0x1ec3: 'e', 0x1ec5: 'e', 0x1ec7: 'e',
    // i
    0x00ec: 'i', 0x00ed: 'i', 0x1ec9: 'i', 0x0129: 'i', 0x1ecb: 'i',
    // o
    0x00f2: 'o', 0x00f3: 'o', 0x1ecf: 'o', 0x00f5: 'o', 0x1ecd: 'o',
    0x00f4: 'o', 0x1ed3: 'o', 0x1ed1: 'o', 0x1ed5: 'o', 0x1ed7: 'o', 0x1ed9: 'o',
    0x01a1: 'o', 0x1edd: 'o', 0x1edb: 'o', 0x1edf: 'o', 0x1ee1: 'o', 0x1ee3: 'o',
    // u
    0x00f9: 'u', 0x00fa: 'u', 0x1ee7: 'u', 0x0169: 'u', 0x1ee5: 'u',
    0x01b0: 'u', 0x1eeb: 'u', 0x1ee9: 'u', 0x1eed: 'u', 0x1eef: 'u', 0x1ef1: 'u',
    // y
    0x1ef3: 'y', 0x00fd: 'y', 0x1ef7: 'y', 0x1ef9: 'y', 0x1ef5: 'y',
  };

  /// Strips Vietnamese accents and maps `đ` -> `d`.
  static String foldAccents(String input) {
    final buf = StringBuffer();
    for (final code in input.toLowerCase().runes) {
      buf.write(_foldCodeUnits[code] ?? String.fromCharCode(code));
    }
    return buf.toString();
  }

  static bool _isAcronym(String value) {
    final s = value.trim();
    return _acronymRe.hasMatch(s) && _upperRe.hasMatch(s);
  }

  static String _enStem(String token) {
    if (token.length > 4 && token.endsWith('ies')) {
      return '${token.substring(0, token.length - 3)}y';
    }
    if (token.length > 3 && token.endsWith('s') && !token.endsWith('ss')) {
      return token.substring(0, token.length - 1);
    }
    return token;
  }

  /// Normalizes and tokenizes [text] for longest-match phrase matching.
  static List<String> tokenize(
    String text,
    String lang, {
    bool accents = true,
  }) {
    var s = text.toLowerCase();
    if (!accents) {
      s = foldAccents(s);
    }
    s = s.replaceAll(_nonWord, ' ');
    final out = <String>[];
    for (final raw in s.split(_spaces)) {
      var tok = raw;
      while (tok.isNotEmpty && '.-/'.contains(tok[0])) {
        tok = tok.substring(1);
      }
      while (tok.isNotEmpty && '.-/'.contains(tok[tok.length - 1])) {
        tok = tok.substring(0, tok.length - 1);
      }
      if (tok.isEmpty) continue;
      if (lang == 'en') tok = _enStem(tok);
      out.add(tok);
    }
    return out;
  }

  /// Finds matching `[vi, en]` pairs present in [text] for [srcLang].
  static List<List<String>> findHits(
    String text,
    String srcLang,
    List<GlossaryTerm> terms, {
    int topK = 12,
  }) {
    if (text.trim().isEmpty || terms.isEmpty || topK <= 0) {
      return const [];
    }
    final lang = srcLang == 'en' ? 'en' : 'vi';
    final hits = <List<String>>[];
    final seenIds = <int>{};

    for (final accents in const [true, false]) {
      final tokens = tokenize(text, lang, accents: accents);
      if (tokens.isEmpty) continue;

      final table = <String, List<({List<String> tokens, GlossaryTerm term})>>{};
      for (final term in terms) {
        final surfaces = <String>[
          if (lang == 'vi') ...[term.vi, ...term.aliasesVi]
          else ...[term.en, ...term.aliasesEn],
        ];
        if (lang == 'vi' && accents) {
          final existing = surfaces.map((s) => s.trim().toLowerCase()).toSet();
          for (final extra in <String>[
            if (term.abbr != null) term.abbr!,
            ...term.aliasesEn,
          ]) {
            final cleaned = extra.trim();
            if (_isAcronym(cleaned) &&
                cleaned.length >= 3 &&
                !existing.contains(cleaned.toLowerCase())) {
              surfaces.add(cleaned);
            }
          }
        } else if (lang == 'en' &&
            accents &&
            term.abbr != null &&
            _isAcronym(term.abbr!)) {
          surfaces.add(term.abbr!);
        }

        for (final surface in surfaces) {
          if (_isAcronym(surface) && surface.trim().length <= 2) continue;
          final candTokens = tokenize(surface, lang, accents: accents);
          if (candTokens.isEmpty) continue;
          if (!accents && (lang == 'en' || candTokens.length < 2)) continue;
          table.putIfAbsent(candTokens.first, () => []).add((
            tokens: candTokens,
            term: term,
          ));
        }
      }

      if (table.isEmpty) continue;
      for (final entries in table.values) {
        entries.sort((a, b) => b.tokens.length.compareTo(a.tokens.length));
      }

      var i = 0;
      while (i < tokens.length && hits.length < topK) {
        var matched = 0;
        final candidates = table[tokens[i]];
        if (candidates != null) {
          for (final cand in candidates) {
            final len = cand.tokens.length;
            if (i + len > tokens.length) continue;
            var allEqual = true;
            for (var k = 0; k < len; k++) {
              if (tokens[i + k] != cand.tokens[k]) {
                allEqual = false;
                break;
              }
            }
            if (allEqual) {
              if (seenIds.add(cand.term.id)) {
                hits.add([cand.term.vi, cand.term.en]);
              }
              matched = len;
              break;
            }
          }
        }
        i += matched > 0 ? matched : 1;
      }
    }

    return List<List<String>>.unmodifiable(hits);
  }

  /// Exact single-term glossary translation lookup used offline when network MT fails.
  static String? exactLookup(
    String text,
    String srcLang,
    List<GlossaryTerm> terms,
  ) {
    final cleaned = foldAccents(text.trim().replaceAll(_spaces, ' '));
    if (cleaned.isEmpty) return null;
    for (final term in terms) {
      if (srcLang == 'vi') {
        final candidates = [
          term.vi,
          ...term.aliasesVi,
          if (term.abbr != null) term.abbr!,
        ];
        if (candidates.any((c) => foldAccents(c.trim()) == cleaned)) {
          return term.en;
        }
      } else {
        final candidates = [
          term.en,
          ...term.aliasesEn,
          if (term.abbr != null) term.abbr!,
        ];
        if (candidates.any((c) => foldAccents(c.trim()) == cleaned)) {
          return term.vi;
        }
      }
    }
    return null;
  }
}
