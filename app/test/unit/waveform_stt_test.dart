import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtrans_app/data/services/app_translator.dart';
import 'package:vtrans_app/domain/formal_translation_formatter.dart';
import 'package:vtrans_app/domain/glossary_matcher.dart';
import 'package:vtrans_app/domain/language_detector.dart';
import 'package:vtrans_app/domain/models/app_config.dart';
import 'package:vtrans_app/domain/models/glossary_term.dart';
import 'package:vtrans_app/domain/wav_codec.dart';
import 'package:vtrans_app/ui/features/live_session/workspace_view_model.dart';

import '../support.dart';

Uint8List _wavWithJunkChunk(Uint8List baseWav) {
  // Splice an 8-byte 'JUNK' chunk between 'fmt ' and 'data' (baseWav offset 36).
  final out = BytesBuilder();
  out.add(baseWav.sublist(0, 36));
  out.add(ascii.encode('JUNK'));
  final lenBytes = ByteData(4)..setUint32(0, 4, Endian.little);
  out.add(lenBytes.buffer.asUint8List());
  out.add(const [1, 2, 3, 4]);
  out.add(baseWav.sublist(36));
  final bytes = out.toBytes();
  ByteData.sublistView(bytes).setUint32(4, bytes.length - 8, Endian.little);
  return bytes;
}

void main() {
  group('WavCodec waveform and silence inspection', () {
    test('extracts measured PCM16 waveform from tone WAV and detects non-silence', () {
      final wav = WavCodec.createToneWav(seconds: 1.5, amplitude: 0.5);
      final wf = WavCodec.extractWaveform(wav, bins: 40);
      expect(wf, isNotNull);
      expect(wf!.isMeasured, isTrue);
      expect(wf.sampleRate, 16000);
      expect(wf.channels, 1);
      expect(wf.bitsPerSample, 16);
      expect(wf.bins, hasLength(40));
      expect(wf.durationSeconds, closeTo(1.5, 0.02));
      expect(wf.peakDbfs, greaterThan(-10.0));
      expect(wf.rmsDbfs, greaterThan(-20.0));
      expect(wf.bins.any((b) => b > 0.7), isTrue);
      expect(WavCodec.isSilentWav(wav), isFalse);
    });

    test('walks non-standard RIFF subchunks cleanly before data chunk', () {
      final base = WavCodec.createToneWav(seconds: 0.8, amplitude: 0.4);
      final padded = _wavWithJunkChunk(base);
      final wf = WavCodec.extractWaveform(padded, bins: 24);
      expect(wf, isNotNull);
      expect(wf!.isMeasured, isTrue);
      expect(wf.durationSeconds, closeTo(0.8, 0.02));
      expect(wf.bins.any((b) => b > 0.7), isTrue);
    });

    test('detects true silent WAV and builds deterministic demo preview', () {
      final silent = WavCodec.createSilentWav(seconds: 1.0);
      final wf = WavCodec.extractWaveform(silent, bins: 32);
      expect(wf, isNotNull);
      expect(wf!.rmsDbfs, -96.0);
      expect(wf.bins.every((b) => b <= 0.03), isTrue);
      expect(WavCodec.isSilentWav(silent), isTrue);

      final p1 = WavCodec.buildPreviewWaveform(seed: 'turn-1', durationSeconds: 2.5);
      final p2 = WavCodec.buildPreviewWaveform(seed: 'turn-1', durationSeconds: 2.5);
      expect(p1.isMeasured, isFalse);
      expect(p1.durationSeconds, 2.5);
      expect(p1.bins, equals(p2.bins));
    });

    test('analyzes voice activity into speech and noise segments', () {
      final silentWf = WavCodec.extractWaveform(
        WavCodec.createSilentWav(seconds: 1.0),
        bins: 24,
      )!;
      final silentVad = WavCodec.analyzeVoiceActivity(silentWf);
      expect(silentVad.bins, hasLength(24));
      expect(silentVad.kinds, hasLength(24));
      expect(silentVad.speechRatio, 0.0);
      expect(
        silentVad.kinds.every((k) => k == VoiceSegmentKind.noise),
        isTrue,
      );

      final previewWf = WavCodec.buildPreviewWaveform(
        seed: 'turn-vad-test',
        durationSeconds: 3.0,
        bins: 48,
      );
      final previewVad = WavCodec.analyzeVoiceActivity(previewWf);
      expect(previewVad.bins, hasLength(48));
      expect(previewVad.kinds, hasLength(48));
      expect(previewVad.speechRatio, greaterThan(0.0));
      expect(previewVad.speechRatio, lessThan(1.0));
      expect(previewVad.kinds, contains(VoiceSegmentKind.speech));
      expect(previewVad.kinds, contains(VoiceSegmentKind.noise));

      final forcedVad = WavCodec.analyzeVoiceActivity(
        previewWf,
        forceNoSpeech: true,
      );
      expect(forcedVad.speechRatio, 0.0);
      expect(
        forcedVad.kinds.every((k) => k == VoiceSegmentKind.noise),
        isTrue,
      );
    });
  });

  group('LanguageDetector and GlossaryMatcher', () {
    test('detects VI diacritics, unaccented VI, EN technical phrases, and fallback', () {
      expect(LanguageDetector.detect('Tín hiệu suy hao khá lớn'), 'vi');
      expect(LanguageDetector.detect('xin chao thay em bao cao'), 'vi');
      expect(
        LanguageDetector.detect('The amplifier noise figure stays low'),
        'en',
      );
      expect(LanguageDetector.detect('OFDM', preferredLang: 'en'), 'en');
      expect(LanguageDetector.detect('OFDM', preferredLang: 'vi'), 'vi');
    });

    test('matches longest glossary terms and ignores 2-letter acronym noise', () {
      final terms = [
        GlossaryTerm(
          id: 1,
          vi: 'bộ lọc thông dải',
          en: 'band-pass filter',
          aliasesVi: const ['mạch lọc thông dải'],
          aliasesEn: const ['BPF'],
          abbr: 'BPF',
          category: 'RF',
          note: null,
        ),
        GlossaryTerm(
          id: 2,
          vi: 'bộ khuếch đại tạp âm thấp',
          en: 'low-noise amplifier',
          aliasesVi: const ['LNA'],
          aliasesEn: const ['LNA'],
          abbr: 'LNA',
          category: 'RF',
          note: null,
        ),
      ];
      final viHits = GlossaryMatcher.findHits(
        'Em nối mạch BPF sau khối LNA để giảm nhiễu.',
        'vi',
        terms,
      );
      expect(viHits, [
        ['bộ lọc thông dải', 'band-pass filter'],
        ['bộ khuếch đại tạp âm thấp', 'low-noise amplifier'],
      ]);
      expect(
        GlossaryMatcher.exactLookup('band-pass filter', 'en', terms),
        'bộ lọc thông dải',
      );
      expect(
        GlossaryMatcher.exactLookup('bộ lọc thông dải', 'vi', terms),
        'band-pass filter',
      );
    });
  });

  group('ResilientAppTranslator', () {
    test('joins multi-segment Google GTX response cleanly', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'translate.googleapis.com');
        return http.Response(
          jsonEncode([
            [
              ['Hello teacher. ', 'Chào thầy. ', null, null, 3],
              [
                'Today we test the antenna.',
                'Hôm nay em kiểm tra anten.',
                null,
                null,
                3,
              ],
            ],
          ]),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final translator = ResilientAppTranslator(client: client);
      final res = await translator.translate(
        text: 'Chào thầy. Hôm nay em kiểm tra anten.',
        sourceLang: 'vi',
        targetLang: 'en',
      );
      expect(res, isNotNull);
      expect(res!.provider, 'google-gtx');
      expect(res.text, 'Hello teacher. Today we test the antenna.');
    });

    test('FormalTranslationFormatter elevates VI and EN tone formally and idempotently', () {
      const casualVi =
          'Chào Minh. Trong buổi báo cáo tiến độ đồ án tốt nghiệp hôm nay, '
          'em trình bày giúp thầy sơ đồ khối hệ thống của tầng thu đầu vào nhé.';
      final formalVi = FormalTranslationFormatter.format(casualVi, targetLang: 'vi');
      expect(formalVi, contains('Xin chào Minh.'));
      expect(formalVi, contains('vui lòng trình bày'));
      expect(formalVi, isNot(contains('nhé')));
      expect(formalVi, isNot(contains('giúp thầy')));
      expect(
        FormalTranslationFormatter.format(formalVi, targetLang: 'vi'),
        formalVi,
      );

      final formalVi2 = FormalTranslationFormatter.format(
        'Trên bản bố trí mạch in, em nhớ giữ mặt phẳng đất liền mạch và '
        'đặt tụ lọc nguồn sát bộ ổn áp LDO để giảm nhiễu điện từ nhé.',
        targetLang: 'vi',
      );
      expect(formalVi2, contains('vui lòng duy trì'));
      expect(formalVi2, contains('bố trí tụ lọc nguồn'));
      expect(formalVi2, contains('nhằm giảm thiểu nhiễu điện từ'));
      expect(formalVi2, isNot(contains('nhé')));

      const casualEn =
          "Yes sir, I noted it down. Tonight I won't cut down the gain and "
          "I'll double-check the noise figure at 2.4 GHz before you send the board.";
      final formalEn = FormalTranslationFormatter.format(casualEn, targetLang: 'en');
      expect(formalEn, startsWith('Understood; I have recorded that.'));
      expect(formalEn, contains('will not'));
      expect(formalEn, contains('I will verify'));
      expect(formalEn, contains('reduce'));
      expect(formalEn, contains('2.4 GHz'));
      expect(formalEn, isNot(contains("won't")));
      expect(formalEn, isNot(contains("I'll")));
      expect(
        FormalTranslationFormatter.format(formalEn, targetLang: 'en'),
        formalEn,
      );

      // Unspoken abbreviations must expand to full Vietnamese; spoken ones stay.
      final turn3Vi = FormalTranslationFormatter.format(
        'Em thiết kế mạng phối hợp trở kháng giữa anten vi dải và mạch LNA như thế nào, '
        'và suy hao phản xạ đo được là bao nhiêu?',
        targetLang: 'vi',
        sourceText:
            'How did you design the impedance matching network between the microstrip patch '
            'antenna and the low-noise amplifier, and what return loss did you get?',
        glossaryHits: const [
          ['bộ khuếch đại tạp âm thấp', 'low-noise amplifier'],
        ],
      );
      expect(turn3Vi, contains('và bộ khuếch đại tạp âm thấp như thế nào'));
      expect(turn3Vi, isNot(contains('LNA')));
      expect(turn3Vi, isNot(contains('mạch bộ khuếch đại')));
      expect(
        FormalTranslationFormatter.format(
          turn3Vi,
          targetLang: 'vi',
          sourceText: 'low-noise amplifier',
        ),
        turn3Vi,
      );

      final turn5Vi = FormalTranslationFormatter.format(
        'Tốt rồi. Sau khi hạ tần bằng bộ dao động nội và bộ trộn tần, em chống hiện tượng '
        'chồng phổ trước bộ chuyển đổi ADC bằng cách nào?',
        targetLang: 'vi',
        sourceText:
            'Good. After down-conversion with the local oscillator and frequency mixer, how '
            'do you prevent aliasing before the analog-to-digital converter?',
      );
      expect(turn5Vi, contains('bộ chuyển đổi tương tự sang số'));
      expect(turn5Vi, isNot(contains('ADC')));

      final turn7Vi = FormalTranslationFormatter.format(
        'Ở phần xử lý băng gốc trên vi điều khiển, có phải em đang chạy bộ lọc FIR '
        'dùng cửa sổ Hamming rồi tính biến đổi FFT bằng cơ chế DMA không?',
        targetLang: 'vi',
        sourceText:
            'In the baseband processing on the microcontroller, are you running a finite '
            'impulse response filter with a Hamming window and computing the FFT using direct memory access?',
      );
      expect(turn7Vi, contains('bộ lọc đáp ứng xung hữu hạn'));
      expect(turn7Vi, contains('cơ chế truy cập bộ nhớ trực tiếp'));
      expect(turn7Vi, contains('FFT')); // Spoken in source -> kept!
      expect(turn7Vi, isNot(contains('FIR')));
      expect(turn7Vi, isNot(contains('DMA')));

      final turn9Vi = FormalTranslationFormatter.format(
        'Trên bản bố trí mạch in, em nhớ giữ mặt phẳng đất liền mạch và đặt tụ lọc nguồn '
        'sát bộ ổn áp LDO để giảm nhiễu điện từ nhé.',
        targetLang: 'vi',
        sourceText:
            'On your PCB layout, keep the ground plane unbroken and put decoupling capacitors '
            'close to the low-dropout regulator to cut down electromagnetic interference.',
      );
      expect(turn9Vi, contains('bộ ổn áp sụt áp thấp'));
      expect(turn9Vi, isNot(contains('LDO')));

      // Custom glossary term abbreviation expansion vs. preservation
      final pllTerm = GlossaryTerm(
        id: 99,
        vi: 'vòng khóa pha',
        en: 'phase-locked loop',
        aliasesVi: const [],
        aliasesEn: const ['PLL'],
        abbr: 'PLL',
        category: 'rf',
        note: null,
      );
      expect(
        FormalTranslationFormatter.format(
          'Mạch PLL khóa tần tốt.',
          targetLang: 'vi',
          sourceText: 'The phase-locked loop locks well.',
          glossary: [pllTerm],
        ),
        'Mạch vòng khóa pha khóa tần tốt.',
      );
      expect(
        FormalTranslationFormatter.format(
          'Mạch PLL khóa tần tốt.',
          targetLang: 'vi',
          sourceText: 'The PLL locks well.',
          glossary: [pllTerm],
        ),
        'Mạch PLL khóa tần tốt.',
      );
    });

    test('falls back to MyMemory when Google GTX fails and rejects warning banners', () async {
      final client = MockClient((request) async {
        if (request.url.host == 'translate.googleapis.com') {
          return http.Response('upstream error', 503);
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'responseStatus': 200,
              'quotaFinished': false,
              'responseData': {
                'translatedText': 'Suy hao phản xạ đo được rất tốt',
              },
            }),
          ),
          200,
        );
      });
      final translator = ResilientAppTranslator(client: client);
      final res = await translator.translate(
        text: 'Measured return loss is very good',
        sourceLang: 'en',
        targetLang: 'vi',
      );
      expect(res, isNotNull);
      expect(res!.provider, 'mymemory');
      expect(res.text, 'Suy hao phản xạ đo được rất tốt');
    });

    test('returns null offline when phrase is not in glossary instead of faking prose', () async {
      final client = MockClient((_) async => http.Response('offline', 503));
      final translator = ResilientAppTranslator(client: client);
      final res = await translator.translate(
        text: 'Tôi cần đo lại đáp ứng pha của mạch mới',
        sourceLang: 'vi',
        targetLang: 'en',
      );
      expect(res, isNull);
    });
  });

  group('DemoRepository.uploadTurnAudio honest STT/MT handling', () {
    test('keeps exact heard transcript and translates accurately without canned text', () async {
      final translator = FakeAppTranslator(
        translations: const {
          'Em đo thử bộ lọc thông dải ở 2,4 GHz.':
              'I tested the band-pass filter at 2.4 GHz.',
        },
      );
      final repo = demoRepository(translator: translator);
      final sid = (await repo.sessions()).first.id;
      final wav = WavCodec.createToneWav(seconds: 1.5);

      final turn = await repo.uploadTurnAudio(
        sid,
        wav,
        transcript: 'Em đo thử bộ lọc thông dải ở 2,4 GHz.',
        sourceLang: 'vi',
      );
      expect(turn.status, 'ok');
      expect(turn.srcLang, 'vi');
      expect(turn.tgtLang, 'en');
      expect(turn.asrText, 'Em đo thử bộ lọc thông dải ở 2,4 GHz.');
      expect(turn.translation, 'I tested the band-pass filter at 2.4 GHz.');
      expect(
        turn.glossaryHits.any((h) => h.first == 'bộ lọc thông dải'),
        isTrue,
      );
      await repo.dispose();
    });

    test('marks empty transcript honestly as no_speech instead of fake text', () async {
      final repo = demoRepository();
      final sid = (await repo.sessions()).first.id;
      final turn = await repo.uploadTurnAudio(
        sid,
        WavCodec.createSilentWav(seconds: 1.0),
      );
      expect(turn.status, 'no_speech');
      expect(turn.asrText, isNull);
      expect(turn.translation, isNull);
      await repo.dispose();
    });

    test('preserves heard transcript with null translation on offline MT failure', () async {
      final repo = demoRepository(translator: FakeAppTranslator(offline: true));
      final sid = (await repo.sessions()).first.id;
      final turn = await repo.uploadTurnAudio(
        sid,
        WavCodec.createToneWav(seconds: 1.1),
        transcript: 'Mạch khuếch đại đang dao động.',
        sourceLang: 'vi',
      );
      expect(turn.status, 'error');
      expect(turn.error, 'translation_unavailable');
      expect(turn.asrText, 'Mạch khuếch đại đang dao động.');
      expect(turn.translation, isNull);
      await repo.dispose();
    });

    test('supports per-turn reply creation, per-turn deletion, and audio seeking', () async {
      final repo = demoRepository();
      final vm = WorkspaceViewModel(repo);
      await vm.refresh();
      final wav = WavCodec.createToneWav(seconds: 1.4);
      final parent = await vm.uploadTurnAudio(
        wav,
        transcript: 'Mạch khuếch đại tạp âm thấp hoạt động ổn định.',
        sourceLang: 'vi',
      );
      expect(vm.turns, hasLength(13));

      final reply = await vm.createReplyTurn(
        text: 'band-pass filter',
        replyToTurnId: parent.id,
        sourceLang: 'en',
      );
      expect(reply.replyToTurnId, parent.id);
      expect(reply.srcLang, 'en');
      expect(reply.tgtLang, 'vi');
      expect(vm.turns, hasLength(14));

      double? playedAt;
      double? soughtTo;
      await vm.seekAudio(
        parent,
        0.35,
        onSeek: (f) async => soughtTo = f,
        onPlayBytes: (_, init) async => playedAt = init,
        onStop: () async {},
      );
      expect(playedAt, closeTo(0.35, 1e-6));
      expect(vm.playingTurnId, parent.id);
      expect(vm.playbackProgress, closeTo(0.35, 1e-6));

      await vm.seekAudio(
        parent,
        0.72,
        onSeek: (f) async => soughtTo = f,
        onPlayBytes: (_, init) async => playedAt = init,
        onStop: () async {},
      );
      expect(soughtTo, closeTo(0.72, 1e-6));
      expect(vm.playbackProgress, closeTo(0.72, 1e-6));

      await vm.deleteTurn(parent.id);
      expect(vm.turns.any((t) => t.id == parent.id), isFalse);
      final updatedReply = vm.turnById(reply.id);
      expect(updatedReply, isNotNull);
      expect(updatedReply!.replyToTurnId, isNull);

      vm.dispose();
      await repo.dispose();
    });

    test('GlossaryTerm capitalization and AppConfig default Supabase project work cleanly', () {
      expect(GlossaryTerm.capitalizeFirst('automatic gain control'), 'Automatic gain control');
      expect(GlossaryTerm.capitalizeFirst('điều khiển độ lợi tự động'), 'Điều khiển độ lợi tự động');
      expect(GlossaryTerm.capitalizeFirst('OFDM modulation'), 'OFDM modulation');

      expect(GlossaryTerm.capitalizeEnglishWords('low-pass filter'), 'Low-Pass Filter');
      expect(GlossaryTerm.capitalizeEnglishWords('automatic gain control'), 'Automatic Gain Control');
      expect(GlossaryTerm.capitalizeEnglishWords('OFDM modulation'), 'OFDM Modulation');
      expect(GlossaryTerm.capitalizeEnglishWords('noise figure (dB)'), 'Noise Figure (dB)');
      expect(GlossaryTerm.capitalizeEnglishWords('input/output impedance'), 'Input/Output Impedance');

      final env = AppConfig.environment();
      expect(env.supabaseUrl, 'https://rahgtyduxampufklgbbf.supabase.co');
      expect(env.publishableKey, AppConfig.defaultPublishableKey);
      expect(env.supabaseReady, isTrue);
      expect(env.liveReady, isTrue);
    });
  });
}
