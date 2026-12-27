import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtrans_app/data/services/audio_file_picker.dart';
import 'package:vtrans_app/data/services/vtrans_api_client.dart';
import 'package:vtrans_app/domain/models/turn.dart';
import 'package:vtrans_app/domain/models/audio_segment.dart';
import 'package:vtrans_app/domain/wav_codec.dart';
import 'package:vtrans_app/l10n/app_localizations.dart';
import 'package:vtrans_app/ui/core/theme/app_theme.dart';
import 'package:vtrans_app/ui/features/audio_file/audio_file_screen.dart';

void main() {
  test('rejects invalid, oversized and overlong files before upload', () {
    expect(
      () => AudioClip.parse('bad.wav', Uint8List(100)),
      throwsA(isA<VtransApiException>()),
    );
    expect(
      () => AudioClip.parse(
        'big.wav',
        Uint8List(VtransApiClient.maxUploadBytes + 1),
      ),
      throwsA(
        isA<VtransApiException>().having(
          (e) => e.code,
          'code',
          VtransErrorCode.audioTooLarge,
        ),
      ),
    );
    expect(
      () => AudioClip.parse('long.wav', WavCodec.createSilentWav(seconds: 61)),
      throwsA(isA<AudioFileTooLong>()),
    );
    expect(
      AudioClip.parse('ok.wav', WavCodec.createSilentWav(seconds: 60)).seconds,
      60,
    );
  });

  testWidgets(
    'file selection, cancel, retry, single submission and bilingual result',
    (tester) async {
      final pending = Completer<Turn>();
      final clip = AudioClip.parse('meeting.wav', WavCodec.createSilentWav());
      int picks = 0, calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AudioFileForm(
              destination: 'Meeting',
              pick: () async => ++picks == 1 ? clip : null,
              translate: (file) async {
                expect(file, same(clip));
                if (++calls == 1) {
                  throw const VtransApiException(VtransErrorCode.requestFailed);
                }
                return [
                  AudioSegment(
                    await pending.future,
                    Duration.zero,
                    const Duration(seconds: 1),
                  ),
                ];
              },
            ),
          ),
        ),
      );
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('Chọn tệp WAV');
      await tap('Đổi tệp');
      expect(find.text('meeting.wav'), findsOneWidget);
      await tap('Dịch âm thanh');
      await tap('Dịch âm thanh');
      await tap('Đang nhận dạng và dịch…');
      expect(calls, 2);
      pending.complete(
        Turn.fromJson({
          'id': 't',
          'session_id': 's',
          'idx': 1,
          'spk_score': 0.0,
          'spk_margin': 0.0,
          'duration_s': 1.0,
          'status': 'ok',
          'asr_text': 'Xin chào',
          'translation': 'Hello',
          'glossary_hits': <String>[],
          'created_at': '2026-12-24T10:00:00Z',
        }),
      );
      await tester.pumpAndSettle();
      expect(find.text('Xin chào'), findsOneWidget);
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('Dịch âm thanh'), findsNothing);
    },
  );
}
