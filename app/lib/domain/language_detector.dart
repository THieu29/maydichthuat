/// Heuristic Vietnamese/English language detector for spoken transcripts.
abstract final class LanguageDetector {
  static final RegExp _viDiacriticRe = RegExp(
    r'[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]',
    caseSensitive: false,
  );

  static final RegExp _wordRe = RegExp(r'[a-z]+');

  static const Set<String> _viMarkers = {
    'xin',
    'chao',
    'thua',
    'thay',
    'em',
    'toi',
    'ban',
    'khong',
    'duoc',
    'nhung',
    'trong',
    'phan',
    'tich',
    'cua',
    'cho',
    'voi',
    'hoac',
    'neu',
    'nhu',
    'day',
    'nay',
    'tai',
    'sao',
    'mach',
    'tin',
    'hieu',
    'nhieu',
    'dai',
    'tan',
    'thu',
    'phat',
  };

  static const Set<String> _enMarkers = {
    'the',
    'is',
    'are',
    'was',
    'were',
    'have',
    'has',
    'with',
    'this',
    'that',
    'from',
    'for',
    'and',
    'not',
    'what',
    'how',
    'why',
    'please',
    'thank',
    'you',
    'we',
    'our',
    'your',
    'channel',
    'noise',
    'signal',
    'filter',
    'spectrum',
    'bandwidth',
    'gain',
    'antenna',
    'amplifier',
    'phase',
    'frequency',
  };

  /// Detects `'vi'` or `'en'` from [text], falling back to [preferredLang].
  static String detect(String text, {String? preferredLang}) {
    final trimmed = text.trim();
    if (trimmed.isNotEmpty && _viDiacriticRe.hasMatch(trimmed)) {
      return 'vi';
    }

    var viScore = 0;
    var enScore = 0;
    for (final match in _wordRe.allMatches(trimmed.toLowerCase())) {
      final token = match.group(0)!;
      if (_viMarkers.contains(token)) viScore++;
      if (_enMarkers.contains(token)) enScore++;
    }

    if (viScore > enScore) return 'vi';
    if (enScore > viScore) return 'en';

    final pref = preferredLang?.trim().toLowerCase();
    if (pref == 'en' || pref == 'vi') return pref!;
    return 'vi';
  }
}
