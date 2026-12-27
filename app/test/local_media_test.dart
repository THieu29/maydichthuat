import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtrans_app/data/services/audio_file_picker.dart';
import 'package:vtrans_app/data/services/vtrans_api_client.dart';
import 'package:vtrans_app/domain/models/audio_segment.dart';
import 'package:vtrans_app/domain/wav_codec.dart';
import 'package:vtrans_app/l10n/app_localizations.dart';
import 'package:vtrans_app/ui/core/theme/app_theme.dart';
import 'package:vtrans_app/ui/features/audio_file/voice_controls.dart';

void main() {
  test('reference is never sent to remote hosts or without consent', () async {
    int calls = 0;
    final bytes = WavCodec.createSilentWav(seconds: 4);
    VtransApiClient api(String url) => VtransApiClient(
      baseUrl: url,
      accessToken: () => 'test',
      client: MockClient((r) async {
        calls++;
        expect(r.url.host, '127.0.0.1');
        expect(r.followRedirects, isFalse);
        return http.Response.bytes(bytes, 200);
      }),
    );
    for (final remote in [
      'https://example.com',
      'https://localhost.example.com',
    ]) {
      await expectLater(
        api(remote).renderVoice('s', 't', bytes, consent: true),
        throwsA(isA<VtransApiException>()),
      );
    }
    final local = api('http://127.0.0.1:8000');
    await expectLater(
      local.renderVoice('s', 't', bytes, consent: false),
      throwsA(isA<VtransApiException>()),
    );
    expect(calls, 0);
    expect(await local.renderVoice('s', 't', bytes, consent: true), bytes);
    expect(calls, 1);
  });

  testWidgets(
    'changing a voice clears consent and selection does not synthesize',
    (tester) async {
      final segment = AudioSegment.fromJson({
        'id': 't',
        'session_id': 's',
        'idx': 1,
        'start_ms': 62000,
        'end_ms': 68000,
        'status': 'ok',
        'translation': 'Hello',
        'glossary_hits': <Object>[],
      });
      expect(segment.range, '01:02 – 01:08');
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VoiceControls(
              segments: [segment],
              pick: () async => AudioClip.parse(
                'voice.wav',
                WavCodec.createSilentWav(seconds: 4),
              ),
              render: (t, b, c) async {
                calls++;
                return Uint8List(0);
              },
            ),
          ),
        ),
      );
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Chọn mẫu giọng WAV'));
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tap(find.byType(Checkbox));
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      await tap(find.text('Bỏ mẫu'));
      await tap(find.text('Chọn mẫu giọng WAV'));
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(calls, 0);
    },
  );
}
