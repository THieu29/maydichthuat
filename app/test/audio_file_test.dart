import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:vtrans_app/data/services/audio_file_picker.dart';
import 'package:vtrans_app/data/services/vtrans_api_client.dart';
import 'package:vtrans_app/domain/audio_document_exporter.dart';
import 'package:vtrans_app/domain/models/audio_segment.dart';
import 'package:vtrans_app/domain/models/audio_translation_result.dart';
import 'package:vtrans_app/domain/models/turn.dart';
import 'package:vtrans_app/domain/wav_codec.dart';
import 'package:vtrans_app/l10n/app_localizations.dart';
import 'package:vtrans_app/ui/core/theme/app_theme.dart';
import 'package:vtrans_app/ui/features/audio_file/audio_file_screen.dart';
import 'package:vtrans_app/ui/features/live_session/workspace_view_model.dart';

import 'support.dart';

AudioTranslationResult _sampleResult() => AudioTranslationResult(
  sourceFileName: 'hop_do_an.mp3',
  generatedAt: DateTime.utc(2026, 12, 28, 10, 0),
  summary:
      'Cuộc họp thống nhất dùng bộ lọc thông thấp bậc hai và đo lại suy hao phản xạ S11.',
  minutesMd:
      '# BIÊN BẢN CUỘC HỌP\n'
      '## 1. Thông tin chung\n'
      '- Chủ đề: Họp đồ án tầng thu RF\n'
      '## 2. Nội dung thảo luận\n'
      '- Kiểm tra bộ lọc thông thấp và LNA\n'
      '| Thuật ngữ (VI) | Thuật ngữ (EN) |\n'
      '|---|---|\n'
      '| Bộ lọc thông thấp | Low-pass filter |',
  segments: [
    AudioSegment(
      Turn.fromJson({
        'id': 't1',
        'session_id': 's1',
        'idx': 1,
        'speaker_name': 'Speaker 1',
        'src_lang': 'vi',
        'tgt_lang': 'en',
        'duration_s': 4.0,
        'status': 'ok',
        'asr_text': 'Em dùng bộ lọc thông thấp.',
        'translation': 'I use a low-pass filter.',
        'glossary_hits': <List<String>>[
          ['bộ lọc thông thấp', 'low-pass filter'],
        ],
        'created_at': '2026-12-28T10:00:00Z',
      }),
      Duration.zero,
      const Duration(seconds: 4),
    ),
    AudioSegment(
      Turn.fromJson({
        'id': 't2',
        'session_id': 's1',
        'idx': 2,
        'speaker_name': 'Speaker 2',
        'src_lang': 'en',
        'tgt_lang': 'vi',
        'duration_s': 5.0,
        'status': 'ok',
        'asr_text': 'Please check the return loss S11.',
        'translation': 'Vui lòng kiểm tra suy hao phản xạ S11.',
        'glossary_hits': <List<String>>[
          ['suy hao phản xạ', 'return loss'],
        ],
        'created_at': '2026-12-28T10:00:05Z',
      }),
      const Duration(seconds: 5),
      const Duration(seconds: 10),
    ),
  ],
);

void main() {
  test('accepts large and long audio files and rejects only empty input', () {
    expect(
      () => AudioClip.fromBytes('empty.wav', Uint8List(0)),
      throwsA(
        isA<VtransApiException>().having(
          (e) => e.code,
          'code',
          VtransErrorCode.invalidAudio,
        ),
      ),
    );
    expect(
      () => AudioClip.parse('bad.wav', Uint8List(100)),
      throwsA(isA<VtransApiException>()),
    );
    final bigMp3 = AudioClip.fromBytes(
      'long_meeting.mp3',
      Uint8List(VtransApiClient.maxUploadBytes + 1024),
    );
    expect(bigMp3.name, 'long_meeting.mp3');
    expect(bigMp3.bytes.length, VtransApiClient.maxUploadBytes + 1024);

    final longWav = AudioClip.parse(
      'long.wav',
      WavCodec.createSilentWav(seconds: 65),
    );
    expect(longWav.seconds, closeTo(65, 0.05));
  });

  test('exports valid PDF and OOXML DOCX files with Vietnamese content', () async {
    final fontBytes = await File('assets/fonts/Inter.ttf').readAsBytes();
    final font = pw.Font.ttf(ByteData.sublistView(fontBytes));
    final result = _sampleResult();

    bool isMine(AudioSegment seg) => seg.turn.speakerName == 'Speaker 1';
    String speakerLabel(AudioSegment seg) => seg.turn.speakerName ?? 'Unknown';

    final pdfBytes = await AudioDocumentExporter.buildTranslationPdf(
      result: result,
      isMine: isMine,
      speakerLabel: speakerLabel,
      locale: 'vi',
      font: font,
    );
    expect(pdfBytes.length, greaterThan(500));
    expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');

    final translationDocx = AudioDocumentExporter.buildTranslationDocx(
      result: result,
      isMine: isMine,
      speakerLabel: speakerLabel,
      locale: 'vi',
    );
    expect(translationDocx.sublist(0, 4), [0x50, 0x4B, 0x03, 0x04]);
    final translationText = utf8.decode(translationDocx, allowMalformed: true);
    expect(translationText, contains('[Content_Types].xml'));
    expect(translationText, contains('_rels/.rels'));
    expect(translationText, contains('word/document.xml'));
    expect(translationText, contains('[TÔI]'));
    expect(translationText, contains('NGƯỜI KHÁC — Speaker 2'));
    expect(translationText, contains('Em dùng bộ lọc thông thấp.'));
    expect(translationText, contains('Vui lòng kiểm tra suy hao phản xạ S11.'));

    final minutesDocx = AudioDocumentExporter.buildMinutesDocx(
      result: result,
      locale: 'vi',
    );
    expect(minutesDocx.sublist(0, 4), [0x50, 0x4B, 0x03, 0x04]);
    final minutesText = utf8.decode(minutesDocx, allowMalformed: true);
    expect(minutesText, contains('BIÊN BẢN TÓM TẮT CUỘC HỌP'));
    expect(minutesText, contains('bộ lọc thông thấp bậc hai'));
    expect(minutesText, contains('Họp đồ án tầng thu RF'));
  });

  testWidgets(
    'hides limit/settings gate, shows translate button after pick, separates speakers, and exports 3 files',
    (tester) async {
      final pending = Completer<AudioTranslationResult>();
      final clip = AudioClip.parse('meeting.wav', WavCodec.createSilentWav());
      final exports = <({String filename, Uint8List bytes, String mimeType})>[];
      int picks = 0, calls = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AudioFileForm(
              pick: () async => ++picks == 1 ? clip : null,
              onExport: ({
                required String filename,
                required Uint8List bytes,
                required String mimeType,
              }) async {
                exports.add((
                  filename: filename,
                  bytes: bytes,
                  mimeType: mimeType,
                ));
                return true;
              },
              translate: (file) async {
                expect(file, same(clip));
                if (++calls == 1) {
                  throw const VtransApiException(VtransErrorCode.requestFailed);
                }
                return pending.future;
              },
            ),
          ),
        ),
      );

      // No limit text and no settings gate box
      expect(find.textContaining('Tối đa'), findsNothing);
      expect(find.textContaining('Đăng nhập và kết nối FastAPI'), findsNothing);
      expect(find.text('Cài đặt'), findsNothing);
      expect(find.byKey(const Key('translate-audio-btn')), findsNothing);

      Future<void> tapFinder(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tapFinder(find.byKey(const Key('pick-audio-btn')));
      expect(find.text('meeting.wav'), findsOneWidget);
      expect(find.byKey(const Key('translate-audio-btn')), findsOneWidget);

      // Cancel pick keeps previous clip
      await tapFinder(find.byKey(const Key('pick-audio-btn')));
      expect(find.text('meeting.wav'), findsOneWidget);

      // First call fails -> shows retryable error
      await tapFinder(find.byKey(const Key('translate-audio-btn')));
      expect(calls, 1);
      expect(find.textContaining('Không kết nối được máy chủ'), findsOneWidget);

      // Second call succeeds
      await tapFinder(find.byKey(const Key('translate-audio-btn')));
      expect(calls, 2);
      pending.complete(_sampleResult());
      await tester.pumpAndSettle();

      // Export card, summary card, speaker separation visible
      expect(find.byKey(const Key('audio-export-card')), findsOneWidget);
      expect(find.byKey(const Key('audio-summary-card')), findsOneWidget);
      expect(find.text('I use a low-pass filter.'), findsOneWidget);
      expect(
        find.text('Vui lòng kiểm tra suy hao phản xạ S11.'),
        findsOneWidget,
      );

      // Pick Speaker 1 as "Tôi"
      await tapFinder(find.byKey(const Key('self-chip-name:speaker 1')));
      expect(find.text('Tôi'), findsOneWidget);
      expect(find.text('Những người còn lại · Speaker 2'), findsOneWidget);

      // Trigger all 3 exports (DOCX tested directly; PDF needs real font bytes in widget test)
      await tapFinder(find.byKey(const Key('export-translation-docx')));
      await tapFinder(find.byKey(const Key('export-minutes-docx')));
      expect(exports.length, 2);
      expect(exports[0].filename, 'hop_do_an_ban_dich.docx');
      expect(exports[0].bytes.sublist(0, 4), [0x50, 0x4B, 0x03, 0x04]);
      expect(exports[1].filename, 'hop_do_an_bien_ban_tom_tat.docx');
      expect(exports[1].bytes.sublist(0, 4), [0x50, 0x4B, 0x03, 0x04]);
      expect(find.byKey(const Key('export-translation-pdf')), findsOneWidget);
    },
  );

  testWidgets('AudioFileScreen renders cleanly in Demo mode without gate box', (
    tester,
  ) async {
    final repo = demoRepository();
    final vm = WorkspaceViewModel(repo);
    await vm.refresh();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AudioFileScreen(model: vm)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dịch tệp âm thanh'), findsOneWidget);
    expect(find.textContaining('Tối đa'), findsNothing);
    expect(find.textContaining('Đăng nhập và kết nối FastAPI'), findsNothing);
    vm.dispose();
    await repo.dispose();
  });
}
