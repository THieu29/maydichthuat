import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtrans_app/bootstrap.dart';
import 'package:vtrans_app/data/repositories/auth_repository.dart';
import 'package:vtrans_app/data/repositories/live_workspace_repository.dart';
import 'package:vtrans_app/data/services/oauth_launcher.dart';
import 'package:vtrans_app/data/services/realtime_socket.dart';
import 'package:vtrans_app/data/services/supabase_gateway.dart';
import 'package:vtrans_app/data/services/vtrans_api_client.dart';
import 'package:vtrans_app/domain/models/app_config.dart';
import 'package:vtrans_app/ui/features/live_session/workspace_view_model.dart';
import 'package:vtrans_app/ui/features/settings/settings_view_model.dart';

import '../support.dart';

http.Response jsonResponse(Object? body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

Uint8List validWavBytes([int payloadBytes = 64]) {
  final out = BytesBuilder()
    ..add(ascii.encode('RIFF'))
    ..add(const [36, 0, 0, 0])
    ..add(ascii.encode('WAVE'))
    ..add(ascii.encode('fmt '))
    ..add(const [16, 0, 0, 0, 1, 0, 1, 0, 128, 62, 0, 0, 0, 125, 0, 0, 2, 0, 16, 0])
    ..add(ascii.encode('data'))
    ..add(const [0, 0, 0, 0])
    ..add(List<int>.filled(payloadBytes, 0));
  return out.toBytes();
}

final class FakeRealtimeSocket implements RealtimeSocket {
  final _incoming = StreamController<String>.broadcast();
  final List<String> sent = [];
  bool closed = false;

  @override
  Stream<String> get messages => _incoming.stream;

  @override
  void send(String data) {
    sent.add(data);
  }

  void emitRecord(String eventType, Map<String, dynamic> record) {
    _incoming.add(
      jsonEncode({
        'topic': 'realtime:public:turns:session_id=eq.${record['session_id']}',
        'event': 'postgres_changes',
        'payload': {
          'data': {
            'type': eventType,
            'record': record,
          },
        },
      }),
    );
  }

  @override
  Future<void> close() async {
    closed = true;
    await _incoming.close();
  }
}

void main() {
  test('my speaker is saved for one account and reset after sign out', () async {
    var writes = 0;
    final gateway = SupabaseGateway(
      supabaseUrl: 'https://project.supabase.co',
      publishableKey: 'sb_publishable_fixture',
      client: MockClient((request) async {
        if (request.method == 'PUT') {
          expect(request.url.path, '/auth/v1/user');
          final data = jsonDecode(request.body) as Map<String, dynamic>;
          expect(data, {'data': {'vtrans_speaker_id': 'teacher'}});
          writes++;
          return jsonResponse({'id': 'account-a', 'user_metadata': data['data']});
        }
        if (request.url.path == '/auth/v1/user') {
          return jsonResponse({'id': 'account-b'});
        }
        if (request.url.path == '/auth/v1/logout') return http.Response('', 204);
        return jsonResponse({
          'access_token': 'test',
          'user': {'id': 'account-a', 'user_metadata': {'vtrans_speaker_id': 'first'}},
        });
      }),
    );
    addTearDown(gateway.dispose);
    await gateway.signIn('a@example.com', 'test');
    expect(gateway.mySpeakerId, 'first');
    await gateway.setMySpeaker('teacher');
    expect(writes, 1);
    expect(gateway.mySpeakerId, 'teacher');
    await gateway.signOut();
    expect(gateway.mySpeakerId, isNull);
    expect(await gateway.completeOAuthSession(accessToken: 'test'), isTrue);
    expect(gateway.userId, 'account-b');
    expect(gateway.mySpeakerId, isNull);
  });
  final seed = jsonDecode(
    File('assets/demo.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final sampleSession =
      Map<String, dynamic>.from((seed['sessions'] as List<dynamic>).first as Map);
  final sampleDevice =
      Map<String, dynamic>.from((seed['devices'] as List<dynamic>).first as Map);
  final sampleSpeaker =
      Map<String, dynamic>.from((seed['speakers'] as List<dynamic>).first as Map);
  final sampleTurn =
      Map<String, dynamic>.from((seed['turns'] as List<dynamic>).first as Map);
  final sampleGlossary =
      Map<String, dynamic>.from((seed['glossary'] as List<dynamic>).first as Map);

  group('VtransApiClient HTTP & error contract', () {
    test('healthz, bindDeviceSession, armDeviceEnrollment, enrollSpeaker, uploadSessionTurn succeed', () async {
      final requests = <http.BaseRequest>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/healthz') {
          return jsonResponse({
            'ok': true,
            'vad': 'silero',
            'speaker_model': '3dspeaker',
            'stt': ['groq/whisper-large-v3'],
            'llm': ['groq/llama-3.3-70b-versatile'],
            'eval_mode': false,
          });
        }
        expect(request.headers['Authorization'], 'Bearer jwt-token-123');
        if (request.url.path == '/v1/devices/desk-01/session') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse({
            'device_id': 'desk-01',
            'active_session_id': body['session_id'],
          });
        }
        if (request.url.path == '/v1/devices/desk-01/enroll') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse({
            'device_id': 'desk-01',
            'enroll_speaker_id': body['speaker_id'],
          });
        }
        if (request.url.path == '/v1/speakers/spk_teacher/enroll') {
          return jsonResponse({
            'speaker_id': 'spk_teacher',
            'speech_seconds': 3.4,
            'enroll_seconds': 7.2,
          });
        }
        if (request.url.path == '/v1/sessions/sess-1/turns') {
          return jsonResponse({
            'type': 'turn',
            'turn_id': 'uploaded-turn-1',
            'session_id': 'sess-1',
            'idx': 15,
            'status': 'ok',
            'speaker_id': 'spk_teacher',
            'speaker': 'TS. Hoàng',
            'role': 'teacher',
            'src_lang': 'en',
            'tgt_lang': 'vi',
            'lid_method': 'speaker',
            'spk_score': 0.88,
            'asr_text': 'Check the low-pass filter.',
            'translation': 'Kiểm tra bộ lọc thông thấp.',
            't_total_ms': 410,
            'error': null,
          });
        }
        return http.Response('Not found', 404);
      });

      final api = VtransApiClient(
        baseUrl: 'https://api.example.com',
        accessToken: () => 'jwt-token-123',
        client: client,
      );

      final health = await api.healthz();
      expect(health.ok, isTrue);
      expect(health.vad, 'silero');

      await api.bindDeviceSession('desk-01', 'sess-1');
      await api.armDeviceEnrollment('desk-01', 'spk_teacher');

      final enrolled = await api.enrollSpeaker('spk_teacher', validWavBytes());
      expect(enrolled.speakerId, 'spk_teacher');
      expect(enrolled.enrollSeconds, 7.2);

      final turn = await api.uploadSessionTurn(
        'sess-1',
        validWavBytes(),
        clock: DateTime.utc(2026, 11, 19),
      );
      expect(turn.id, 'uploaded-turn-1');
      expect(turn.idx, 15);
      expect(turn.status, 'ok');
      expect(turn.speakerName, 'TS. Hoàng');
      expect(turn.speakerRole, 'teacher');
      expect(requests, hasLength(5));
    });

    test('maps 400, 401, 404, 409, 413, 422, 503 and malformed JSON accurately', () async {
      for (final (status, expectedCode) in [
        (400, VtransErrorCode.invalidAudio),
        (401, VtransErrorCode.sessionExpired),
        (404, VtransErrorCode.notFound),
        (409, VtransErrorCode.deviceConflict),
        (413, VtransErrorCode.audioTooLarge),
        (422, VtransErrorCode.rejectedAudio),
        (503, VtransErrorCode.requestFailed),
      ]) {
        final api = VtransApiClient(
          baseUrl: 'https://api.example.com',
          accessToken: () => 'jwt-token',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'detail': 'error-$status'}),
              status,
            ),
          ),
        );
        await expectLater(
          () => api.bindDeviceSession('desk-01', 'sess-1'),
          throwsA(
            isA<VtransApiException>()
                .having((e) => e.code, 'code', expectedCode)
                .having((e) => e.statusCode, 'statusCode', status),
          ),
        );
      }

      // Malformed JSON on 200 OK
      final badJsonApi = VtransApiClient(
        baseUrl: 'https://api.example.com',
        accessToken: () => 'jwt-token',
        client: MockClient((_) async => http.Response('not-json', 200)),
      );
      await expectLater(
        badJsonApi.healthz,
        throwsA(
          isA<VtransApiException>().having(
            (e) => e.code,
            'code',
            VtransErrorCode.requestFailed,
          ),
        ),
      );
    });

    test('validates WAV header and 2.5 MiB size limit before sending', () async {
      var called = false;
      final api = VtransApiClient(
        baseUrl: 'https://api.example.com',
        accessToken: () => 'jwt-token',
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );

      await expectLater(
        () => api.uploadSessionTurn('sess-1', [1, 2, 3]),
        throwsA(
          isA<VtransApiException>().having(
            (e) => e.code,
            'code',
            VtransErrorCode.invalidAudio,
          ),
        ),
      );
      await expectLater(
        () => api.uploadSessionTurn(
          'sess-1',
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
      expect(called, isFalse);
    });

    test('generateSessionMinutes parses server AI response and LiveWorkspaceRepository falls back cleanly', () async {
      final api = VtransApiClient(
        baseUrl: 'https://api.example.com',
        accessToken: () => 'jwt-token-123',
        client: MockClient((request) async {
          if (request.url.path == '/v1/sessions/sess-1/minutes' &&
              request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['locale'], 'vi');
            return jsonResponse({
              'session_id': 'sess-1',
              'summary': 'Tóm tắt AI từ máy chủ.',
              'minutes_md': '# BIÊN BẢN CUỘC HỌP\n- Nội dung AI',
              'summarized_at': '2026-11-20T12:00:00Z',
              'model': 'groq/llama-3.3-70b-versatile',
            });
          }
          return http.Response('Not found', 404);
        }),
      );

      final result = await api.generateSessionMinutes('sess-1', locale: 'vi');
      expect(result.sessionId, 'sess-1');
      expect(result.summary, 'Tóm tắt AI từ máy chủ.');
      expect(result.model, 'groq/llama-3.3-70b-versatile');

      final fallbackRepo = LiveWorkspaceRepository(
        gateway: SupabaseGateway(
          supabaseUrl: 'https://project.supabase.co',
          publishableKey: 'sb_publishable_fixture',
          client: MockClient((_) async => jsonResponse(const [])),
        ),
        api: api,
      );
      addTearDown(fallbackRepo.dispose);
      // 404 on unknown endpoint returns null so ViewModel falls back to local generator
      expect(await fallbackRepo.generateServerMinutes('missing-session'), isNull);
    });
  });

  group('SupabaseGateway explicit column selects, RLS CRUD, Storage & Realtime', () {
    test('never requests server-only columns and supports full live workflow', () async {
      final seenUris = <Uri>[];
      final socket = FakeRealtimeSocket();
      final client = MockClient((request) async {
        seenUris.add(request.url);
        final path = request.url.path;
        if (path == '/auth/v1/token') {
          return jsonResponse({
            'access_token': 'sb-jwt-token',
            'user': {'id': 'user-uuid-1'},
          });
        }
        if (path == '/auth/v1/logout') {
          return http.Response('', 204);
        }
        if (path == '/rest/v1/sessions') {
          if (request.method == 'POST' || request.method == 'PATCH') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body.containsKey('owner'), isFalse);
            return jsonResponse([
              {
                ...sampleSession,
                'title': body['title'],
                'translate_mode': body['translate_mode'],
                'history_turns': body['history_turns'],
                'lang_lock': body['lang_lock'],
              },
            ], 201);
          }
          return jsonResponse([sampleSession]);
        }
        if (path == '/rest/v1/devices') {
          final select = request.url.queryParameters['select'] ?? '';
          expect(select, isNot(contains('*')));
          expect(select, isNot(contains('token_hash')));
          return jsonResponse([sampleDevice]);
        }
        if (path == '/rest/v1/speakers') {
          if (request.method == 'DELETE') {
            return http.Response('', 204);
          }
          final select = request.url.queryParameters['select'] ?? '';
          expect(select, isNot(contains('*')));
          expect(select, isNot(contains('emb_enrolled')));
          expect(select, isNot(contains('emb_current')));
          if (request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body.keys.toSet(), {'name', 'role', 'lang'});
            return jsonResponse([
              {
                ...sampleSpeaker,
                'id': 'spk-new',
                'name': body['name'],
                'role': body['role'],
                'lang': body['lang'],
              },
            ], 201);
          }
          return jsonResponse([sampleSpeaker]);
        }
        if (path == '/rest/v1/session_speakers') {
          if (request.method == 'POST') {
            return http.Response('', 201);
          }
          return jsonResponse([
            {'speaker_id': sampleSpeaker['id']},
          ]);
        }
        if (path == '/rest/v1/turns') {
          return jsonResponse([sampleTurn]);
        }
        if (path == '/rest/v1/glossary_terms') {
          return jsonResponse([sampleGlossary]);
        }
        if (path == '/rest/v1/rpc/search_turns') {
          return jsonResponse([sampleTurn]);
        }
        if (path.startsWith('/storage/v1/object/sign/audio/')) {
          return jsonResponse({
            'signedURL': '/object/sign/audio/sess1/turn1.wav?token=signed123',
          });
        }
        return http.Response('Unhandled', 500);
      });

      final gateway = SupabaseGateway(
        supabaseUrl: 'https://project.supabase.co',
        publishableKey: 'sb_publishable_fixture',
        client: client,
        realtimeConnector: (_) async => socket,
      );

      await gateway.signIn('user@example.com', 'secret123');
      expect(gateway.userId, 'user-uuid-1');
      expect(gateway.accessToken, 'sb-jwt-token');

      final sessions = await gateway.sessions();
      final devices = await gateway.devices();
      final speakers = await gateway.speakers();
      final attached = await gateway.sessionSpeakerIds(sessions.first.id);
      expect(sessions, hasLength(1));
      expect(devices, hasLength(1));
      expect(speakers, hasLength(1));
      expect(attached, contains(speakers.first.id));

      final savedSession = await gateway.saveSession(
        title: 'Phiên mới',
        mode: 'glossary_history',
        historyTurns: 120,
      );
      expect(savedSession.title, 'Phiên mới');
      expect(savedSession.historyTurns, 120);
      await expectLater(
        () => gateway.saveSession(
          title: 'Phiên lỗi',
          mode: 'glossary',
          historyTurns: -1,
        ),
        throwsFormatException,
      );

      final createdSpeaker = await gateway.createSpeaker(
        name: 'Kỹ sư A',
        role: '  Kỹ sư RF  ',
        lang: 'vi',
      );
      expect(createdSpeaker.name, 'Kỹ sư A');
      expect(createdSpeaker.role, 'Kỹ sư RF');
      await expectLater(
        () => gateway.createSpeaker(
          name: 'Hợp lệ',
          role: '   ',
          lang: 'vi',
        ),
        throwsFormatException,
      );
      await expectLater(
        () => gateway.createSpeaker(
          name: 'Hợp lệ',
          role: 'r' * 61,
          lang: 'vi',
        ),
        throwsFormatException,
      );
      await gateway.attachSpeaker(sessions.first.id, createdSpeaker.id);
      await gateway.deleteSpeaker(createdSpeaker.id);
      await expectLater(
        () => gateway.deleteSpeaker('bad id'),
        throwsFormatException,
      );

      final searched = await gateway.searchTurns('trở kháng');
      expect(searched, hasLength(1));

      final signed = await gateway.signAudioUrl('sess1/turn1.wav');
      expect(
        signed.toString(),
        'https://project.supabase.co/storage/v1/object/sign/audio/sess1/turn1.wav?token=signed123',
      );
      await expectLater(
        () => gateway.signAudioUrl('../escape.wav'),
        throwsFormatException,
      );

      // Realtime INSERT + UPDATE (processing -> ok)
      final sessionId = sampleTurn['session_id'] as String;
      final events = <String>[];
      final sub = gateway.watchTurns(sessionId).listen((turn) {
        events.add('${turn.id}:${turn.status}:${turn.translation ?? ''}');
      });
      await Future<void>.delayed(Duration.zero);
      expect(socket.sent, hasLength(1));
      expect(socket.sent.single, contains('phx_join'));

      socket.emitRecord('INSERT', {
        ...sampleTurn,
        'id': 'rt-turn-1',
        'idx': 99,
        'status': 'processing',
        'translation': null,
      });
      socket.emitRecord('UPDATE', {
        ...sampleTurn,
        'id': 'rt-turn-1',
        'idx': 99,
        'status': 'ok',
        'translation': 'Bản dịch thời gian thực',
      });
      await Future<void>.delayed(Duration.zero);
      expect(events, [
        'rt-turn-1:processing:',
        'rt-turn-1:ok:Bản dịch thời gian thực',
      ]);

      await sub.cancel();
      expect(socket.closed, isTrue);

      await gateway.signOut();
      expect(gateway.userId, isNull);
      expect(gateway.accessToken, isNull);
      expect(seenUris, isNotEmpty);
      await gateway.dispose();
    });

    test('AppSessionCoordinator switches between Demo and Live repositories', () async {
      final demo = demoRepository();
      final settings = SettingsViewModel(
        MemoryConfigStore()
          ..value = const AppConfig(
            supabaseUrl: 'https://project.supabase.co',
            publishableKey: 'sb_publishable_fixture',
            apiUrl: 'https://api.example.com',
            demo: false,
          ),
      );
      await settings.load();
      final workspace = WorkspaceViewModel(demo);
      await workspace.refresh();

      final client = MockClient((request) async {
        return switch (request.url.path) {
          '/auth/v1/token' => jsonResponse({
            'access_token': 'live-jwt',
            'user': {'id': 'u-live'},
          }),
          '/auth/v1/logout' => http.Response('', 204),
          '/rest/v1/sessions' => jsonResponse([sampleSession]),
          '/rest/v1/devices' => jsonResponse([sampleDevice]),
          '/rest/v1/speakers' => jsonResponse([sampleSpeaker]),
          '/rest/v1/session_speakers' => jsonResponse(const []),
          '/rest/v1/turns' => jsonResponse([sampleTurn]),
          '/rest/v1/glossary_terms' => jsonResponse([sampleGlossary]),
          _ => jsonResponse(const {}),
        };
      });

      final coordinator = AppSessionCoordinator(
        settings: settings,
        workspace: workspace,
        demoRepository: demo,
        httpClient: client,
      );

      expect(workspace.repository.isDemo, isTrue);
      await coordinator.signIn('lecturer@edu.vn', 'pass1234');
      expect(coordinator.userId, 'u-live');
      expect(workspace.repository, isA<LiveWorkspaceRepository>());
      expect(workspace.repository.isDemo, isFalse);
      expect(workspace.turns, hasLength(1));

      await coordinator.signOut();
      expect(coordinator.userId, isNull);
      expect(workspace.repository.isDemo, isTrue);

      await coordinator.dispose();
      workspace.dispose();
      settings.dispose();
      await demo.dispose();
    });

    test(
      'SupabaseGateway clears session minutes and creates glossary terms cleanly',
      () async {
        final requests = <http.Request>[];
        var nextGlossaryId = 500;
        final client = MockClient((request) async {
          requests.add(request);
          final path = request.url.path;
          if (path == '/auth/v1/token') {
            return jsonResponse({
              'access_token': 'sb-jwt-token',
              'user': {'id': 'user-uuid-1'},
            });
          }
          if (path == '/rest/v1/sessions' && request.method == 'PATCH') {
            expect(request.url.queryParameters['id'], 'eq.sess-1');
            expect(
              request.headers['Prefer'],
              'return=representation',
            );
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body.keys.toSet(), {'summary', 'minutes_md', 'summarized_at'});
            expect(body['summary'], isNull);
            expect(body['minutes_md'], isNull);
            expect(body['summarized_at'], isNull);
            return jsonResponse([
              {
                ...sampleSession,
                'id': 'sess-1',
                'summary': null,
                'minutes_md': null,
                'summarized_at': null,
              },
            ]);
          }
          if (path == '/rest/v1/glossary_terms') {
            if (request.method == 'DELETE') {
              expect(request.url.queryParameters['id'], 'eq.501');
              return http.Response('', 204);
            }
            expect(
              request.url.queryParameters['select'],
              SupabaseGateway.glossaryColumns,
            );
            if (request.method == 'POST') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body.containsKey('owner'), isFalse);
              expect(body.containsKey('id'), isFalse);
              if (body['en'] == 'duplicate') {
                return jsonResponse({'message': 'duplicate key'}, 409);
              }
              return jsonResponse([
                {
                  'id': ++nextGlossaryId,
                  'vi': body['vi'],
                  'en': body['en'],
                  'abbr': body['abbr'],
                  'aliases_vi': body['aliases_vi'],
                  'aliases_en': body['aliases_en'],
                  'category': body['category'],
                  'note': body['note'],
                  'owner': 'user-uuid-1',
                },
              ], 201);
            }
            if (request.method == 'PATCH') {
              expect(
                request.headers['Prefer'],
                'return=representation',
              );
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body.keys.toSet(), {'vi', 'en', 'abbr', 'aliases_en'});
              if (request.url.queryParameters['id'] == 'eq.999') {
                return jsonResponse([]);
              }
              expect(request.url.queryParameters['id'], 'eq.501');
              return jsonResponse([
                {
                  'id': 501,
                  'vi': body['vi'],
                  'en': body['en'],
                  'abbr': body['abbr'],
                  'aliases_vi': const <String>[],
                  'aliases_en': body['aliases_en'],
                  'category': null,
                  'note': null,
                  'owner': 'user-uuid-1',
                },
              ]);
            }
            return jsonResponse([
              {...sampleGlossary, 'abbr': 'LPF'},
            ]);
          }
          return http.Response('Unhandled ${request.method} $path', 500);
        });

        final gateway = SupabaseGateway(
          supabaseUrl: 'https://project.supabase.co',
          publishableKey: 'sb_publishable_fixture',
          client: client,
        );
        addTearDown(gateway.dispose);
        await gateway.signIn('user@example.com', 'secret123');

        final terms = await gateway.glossary();
        expect(terms, hasLength(1));
        expect(terms.single.displayAbbreviation, 'LPF');

        final cleared = await gateway.clearSessionMinutes('sess-1');
        expect(cleared.summary, isNull);
        expect(cleared.minutesMd, isNull);
        expect(cleared.summarizedAt, isNull);

        final created = await gateway.createGlossaryTerm(
          abbreviation: 'PA',
          en: 'power amplifier',
          vi: 'bộ khuếch đại công suất',
        );
        expect(created.id, 501);
        expect(created.owner, 'user-uuid-1');
        expect(created.displayAbbreviation, 'PA');
        expect(created.en, 'power amplifier');
        expect(created.vi, 'bộ khuếch đại công suất');

        final updated = await gateway.updateGlossaryTerm(
          501,
          abbreviation: 'LNA',
          en: 'low-noise amplifier',
          vi: 'bộ khuếch đại tạp âm thấp',
        );
        expect(updated.id, 501);
        expect(updated.displayAbbreviation, 'LNA');
        expect(updated.en, 'low-noise amplifier');
        expect(updated.vi, 'bộ khuếch đại tạp âm thấp');

        await expectLater(
          () => gateway.updateGlossaryTerm(
            999,
            abbreviation: 'X',
            en: 'missing term',
            vi: 'không thấy',
          ),
          throwsA(
            isA<VtransApiException>()
                .having((e) => e.code, 'code', VtransErrorCode.notFound),
          ),
        );

        await gateway.deleteGlossaryTerm(501);

        await expectLater(
          () => gateway.createGlossaryTerm(
            abbreviation: 'DUP',
            en: 'duplicate',
            vi: 'trùng',
          ),
          throwsA(
            isA<VtransApiException>()
                .having((e) => e.code, 'code', VtransErrorCode.deviceConflict)
                .having((e) => e.statusCode, 'statusCode', 409),
          ),
        );
      },
    );

    test(
      'SupabaseGateway signUp, turn create/delete and direct LiveWorkspaceRepository work without apiUrl',
      () async {
        final turnIds = <String>[];
        final client = MockClient((request) async {
          final path = request.url.path;
          if (path == '/auth/v1/signup') {
            return jsonResponse({
              'access_token': 'new-user-jwt',
              'user': {'id': 'user-new-1'},
            });
          }
          if (path == '/rest/v1/sessions') {
            return jsonResponse([sampleSession]);
          }
          if (path == '/rest/v1/speakers') {
            return jsonResponse([sampleSpeaker]);
          }
          if (path == '/rest/v1/glossary_terms') {
            return jsonResponse([sampleGlossary]);
          }
          if (path == '/rest/v1/turns') {
            if (request.method == 'POST') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body.containsKey('id'), isFalse);
              expect(body.containsKey('created_at'), isFalse);
              final id = 'sb-turn-${turnIds.length + 1}';
              turnIds.add(id);
              return jsonResponse([
                {
                  ...sampleTurn,
                  'id': id,
                  'idx': body['idx'],
                  'device_id': body['device_id'],
                  'asr_text': body['asr_text'],
                  'translation': body['translation'],
                  'reply_to_turn_id': body['reply_to_turn_id'],
                  'status': body['status'],
                },
              ], 201);
            }
            if (request.method == 'DELETE') {
              expect(request.url.queryParameters['id'], 'eq.sb-turn-1');
              return http.Response('', 204);
            }
            return jsonResponse([sampleTurn]);
          }
          return http.Response('Unhandled ${request.method} $path', 500);
        });

        final gateway = SupabaseGateway(
          supabaseUrl: 'https://rahgtyduxampufklgbbf.supabase.co',
          publishableKey: 'sb_publishable_cs7bbYW097bhMusdEP3Kyw_3R4tY584',
          client: client,
        );
        final signedIn = await gateway.signUp('new@example.com', 'pass12345');
        expect(signedIn, isTrue);
        expect(gateway.userId, 'user-new-1');

        final liveRepo = LiveWorkspaceRepository(
          gateway: gateway,
          translator: FakeAppTranslator(
            translations: const {'Đáp ứng pha tốt.': 'The phase response is good.'},
          ),
        );
        addTearDown(liveRepo.dispose);

        final reply = await liveRepo.createReplyTurn(
          sessionId: sampleSession['id'] as String,
          text: 'Đáp ứng pha tốt.',
          replyToTurnId: sampleTurn['id'] as String,
          sourceLang: 'vi',
        );
        expect(reply.id, 'sb-turn-1');
        expect(reply.replyToTurnId, sampleTurn['id']);
        expect(reply.translation, 'The phase response is good.');

        await liveRepo.deleteTurn(reply.id);
        await gateway.dispose();
      },
    );
    test(
      'connectRealtimeSocket exchanges Phoenix frames and heartbeat payload',
      () async {
        final hb = jsonDecode(
          SupabaseGateway.buildRealtimeHeartbeatPayload(ref: 'hb-1'),
        ) as Map<String, dynamic>;
        expect(hb['topic'], 'phoenix');
        expect(hb['event'], 'heartbeat');
        expect(hb['ref'], 'hb-1');

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(server.close);
        final received = <String>[];
        final serverDone = Completer<void>();
        server.listen((req) async {
          final ws = await WebSocketTransformer.upgrade(req);
          ws.listen((data) {
            if (data is String) {
              received.add(data);
              if (!serverDone.isCompleted) serverDone.complete();
              ws.add('{"event":"phx_reply","status":"ok"}');
            }
          });
        });

        final socket = await connectRealtimeSocket(
          Uri.parse('ws://127.0.0.1:${server.port}/realtime/v1/websocket'),
        );
        final replyCompleter = Completer<String>();
        final sub = socket.messages.listen((msg) {
          if (!replyCompleter.isCompleted) replyCompleter.complete(msg);
        });
        socket.send('{"topic":"phoenix","event":"heartbeat"}');
        await serverDone.future.timeout(const Duration(seconds: 5));
        final reply = await replyCompleter.future.timeout(
          const Duration(seconds: 5),
        );
        expect(received.single, contains('heartbeat'));
        expect(reply, contains('phx_reply'));

        await sub.cancel();
        await socket.close();
      },
    );
    test(
      'OAuthCallbackPayload parses tokens and errors and ignores normal routes',
      () {
        final ok = OAuthCallbackPayload.tryParse(
          '#access_token=abc123&refresh_token=ref456&token_type=bearer',
        );
        expect(ok, isNotNull);
        expect(ok!.hasSession, isTrue);
        expect(ok.hasError, isFalse);
        expect(ok.accessToken, 'abc123');
        expect(ok.refreshToken, 'ref456');

        final err = OAuthCallbackPayload.tryParse(
          '?error=access_denied&error_description=User+canceled',
        );
        expect(err, isNotNull);
        expect(err!.hasError, isTrue);
        expect(err.error, 'access_denied');
        expect(err.errorDescription, 'User canceled');

        expect(OAuthCallbackPayload.tryParse('#/live'), isNull);
        expect(OAuthCallbackPayload.tryParse('#/signin'), isNull);
        expect(OAuthCallbackPayload.tryParse(''), isNull);
      },
    );
    test(
      'SupabaseGateway builds OAuth URLs, checks provider status, and completes session',
      () async {
        final client = MockClient((request) async {
          if (request.url.path == '/auth/v1/settings') {
            return jsonResponse({
              'external': {'google': false, 'github': true},
            });
          }
          if (request.url.path == '/auth/v1/user') {
            expect(request.headers['Authorization'], 'Bearer oauth-access-jwt');
            return jsonResponse({
              'id': 'oauth-user-1',
              'email': 'oauth@example.com',
            });
          }
          return jsonResponse(const []);
        });
        final gateway = SupabaseGateway(
          supabaseUrl: 'https://rahgtyduxampufklgbbf.supabase.co',
          publishableKey: 'sb_publishable_cs7bbYW097bhMusdEP3Kyw_3R4tY584',
          client: client,
        );
        addTearDown(gateway.dispose);

        final googleUri = gateway.buildOAuthAuthorizeUri(
          OAuthProvider.google,
          redirectTo: Uri.parse('https://vetrans.vercel.app/'),
        );
        expect(googleUri.path, '/auth/v1/authorize');
        expect(googleUri.queryParameters['provider'], 'google');
        expect(
          googleUri.queryParameters['redirect_to'],
          'https://vetrans.vercel.app/',
        );

        final githubUri = gateway.buildOAuthAuthorizeUri(
          OAuthProvider.github,
          redirectTo: Uri.parse('http://127.0.0.1:4321/callback'),
        );
        expect(githubUri.queryParameters['provider'], 'github');

        expect(
          await gateway.isOAuthProviderEnabled(OAuthProvider.google),
          isFalse,
        );
        expect(
          await gateway.isOAuthProviderEnabled(OAuthProvider.github),
          isTrue,
        );

        final ok = await gateway.completeOAuthSession(
          accessToken: 'oauth-access-jwt',
          refreshToken: 'oauth-refresh-tok',
        );
        expect(ok, isTrue);
        expect(gateway.userId, 'oauth-user-1');
        expect(gateway.accessToken, 'oauth-access-jwt');
        expect(gateway.refreshToken, 'oauth-refresh-tok');
      },
    );
    test(
      'AppSessionCoordinator blocks disabled OAuth provider and activates enabled provider',
      () async {
        final client = MockClient((request) async {
          if (request.url.path == '/auth/v1/settings') {
            return jsonResponse({
              'external': {'google': false, 'github': true},
            });
          }
          if (request.url.path == '/auth/v1/user') {
            return jsonResponse({'id': 'gh-user-1'});
          }
          return jsonResponse(const []);
        });
        final settings = SettingsViewModel(
          MemoryConfigStore()..value = AppConfig.environment(),
        );
        await settings.load();
        final demo = demoRepository();
        final workspace = WorkspaceViewModel(demo);
        final authStore = _MemoryAuthSessionStore();
        var launcherCalled = false;
        final coordinator = AppSessionCoordinator(
          settings: settings,
          workspace: workspace,
          demoRepository: demo,
          authStore: authStore,
          httpClient: client,
          oauthLauncher: (buildUri) async {
            launcherCalled = true;
            final uri = buildUri(Uri.parse('https://vetrans.vercel.app/'));
            expect(uri.queryParameters['provider'], 'github');
            return const OAuthCallbackPayload(
              accessToken: 'gh-access',
              refreshToken: 'gh-refresh',
            );
          },
        );
        addTearDown(() async {
          await coordinator.dispose();
          workspace.dispose();
          settings.dispose();
          await demo.dispose();
        });

        await expectLater(
          coordinator.signInWithOAuth(OAuthProvider.google),
          throwsA(
            isA<VtransApiException>().having(
              (e) => e.detail,
              'detail',
              'provider_disabled',
            ),
          ),
        );
        expect(launcherCalled, isFalse);

        await coordinator.signInWithOAuth(OAuthProvider.github);
        expect(launcherCalled, isTrue);
        expect(coordinator.userId, 'gh-user-1');
        expect(await authStore.loadRefreshToken(), 'gh-refresh');
        expect(settings.config.demo, isFalse);
        expect(workspace.repository.isDemo, isFalse);
      },
    );
  });
}

final class _MemoryAuthSessionStore implements AuthSessionStore {
  String? _token;

  @override
  Future<void> clear() async {
    _token = null;
  }

  @override
  Future<String?> loadRefreshToken() async => _token;

  @override
  Future<void> saveRefreshToken(String token) async {
    _token = token;
  }
}
