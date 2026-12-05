import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtrans_app/data/repositories/demo_repository.dart';
import 'package:vtrans_app/data/services/supabase_gateway.dart';
import 'package:vtrans_app/data/services/vtrans_api_client.dart';
import 'package:vtrans_app/domain/meeting_minutes.dart';
import 'package:vtrans_app/domain/models/models.dart';
import 'package:vtrans_app/domain/wav_codec.dart';
import 'package:vtrans_app/ui/core/widgets/turn_row.dart';
import 'package:vtrans_app/ui/features/live_session/workspace_view_model.dart';

import '../support.dart';

void main() {
  test('minutes paginate across all 501 turns and synthesize formal minutes without turn listing', () async {
    final seed = jsonDecode(
      File('assets/demo.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final turns = seed['turns'] as List<dynamic>;
    final template = turns.first as Map<String, dynamic>;
    seed['turns'] = [
      for (var index = 1; index <= 500; index++)
        {...template, 'id': 'audit-$index', 'idx': index},
      {
        ...template,
        'id': 'audit-501',
        'idx': 501,
        'asr_text': 'Measure transmit power at 5.8 GHz before release.',
        'translation': 'Đo lại công suất phát ở 5,8 GHz trước khi xuất xưởng.',
      },
    ];
    final repo = DemoRepository.fromJson(seed);
    final model = WorkspaceViewModel(repo);
    addTearDown(repo.dispose);
    addTearDown(model.dispose);
    await model.refresh();
    expect(model.turns, hasLength(50));
    final saved = await model.generateAndSaveMinutes(model.sessionId!);
    expect(saved.summary, contains('5,8 GHz'));
    expect(saved.minutesMd, contains('5,8 GHz'));
    expect(saved.minutesMd, isNot(contains('### #01')));
    expect(saved.minutesMd, isNot(contains('### #501')));
    expect((await repo.sessions()).first.minutesMd, saved.minutesMd);
  });

  test('deleting a processing Demo turn discards its delayed event', () async {
    final repo = demoRepository();
    final id = (await repo.sessions()).first.id;
    final statuses = <String>[];
    final processingStarted = Completer<void>();
    final sub = repo.watchTurns(id).listen((turn) {
      statuses.add(turn.status);
      if (turn.status == 'processing') processingStarted.complete();
    });
    try {
      repo.addSampleTurn(id);
      await processingStarted.future.timeout(const Duration(seconds: 2));
      expect(statuses, ['processing']);
      await repo.deleteSessions([id]);
      await Future<void>.delayed(const Duration(milliseconds: 750));
      expect(await repo.turns(id), isEmpty);
      expect(statuses, ['processing']);
    } finally {
      await sub.cancel();
      await repo.dispose();
    }
  });

  test(
    'mock HTTP deletes only requested sessions and patches minutes',
    () async {
      final demo = demoRepository();
      addTearDown(demo.dispose);
      final session = (await demo.sessions()).first;
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        if (request.url.path == '/auth/v1/token') {
          return http.Response(
            jsonEncode({
              'access_token': 'fixture-access',
              'user': {'id': 'fixture-user'},
            }),
            200,
          );
        }
        requests.add(request);
        if (request.method == 'DELETE') return http.Response('', 204);
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {...session.toJson(), ...payload},
            ]),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final gateway = SupabaseGateway(
        supabaseUrl: 'https://fixture.invalid',
        publishableKey: 'sb_publishable_fixture',
        client: client,
      );
      addTearDown(gateway.dispose);
      await gateway.signIn('audit@example.invalid', 'fixture');
      await gateway.deleteSessions([]);
      await gateway.deleteSessions(['a']);
      await gateway.deleteSessions(['a', 'b']);
      final time = DateTime.utc(2026, 11, 20);
      final result = await gateway.saveSessionMinutes(
        sessionId: session.id,
        summary: 'Example',
        minutesMd: '# Minutes',
        summarizedAt: time,
      );
      expect(requests.map((r) => r.method), ['DELETE', 'DELETE', 'PATCH']);
      expect(requests.map((r) => r.url.path).toSet(), {'/rest/v1/sessions'});
      expect(requests.map((r) => r.url.queryParameters['id']), [
        'eq.a',
        'in.(a,b)',
        'eq.${session.id}',
      ]);
      expect(jsonDecode(requests.last.body), {
        'summary': 'Example',
        'minutes_md': '# Minutes',
        'summarized_at': time.toIso8601String(),
      });
      expect(result.minutesMd, '# Minutes');
      expect(result.summarizedAt, time);
    },
  );

  test(
    'MeetingMinutesGenerator produces structured VI & EN minutes and excludes incomplete turns',
    () async {
      final repo = demoRepository();
      addTearDown(repo.dispose);
      final session = (await repo.sessions()).first;
      final speakers = await repo.speakers();
      final baseTurns = await repo.turns(session.id, limit: 100);
      final turns = [
        ...baseTurns,
        Turn.fromJson({
          ...baseTurns.first.toJson(),
          'id': 'incomplete-processing',
          'idx': 998,
          'status': 'processing',
          'translation': null,
        }),
        Turn.fromJson({
          ...baseTurns.first.toJson(),
          'id': 'incomplete-error',
          'idx': 999,
          'status': 'error',
          'asr_text': 'error turn',
          'translation': null,
        }),
      ];
      final now = DateTime.utc(2026, 11, 20, 12, 0);

      final vi = MeetingMinutesGenerator.generate(
        session: session,
        turns: turns,
        speakers: speakers,
        locale: 'vi',
        now: now,
      );
      expect(vi.validTurnCount, baseTurns.length);
      expect(vi.generatedAt, now);
      expect(vi.summary, contains(session.title));
      expect(vi.summary, contains('Nội dung chính:'));
      expect(vi.summary, contains('Hướng xử lý tiếp theo:'));
      expect(vi.summary, isNot(contains('Dạ thưa thầy')));
      expect(vi.summary, isNot(contains('Dạ vâng')));
      expect(vi.summary, isNot(contains(r'$1')));
      expect(vi.summary, isNot(contains('[#01')));
      expect(vi.summary, isNot(contains('[#02')));
      expect(vi.summary, isNot(contains('[#09')));
      expect(vi.summary, isNot(contains('[#10')));
      expect(vi.summary, contains('2,4 GHz'));
      expect(vi.summary, contains('16 dB'));
      expect(vi.summary, contains('Nyquist'));
      expect(vi.summary, contains('SNR'));
      expect(vi.topTerms, isNotEmpty);
      expect(vi.minutesMd, contains('BIÊN BẢN CUỘC HỌP'));
      expect(vi.minutesMd, contains('I. THÔNG TIN CHUNG'));
      expect(vi.minutesMd, contains('II. NỘI DUNG THẢO LUẬN CHÍNH'));
      expect(vi.minutesMd, contains('III. KẾT LUẬN & CÔNG VIỆC TIẾP THEO'));
      expect(vi.minutesMd, contains('IV. THUẬT NGỮ CHUYÊN NGÀNH TRỌNG TÂM'));
      expect(vi.minutesMd, contains('Giảng viên'));
      expect(vi.minutesMd, contains('Sinh viên'));
      expect(vi.minutesMd, isNot(contains('### #01')));
      expect(vi.minutesMd, isNot(contains('Nguyên bản:')));
      expect(vi.minutesMd, isNot(contains('Bản dịch:')));
      expect(vi.minutesMd, isNot(contains('#998')));
      expect(vi.minutesMd, isNot(contains('#999')));

      final en = MeetingMinutesGenerator.generate(
        session: session,
        turns: turns,
        speakers: speakers,
        locale: 'en',
        now: now,
      );
      expect(en.validTurnCount, baseTurns.length);
      expect(en.summary, contains(session.title));
      expect(en.summary, contains('Key points:'));
      expect(en.summary, contains('Next steps:'));
      expect(en.summary, isNot(contains('Good morning Minh')));
      expect(en.summary, isNot(contains('Yes sir')));
      expect(en.summary, isNot(contains(r'$1')));
      expect(en.summary, isNot(contains('[#02')));
      expect(en.summary, contains('2.4 GHz'));
      expect(en.summary, contains('-16 dB'));
      expect(en.minutesMd, contains('MEETING MINUTES'));
      expect(en.minutesMd, contains('I. GENERAL INFORMATION'));
      expect(en.minutesMd, contains('II. KEY DISCUSSION'));
      expect(en.minutesMd, contains('III. CONCLUSIONS & ACTION ITEMS'));
      expect(en.minutesMd, contains('IV. KEY TERMINOLOGY'));
      expect(en.minutesMd, contains('Lecturer'));
      expect(en.minutesMd, contains('Student'));
      expect(en.minutesMd, isNot(contains('### #01')));
      expect(en.minutesMd, isNot(contains('Original:')));
      expect(en.minutesMd, isNot(contains('Translation:')));
    },
  );

  test('MeetingMinutesGenerator handles empty sessions and custom roles cleanly', () async {
    final repo = demoRepository();
    addTearDown(repo.dispose);
    final session = (await repo.sessions()).first;
    final vi = MeetingMinutesGenerator.generate(
      session: session,
      turns: const [],
      speakers: const [],
      locale: 'vi',
    );
    expect(vi.validTurnCount, 0);
    expect(vi.topTerms, isEmpty);
    expect(vi.summary, contains('Chưa có lượt nói hoàn tất'));
    expect(vi.minutesMd, contains('Chưa ghi nhận nội dung trao đổi.'));

    final en = MeetingMinutesGenerator.generate(
      session: session,
      turns: const [],
      speakers: const [],
      locale: 'en',
    );
    expect(en.validTurnCount, 0);
    expect(en.summary, contains('No completed turns'));
    expect(en.minutesMd, contains('No discussion recorded.'));

    final baseTurns = await repo.turns(session.id, limit: 1);
    final reviewer = Speaker.fromJson({
      'id': 'sp-reviewer',
      'owner': 'u',
      'name': 'TS. Hùng',
      'role': 'Phản biện',
      'lang': 'vi',
      'created_at': '2026-11-22T00:00:00Z',
    });
    expect(isSelfSpeaker(reviewer), isFalse);
    final customMinutes = MeetingMinutesGenerator.generate(
      session: session,
      turns: [
        Turn.fromJson({
          ...baseTurns.first.toJson(),
          'id': 'turn-custom-role',
          'speaker_id': reviewer.id,
          'src_lang': 'vi',
          'tgt_lang': 'en',
          'asr_text': 'Đo lại công suất phát ở 2,4 GHz.',
          'translation': 'Re-measure transmit power at 2.4 GHz.',
        }),
      ],
      speakers: [reviewer],
      locale: 'vi',
    );
    expect(customMinutes.summary, contains('TS. Hùng (Phản biện)'));
    expect(customMinutes.minutesMd, contains('TS. Hùng (Phản biện)'));
  });

  test(
    'WorkspaceViewModel deleteSessions handles single, bulk, all delete and recovery',
    () async {
      final repo = demoRepository();
      final model = WorkspaceViewModel(repo);
      addTearDown(repo.dispose);
      addTearDown(model.dispose);
      await model.refresh();

      final initialId = model.sessionId!;
      final extra1 = await repo.saveSession(
        title: 'Phiên phụ 1',
        mode: 'glossary',
        historyTurns: 4,
      );
      final extra2 = await repo.saveSession(
        title: 'Phiên phụ 2',
        mode: 'independent',
        historyTurns: 0,
      );
      await model.refresh(selectSession: extra2.id);
      expect(model.sessions, hasLength(3));

      // Single delete of active session switches to a remaining session
      await model.deleteSessions([extra2.id]);
      expect(model.sessions, hasLength(2));
      expect(model.sessionId, isNot(extra2.id));
      expect(model.sessionId, isNotNull);

      // Delete all remaining sessions clears turns & unbinds devices
      await model.deleteSessions([initialId, extra1.id]);
      expect(model.sessions, isEmpty);
      expect(model.sessionId, isNull);
      expect(model.turns, isEmpty);
      expect(
        model.devices.every((d) => d.activeSessionId == null),
        isTrue,
      );

      // Creating a session, speaker & sample turn after deleting all still works
      final fresh = await repo.saveSession(
        title: 'Phiên mới sau khi xóa hết',
        mode: 'glossary_history',
        historyTurns: 6,
      );
      final sp = await model.createSpeaker(
        name: 'TS. An',
        role: 'teacher',
        lang: 'vi',
      );
      await model.refresh(selectSession: fresh.id);
      expect(model.sessionId, fresh.id);
      expect(model.speakers.any((s) => s.id == sp.id), isTrue);

      repo.addSampleTurn(fresh.id);
      await Future<void>.delayed(const Duration(milliseconds: 650));
      expect(model.turns, hasLength(1));
      expect(model.turns.first.status, 'ok');

      // Attach speaker to a second session without changing active session, then delete speaker
      final second = await repo.saveSession(
        title: 'Phiên chọn tham gia',
        mode: 'glossary',
        historyTurns: 0,
      );
      await model.refresh(selectSession: fresh.id);
      await model.attachSpeaker(sp.id, targetSessionId: second.id);
      expect(await repo.sessionSpeakerIds(second.id), contains(sp.id));
      expect(await repo.sessionSpeakerIds(fresh.id), isNot(contains(sp.id)));

      await model.deleteSpeaker(sp.id);
      expect(model.speakers.any((s) => s.id == sp.id), isFalse);
      expect(await repo.sessionSpeakerIds(second.id), isNot(contains(sp.id)));
      await expectLater(
        () => repo.deleteSpeaker('missing-speaker'),
        throwsA(isA<VtransApiException>()),
      );
    },
  );

  test(
    'GlossaryTerm resolves displayAbbreviation, round-trips abbr and validates input',
    () {
      final explicit = GlossaryTerm.fromJson({
        'id': 1,
        'vi': 'bộ khuếch đại công suất',
        'en': 'power amplifier',
        'abbr': ' PA ',
        'aliases_vi': const <String>[],
        'aliases_en': const <String>['AMP'],
        'category': null,
        'note': null,
      });
      expect(explicit.displayAbbreviation, 'PA');
      expect(explicit.toJson()['abbr'], ' PA ');
      expect(
        GlossaryTerm.fromJson(explicit.toJson()).toJson(),
        explicit.toJson(),
      );

      final fromAlias = GlossaryTerm.fromJson({
        'id': 2,
        'vi': 'bộ lọc thông thấp',
        'en': 'low-pass filter',
        'aliases_vi': const <String>[],
        'aliases_en': const <String>['sidelobe', 'LPF', 'low pass filter'],
        'category': null,
        'note': null,
      });
      expect(fromAlias.displayAbbreviation, 'LPF');
      expect(fromAlias.toJson().containsKey('abbr'), isFalse);

      final noMatch = GlossaryTerm.fromJson({
        'id': 3,
        'vi': 'búp phụ',
        'en': 'sidelobe',
        'aliases_vi': const <String>[],
        'aliases_en': const <String>['side lobe', 'sidelobe'],
        'category': null,
        'note': null,
      });
      expect(noMatch.displayAbbreviation, isNull);

      final validated = GlossaryTerm.validateInput(
        abbreviation: '  OFDM ',
        en: '  orthogonal frequency division multiplexing ',
        vi: ' ghép kênh phân chia theo tần số trực giao ',
      );
      expect(validated.abbr, 'OFDM');
      expect(validated.en, 'orthogonal frequency division multiplexing');
      expect(validated.vi, 'ghép kênh phân chia theo tần số trực giao');

      expect(
        () => GlossaryTerm.validateInput(abbreviation: '', en: '', vi: 'abc'),
        throwsFormatException,
      );
      expect(
        () => GlossaryTerm.validateInput(
          abbreviation: 'A' * 33,
          en: 'test',
          vi: 'kiểm thử',
        ),
        throwsFormatException,
      );
      expect(
        () => GlossaryTerm.validateInput(
          abbreviation: 'A',
          en: 'e' * 121,
          vi: 'việt',
        ),
        throwsFormatException,
      );
    },
  );

  test(
    'WorkspaceViewModel clears saved minutes while keeping turns and adds glossary terms',
    () async {
      final repo = demoRepository();
      final model = WorkspaceViewModel(repo);
      addTearDown(repo.dispose);
      addTearDown(model.dispose);
      await model.refresh();

      final initialTurns = model.turns.length;
      final sessionId = model.sessionId!;

      final generated = await model.generateAndSaveMinutes(
        sessionId,
        locale: 'vi',
      );
      expect(generated.summary, isNotNull);
      expect(generated.minutesMd, isNotNull);
      expect(generated.summarizedAt, isNotNull);

      final cleared = await model.clearSessionMinutes(sessionId);
      expect(cleared.summary, isNull);
      expect(cleared.minutesMd, isNull);
      expect(cleared.summarizedAt, isNull);
      expect(model.session?.summary, isNull);
      expect(model.session?.minutesMd, isNull);
      expect(model.session?.summarizedAt, isNull);
      expect(model.turns, hasLength(initialTurns));

      final created = await model.createGlossaryTerm(
        abbreviation: 'AGC',
        en: 'automatic gain control',
        vi: 'điều khiển độ lợi tự động',
      );
      expect(created.displayAbbreviation, 'AGC');
      expect(model.glossary.first.id, created.id);

      await model.refresh();
      expect(model.glossary.any((t) => t.id == created.id), isTrue);

      await expectLater(
        () => model.createGlossaryTerm(
          abbreviation: 'AGC',
          en: 'AUTOMATIC GAIN CONTROL',
          vi: 'Điều Khiển Độ Lợi Tự Động',
        ),
        throwsA(
          isA<VtransApiException>()
              .having((e) => e.code, 'code', VtransErrorCode.deviceConflict)
              .having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      final updated = await model.updateGlossaryTerm(
        created.id,
        abbreviation: 'VGA',
        en: 'variable gain amplifier',
        vi: 'bộ khuếch đại điều khiển',
      );
      expect(updated.id, created.id);
      expect(updated.displayAbbreviation, 'VGA');
      expect(model.glossary.first.en, 'variable gain amplifier');
      expect(model.glossary.first.vi, 'bộ khuếch đại điều khiển');

      final existingOther = model.glossary.last;
      await expectLater(
        () => model.updateGlossaryTerm(
          created.id,
          abbreviation: 'DUP',
          en: existingOther.en,
          vi: existingOther.vi,
        ),
        throwsA(
          isA<VtransApiException>()
              .having((e) => e.code, 'code', VtransErrorCode.deviceConflict)
              .having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      await expectLater(
        () => model.updateGlossaryTerm(
          999999,
          abbreviation: 'X',
          en: 'unknown',
          vi: 'không rõ',
        ),
        throwsA(
          isA<VtransApiException>()
              .having((e) => e.code, 'code', VtransErrorCode.notFound)
              .having((e) => e.statusCode, 'statusCode', 404),
        ),
      );

      await model.deleteGlossaryTerm(created.id);
      expect(model.glossary.any((t) => t.id == created.id), isFalse);
      await model.refresh();
      expect(model.glossary.any((t) => t.id == created.id), isFalse);

      await expectLater(
        () => model.deleteGlossaryTerm(created.id),
        throwsA(
          isA<VtransApiException>()
              .having((e) => e.code, 'code', VtransErrorCode.notFound)
              .having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    },
  );

  test(
    'WavCodec encodes resampled PCM16 WAV and WorkspaceViewModel tracks device connection and local audio',
    () async {
      final resampled = WavCodec.encodePcm16Mono(
        List<double>.generate(4800, (i) => i.isEven ? 0.25 : -0.25),
        sourceSampleRate: 48000,
        targetSampleRate: 16000,
      );
      VtransApiClient.validateWavBytes(resampled);
      final duration = WavCodec.estimateDurationSeconds(resampled);
      expect(duration, isNotNull);
      expect(duration!, closeTo(0.1, 0.01));

      expect(
        isSelfSpeaker(
          Speaker.fromJson({
            'id': 's1',
            'owner': 'u',
            'name': 'Minh',
            'role': 'student',
            'lang': 'vi',
            'created_at': '2026-11-22T00:00:00Z',
          }),
        ),
        isTrue,
      );
      expect(
        isSelfSpeaker(
          Speaker.fromJson({
            'id': 's2',
            'owner': 'u',
            'name': 'Prof. Smith',
            'role': 'teacher',
            'lang': 'en',
            'created_at': '2026-11-22T00:00:00Z',
          }),
        ),
        isFalse,
      );
      expect(
        isSelfSpeaker(
          Speaker.fromJson({
            'id': 's3',
            'owner': 'u',
            'name': 'TS. Bình',
            'role': 'other',
            'lang': 'vi',
            'created_at': '2026-11-22T00:00:00Z',
          }),
        ),
        isFalse,
      );
      expect(isSelfSpeaker(null), isFalse);

      final repo = demoRepository();
      final model = WorkspaceViewModel(repo);
      addTearDown(repo.dispose);
      addTearDown(model.dispose);
      await model.refresh();

      // Demo seed device has lastSeen == null -> disconnected
      expect(model.isDeviceConnected(), isFalse);

      final baseNow = DateTime.utc(2026, 11, 22, 12, 0, 0);
      final sid = model.sessionId!;
      model.devices = [
        Device(
          id: 'dev-online',
          owner: 'u',
          name: 'ESP32 Desk',
          activeSessionId: sid,
          enrollSpeakerId: null,
          lastSeen: baseNow.subtract(const Duration(seconds: 45)),
        ),
      ];
      expect(model.isDeviceConnected(now: baseNow), isTrue);

      model.devices = [
        Device(
          id: 'dev-stale',
          owner: 'u',
          name: 'ESP32 Desk',
          activeSessionId: sid,
          enrollSpeakerId: null,
          lastSeen: baseNow.subtract(const Duration(minutes: 3)),
        ),
      ];
      expect(model.isDeviceConnected(now: baseNow), isFalse);

      final wav = WavCodec.createSilentWav(seconds: 1.5);
      final uploaded = await model.uploadTurnAudio(wav, filename: 'app-mic.wav');
      expect(model.localAudio(uploaded.id), equals(wav));
      expect(model.hasPlayableAudio(uploaded), isTrue);
      expect(model.hasPlayableAudio(model.turns.first), isFalse);

      Uint8List? played;
      var stopCalls = 0;
      await model.toggleAudio(
        uploaded,
        onPlayBytes: (bytes, _) async => played = bytes,
        onStop: () async => stopCalls++,
      );
      expect(played, equals(wav));
      expect(model.playingTurnId, uploaded.id);

      await model.toggleAudio(
        uploaded,
        onPlayBytes: (bytes, _) async => played = bytes,
        onStop: () async => stopCalls++,
      );
      expect(stopCalls, 2);
      expect(model.playingTurnId, isNull);
    },
  );
}
