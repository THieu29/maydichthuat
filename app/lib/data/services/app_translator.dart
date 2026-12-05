import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/formal_translation_formatter.dart';
import '../../domain/glossary_matcher.dart';
import '../../domain/models/glossary_term.dart';
import 'app_translator_stub.dart'
    if (dart.library.js_interop) 'app_translator_web.dart' as platform;

/// Result of translating spoken transcript text without fabricating output.
final class TranslationOutput {
  const TranslationOutput({
    required this.text,
    required this.provider,
    required this.latencyMs,
  });

  final String text;
  final String provider;
  final int latencyMs;
}

/// Client-side translation service used for Demo in-app speech recordings.
abstract interface class AppTranslator {
  Future<TranslationOutput?> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
    List<GlossaryTerm> glossary = const [],
  });

  void dispose() {}
}

AppTranslator createAppTranslator({http.Client? client}) =>
    ResilientAppTranslator(client: client);

/// Multi-tier client translator: browser Built-in AI -> Google GTX -> MyMemory -> exact glossary lookup.
final class ResilientAppTranslator implements AppTranslator {
  ResilientAppTranslator({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;

  @override
  Future<TranslationOutput?> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
    List<GlossaryTerm> glossary = const [],
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    final src = sourceLang == 'en' ? 'en' : 'vi';
    final tgt = targetLang == 'vi' ? 'vi' : 'en';
    if (src == tgt) {
      return TranslationOutput(text: trimmed, provider: 'identity', latencyMs: 0);
    }

    final sw = Stopwatch()..start();

    final onDevice = await platform.tryBrowserAiTranslate(trimmed, src, tgt);
    if (onDevice != null && onDevice.trim().isNotEmpty) {
      return TranslationOutput(
        text: FormalTranslationFormatter.format(
          onDevice,
          targetLang: tgt,
          sourceText: trimmed,
          glossary: glossary,
        ),
        provider: 'chrome-ai',
        latencyMs: sw.elapsedMilliseconds,
      );
    }

    final exactTerm = GlossaryMatcher.exactLookup(trimmed, src, glossary);
    if (exactTerm != null && exactTerm.trim().isNotEmpty) {
      return TranslationOutput(
        text: exactTerm.trim(),
        provider: 'glossary-exact',
        latencyMs: sw.elapsedMilliseconds,
      );
    }

    final googleText = await _tryGoogleGtx(trimmed, src, tgt);
    if (googleText != null && googleText.trim().isNotEmpty) {
      return TranslationOutput(
        text: FormalTranslationFormatter.format(
          googleText,
          targetLang: tgt,
          sourceText: trimmed,
          glossary: glossary,
        ),
        provider: 'google-gtx',
        latencyMs: sw.elapsedMilliseconds,
      );
    }

    final myMemoryText = await _tryMyMemory(trimmed, src, tgt);
    if (myMemoryText != null && myMemoryText.trim().isNotEmpty) {
      return TranslationOutput(
        text: FormalTranslationFormatter.format(
          myMemoryText,
          targetLang: tgt,
          sourceText: trimmed,
          glossary: glossary,
        ),
        provider: 'mymemory',
        latencyMs: sw.elapsedMilliseconds,
      );
    }

    return null;
  }

  Future<String?> _tryGoogleGtx(String text, String src, String tgt) async {
    try {
      final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
        'client': 'gtx',
        'sl': src,
        'tl': tgt,
        'dt': 't',
        'q': text,
      });
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
      if (decoded is! List || decoded.isEmpty || decoded.first is! List) {
        return null;
      }
      final segments = decoded.first as List<dynamic>;
      final buf = StringBuffer();
      for (final seg in segments) {
        if (seg is List && seg.isNotEmpty && seg.first is String) {
          buf.write(seg.first as String);
        }
      }
      final joined = buf.toString().trim();
      return joined.isEmpty ? null : joined;
    } on Object {
      return null;
    }
  }

  Future<String?> _tryMyMemory(String text, String src, String tgt) async {
    try {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': text,
        'langpair': '$src|$tgt',
      });
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['responseStatus'] != 200) return null;
      if (decoded['quotaFinished'] == true) return null;
      final data = decoded['responseData'];
      if (data is! Map<String, dynamic>) return null;
      final translated = data['translatedText'];
      if (translated is! String) return null;
      final cleaned = translated.trim();
      if (cleaned.isEmpty || cleaned.toUpperCase().contains('MYMEMORY WARNING')) {
        return null;
      }
      return cleaned;
    } on Object {
      return null;
    }
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
