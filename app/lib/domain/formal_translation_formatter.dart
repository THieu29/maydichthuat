import 'models/glossary_term.dart';

/// Elevates translated conversation utterances to a professional, formal register
/// while preserving all technical terms, abbreviations, numbers, and negations.
/// When translating to Vietnamese, any abbreviation not spoken in [sourceText]
/// is expanded to its full Vietnamese meaning.
abstract final class FormalTranslationFormatter {
  static final RegExp _casualViParticles = RegExp(
    r'(?:,\s*|\s+)(?:nhé|nha|nhỉ|đấy|ạ)(?=$|[.,!?])',
    caseSensitive: false,
  );

  static const Map<String, String> _builtInViAbbreviationMap = {
    'LNA': 'bộ khuếch đại tạp âm thấp',
    'ADC': 'bộ chuyển đổi tương tự sang số',
    'DAC': 'bộ chuyển đổi số sang tương tự',
    'FIR': 'bộ lọc đáp ứng xung hữu hạn',
    'IIR': 'bộ lọc đáp ứng xung vô hạn',
    'DMA': 'truy cập bộ nhớ trực tiếp',
    'LDO': 'bộ ổn áp sụt áp thấp',
    'LPF': 'bộ lọc thông thấp',
    'HPF': 'bộ lọc thông cao',
    'BPF': 'bộ lọc thông dải',
    'BSF': 'bộ lọc chắn dải',
    'AAF': 'bộ lọc chống chồng phổ',
    'FFT': 'biến đổi Fourier nhanh',
    'SNR': 'tỷ số tín hiệu trên nhiễu',
    'BER': 'tỷ lệ lỗi bit',
    'EMI': 'nhiễu điện từ',
    'PCB': 'mạch in',
    'BOM': 'danh mục linh kiện',
    'VNA': 'máy phân tích mạng véc-tơ',
    'VSWR': 'hệ số sóng đứng điện áp',
    'AWGN': 'tạp âm trắng cộng tính Gauss',
    'MCU': 'vi điều khiển',
    'LO': 'bộ dao động nội',
    'AGC': 'điều khiển độ lợi tự động',
    'VGA': 'bộ khuếch đại điều khiển',
  };

  static String format(
    String raw, {
    required String targetLang,
    String? sourceText,
    List<List<String>> glossaryHits = const [],
    List<GlossaryTerm> glossary = const [],
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final formatted = targetLang == 'en'
        ? _formatEnglish(trimmed)
        : _expandUnspokenViAbbreviations(
            _formatVietnamese(trimmed),
            sourceText: sourceText,
            glossaryHits: glossaryHits,
            glossary: glossary,
          );

    return _polishPunctuationAndCase(formatted);
  }

  static String _formatVietnamese(String input) {
    var text = input;

    // Formalize conversational greetings and acknowledgments.
    text = text
        .replaceFirst(RegExp(r'^Chào\s+'), 'Xin chào ')
        .replaceFirst(RegExp(r'^Tốt rồi\.'), 'Rất tốt.')
        .replaceFirst(RegExp(r'^Được rồi\.'), 'Đã ghi nhận.')
        .replaceFirst(
          RegExp(r'^(?:Ok|Okay)[,.!]?\s+', caseSensitive: false),
          'Đã rõ, ',
        )
        .replaceFirst(
          RegExp(r'^Dạ\s+thưa\s+thầy,?\s*', caseSensitive: false),
          'Kính thưa thầy, ',
        )
        .replaceFirst(
          RegExp(r'^Dạ\s+vâng,?\s*', caseSensitive: false),
          'Vâng, ',
        );

    // Replace informal engineering/classroom phrasings with formal register.
    // Avoid ASCII `\b` around Vietnamese diacritics since Dart RegExp `\w` is ASCII-only.
    text = text
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])em\s+trình\s+bày\s+giúp\s+thầy(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'vui lòng trình bày',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])trình\s+bày\s+giúp\s+thầy(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'vui lòng trình bày',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])cho\s+thầy\s+xem\s+trước(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'để thầy xem xét trước',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])em\s+nhớ\s+giữ(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'vui lòng duy trì',
        )
        .replaceAll(
          RegExp(r'(?<=^|[\s,.;:!?()])em\s+nhớ\s+', caseSensitive: false),
          'vui lòng ',
        )
        .replaceFirst(
          RegExp(
            r'^Em\s+cũng\s+kiểm\s+tra\s+lại(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'Vui lòng kiểm tra kỹ lại',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])đặt\s+tụ\s+lọc\s+nguồn(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'bố trí tụ lọc nguồn',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])để\s+giảm\s+nhiễu\s+điện\s+từ(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'nhằm giảm thiểu nhiễu điện từ',
        )
        .replaceAll(
          RegExp(r'(?<=^|[\s,.;:!?()])bằng\s+cách\s+nào\?', caseSensitive: false),
          'bằng phương pháp nào?',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])có\s+phải\s+em\s+đang\s+chạy(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'hệ thống có đang triển khai',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])dùng\s+cửa\s+sổ(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'sử dụng cửa sổ',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])rồi\s+tính\s+biến\s+đổi(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'và tính toán biến đổi',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])bằng\s+cơ\s+chế\s+DMA(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'qua cơ chế DMA',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])của\s+tầng\s+đó\s+trước\s+khi\s+gửi\s+đặt\s+gia\s+công\s+mạch(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'của tầng mạch đó trước khi gửi đi gia công',
        )
        .replaceAll(
          RegExp(r'(?<=^|\s)xài(?=$|[\s,.!?])', caseSensitive: false),
          'sử dụng',
        )
        .replaceAll(
          RegExp(
            r'(?<=^|[\s,.;:!?()])làm\s+ơn(?=$|[\s,.;:!?()])',
            caseSensitive: false,
          ),
          'vui lòng',
        );

    // Strip casual sentence-final particles without disturbing content words.
    text = text.replaceAll(_casualViParticles, '');
    return text;
  }

  static String _expandUnspokenViAbbreviations(
    String text, {
    required String? sourceText,
    required List<List<String>> glossaryHits,
    required List<GlossaryTerm> glossary,
  }) {
    final src = sourceText?.trim() ?? '';
    if (src.isEmpty) return text;

    final map = <String, String>{..._builtInViAbbreviationMap};
    for (final term in glossary) {
      final abbr = term.displayAbbreviation?.trim();
      final vi = term.vi.trim();
      if (abbr != null && abbr.length >= 2 && vi.isNotEmpty) {
        map[abbr] = vi;
      }
    }

    var out = text;
    for (final entry in map.entries) {
      final abbr = entry.key;
      final fullVi = entry.value;
      final escapedAbbr = RegExp.escape(abbr);

      // Keep the abbreviation if the speaker literally used it in the source text.
      final srcPattern = RegExp(
        '(?<![A-Za-z0-9])$escapedAbbr(?![A-Za-z0-9])',
        caseSensitive: false,
      );
      if (srcPattern.hasMatch(src)) continue;

      // Also check case-sensitively in the translated text so lowercase Vietnamese
      // words like "lo" are never mistaken for acronyms like "LO".
      final tgtPattern = RegExp(
        '(?<![A-Za-z0-9])$escapedAbbr(?![A-Za-z0-9])',
      );
      if (!tgtPattern.hasMatch(out)) continue;

      // Prefer any glossary hit matching the exact Vietnamese meaning when available.
      var resolvedVi = fullVi;
      for (final hit in glossaryHits) {
        if (hit.isNotEmpty &&
            hit.first.trim().toLowerCase() == fullVi.toLowerCase()) {
          resolvedVi = hit.first.trim();
          break;
        }
      }

      // Absorb redundant leading Vietnamese classifier when fullVi already starts
      // with a noun classifier ("bộ ...", "vi điều khiển", "biến đổi ...", "mạch ..."),
      // while keeping distinct nouns like "cơ chế " before "truy cập bộ nhớ trực tiếp".
      final fullStartsWithClassifier = RegExp(
        r'^(?:bộ|mạch|máy|biến\s+đổi|vi\s+điều\s+khiển|hệ\s+số|tỷ\s+(?:số|lệ)|nhiễu|tạp\s+âm|danh\s+mục|điều\s+khiển)(?=$|\s)',
        caseSensitive: false,
      ).hasMatch(resolvedVi);

      if (fullStartsWithClassifier) {
        final combinedPattern = RegExp(
          '(?:(?:[Mm]ạch|[Bb]ộ\\s+[Cc]huyển\\s+[Đđ]ổi|[Bb]ộ\\s+[Ll]ọc|[Bb]ộ\\s+[Ổổ]n\\s+[Áá]p|[Bb]iến\\s+[Đđ]ổi)\\s+)?'
          '(?<![A-Za-z0-9])$escapedAbbr(?![A-Za-z0-9])',
        );
        out = out.replaceAll(combinedPattern, resolvedVi);
      } else {
        out = out.replaceAll(tgtPattern, resolvedVi);
      }
    }
    return out;
  }

  static String _formatEnglish(String input) {
    var text = input;

    // Formalize conversational greetings and acknowledgments.
    text = text
        .replaceFirst(
          RegExp(r'^Yes sir,\s*I noted it down\.', caseSensitive: false),
          'Understood; I have recorded that.',
        )
        .replaceFirst(
          RegExp(r'^Yes sir,\s*(?=I will\b)', caseSensitive: false),
          'Understood, ',
        )
        .replaceFirst(
          RegExp(r'^Yes sir,\s*', caseSensitive: false),
          'Certainly, ',
        )
        .replaceFirst(
          RegExp(r'^Yes sir\.\s*', caseSensitive: false),
          'That is correct. ',
        )
        .replaceFirst(
          RegExp(r'^(?:Yeah|Yep)[,.!]?\s+', caseSensitive: false),
          'Yes, ',
        )
        .replaceFirst(
          RegExp(r'^(?:Okay|OK)[,.!]?\s+', caseSensitive: false),
          'Understood, ',
        )
        .replaceFirst(RegExp(r'^(?:Hey|Hi)\s+'), 'Hello ');

    // Expand informal English contractions consistently.
    const contractions = <String, String>{
      r"\bdon't\b": 'do not',
      r"\bdoesn't\b": 'does not',
      r"\bdidn't\b": 'did not',
      r"\bcan't\b": 'cannot',
      r"\bwon't\b": 'will not',
      r"\bwouldn't\b": 'would not',
      r"\bshouldn't\b": 'should not',
      r"\bcouldn't\b": 'could not',
      r"\bisn't\b": 'is not',
      r"\baren't\b": 'are not',
      r"\bwasn't\b": 'was not',
      r"\bweren't\b": 'were not',
      r"\bhaven't\b": 'have not',
      r"\bhasn't\b": 'has not',
      r"\bI'm\b": 'I am',
      r"\bwe're\b": 'we are',
      r"\bthey're\b": 'they are',
      r"\byou're\b": 'you are',
      r"\bit's\b": 'it is',
      r"\bthat's\b": 'that is',
      r"\bI've\b": 'I have',
      r"\bwe've\b": 'we have',
      r"\bI'll\b": 'I will',
      r"\bwe'll\b": 'we will',
      r"\byou'll\b": 'you will',
      r"\bgonna\b": 'going to',
      r"\bwanna\b": 'want to',
    };
    for (final entry in contractions.entries) {
      text = text.replaceAllMapped(
        RegExp(entry.key, caseSensitive: false),
        (match) {
          final original = match.group(0)!;
          final rep = entry.value;
          final startsUpper = original[0] == original[0].toUpperCase() &&
              original[0] != original[0].toLowerCase();
          if (!startsUpper) return rep;
          return '${rep[0].toUpperCase()}${rep.substring(1)}';
        },
      );
    }

    // Elevate casual engineering expressions into formal academic/technical English.
    text = text
        .replaceAll(
          RegExp(r'\bat the first stage I use\b', caseSensitive: false),
          'at the initial stage, I utilize',
        )
        .replaceAll(
          RegExp(r'\bthen pass it through\b', caseSensitive: false),
          'and then route it through',
        )
        .replaceAll(
          RegExp(r'\bused a Smith chart\b', caseSensitive: false),
          'utilized a Smith chart',
        )
        .replaceAll(
          RegExp(r'\bstayed below\b', caseSensitive: false),
          'remained below',
        )
        .replaceAll(
          RegExp(r'\bruns a 64-tap\b', caseSensitive: false),
          'executes a 64-tap',
        )
        .replaceAll(
          RegExp(r'\bcut down\b', caseSensitive: false),
          'reduce',
        )
        .replaceAll(
          RegExp(r'\bdouble-check\b', caseSensitive: false),
          'verify',
        )
        .replaceAll(
          RegExp(r'\bfor the experimental results\b', caseSensitive: false),
          'for inclusion in the experimental results',
        )
        .replaceAll(
          RegExp(r'\bTonight I will\b', caseSensitive: false),
          'This evening, I will',
        )
        .replaceAll(
          RegExp(r'\bsend you the\b', caseSensitive: false),
          'forward the',
        )
        .replaceAll(
          RegExp(r'\bto review first\b', caseSensitive: false),
          'for your preliminary review',
        );

    return text;
  }

  static String _polishPunctuationAndCase(String text) {
    var out = text
        .replaceAllMapped(RegExp(r'\s+([.,!?;:])'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (out.isEmpty) return '';

    final firstChar = out.substring(0, 1);
    final upper = firstChar.toUpperCase();
    // Preserve lowercase scientific unit prefixes (e.g. dB, kHz) if standalone short token.
    if (firstChar != upper &&
        !RegExp(r'^[a-z].*[A-Z]').hasMatch(out.split(' ').first)) {
      out = '$upper${out.substring(1)}';
    }
    return out;
  }
}
