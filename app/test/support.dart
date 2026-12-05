import 'dart:convert';
import 'dart:io';

import 'package:vtrans_app/data/repositories/demo_repository.dart';
import 'package:vtrans_app/data/services/app_translator.dart';
import 'package:vtrans_app/data/services/config_service.dart';
import 'package:vtrans_app/domain/glossary_matcher.dart';
import 'package:vtrans_app/domain/models/app_config.dart';
import 'package:vtrans_app/domain/models/glossary_term.dart';

final class FakeAppTranslator implements AppTranslator {
  FakeAppTranslator({
    this.translations = const {},
    this.offline = false,
  });

  final Map<String, String> translations;
  bool offline;
  int calls = 0;

  @override
  Future<TranslationOutput?> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
    List<GlossaryTerm> glossary = const [],
  }) async {
    calls++;
    if (offline) return null;
    final exact = translations[text.trim()];
    if (exact != null) {
      return TranslationOutput(
        text: exact,
        provider: 'fake-test',
        latencyMs: 12,
      );
    }
    final termHit = GlossaryMatcher.exactLookup(text, sourceLang, glossary);
    if (termHit != null) {
      return TranslationOutput(
        text: termHit,
        provider: 'glossary-exact',
        latencyMs: 2,
      );
    }
    return TranslationOutput(
      text: 'Translated ($sourceLang->$targetLang): ${text.trim()}',
      provider: 'fake-test',
      latencyMs: 14,
    );
  }

  @override
  void dispose() {}
}

DemoRepository demoRepository({AppTranslator? translator}) =>
    DemoRepository.fromJson(
      jsonDecode(File('assets/demo.json').readAsStringSync())
          as Map<String, dynamic>,
      translator: translator ?? FakeAppTranslator(),
    );

class MemoryConfigStore implements ConfigStore {
  AppConfig? value;
  bool failLoad = false, failSave = false;
  @override
  Future<AppConfig?> load() async {
    if (failLoad) throw const FormatException('Corrupt config');
    return value;
  }

  @override
  Future<void> save(AppConfig config) async {
    if (failSave) throw StateError('Storage unavailable');
    value = config;
  }
}
