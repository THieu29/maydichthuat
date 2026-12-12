import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtrans_app/bootstrap.dart';
import 'package:vtrans_app/data/repositories/demo_repository.dart';
import 'package:vtrans_app/domain/meeting_minutes.dart';
import 'package:vtrans_app/domain/models/app_config.dart';
import 'package:vtrans_app/ui/features/live_session/workspace_view_model.dart';
import 'package:vtrans_app/ui/features/settings/settings_view_model.dart';

import '../support.dart';

final class _MemoryDemoStateStore implements DemoStateStore {
  String? raw;
  int clearCalls = 0;

  @override
  Future<String?> read() async => raw;

  @override
  Future<void> write(String payload) async {
    raw = payload;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    raw = null;
  }
}

final class _MemoryAuthSessionStore implements AuthSessionStore {
  String? token;
  int clearCalls = 0;

  @override
  Future<String?> loadRefreshToken() async => token;

  @override
  Future<void> saveRefreshToken(String value) async {
    token = value;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    token = null;
  }
}

http.Response _jsonResponse(Object? body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DemoRepository persistence across reload', () {
    test(
      'persists sessions, turns, speakers, devices, minutes, and glossary',
      () async {
        final store = _MemoryDemoStateStore();
        final repo1 = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );

        final initialSessions = await repo1.sessions();
        final firstSessionId = initialSessions.first.id;
        final initialTurns = await repo1.turns(firstSessionId);
        final firstTurnId = initialTurns.first.id;

        final createdSession = await repo1.saveSession(
          title: 'Phiên bảo vệ khóa luận',
          mode: 'glossary_history',
          historyTurns: 6,
          langLock: 'vi',
        );
        await repo1.saveSessionMinutes(
          sessionId: createdSession.id,
          summary: 'Tóm tắt kiểm thử',
          minutesMd: '# Biên bản\n\nNội dung kiểm thử.',
          summarizedAt: DateTime.utc(2026, 12, 5, 10),
        );

        final speaker = await repo1.createSpeaker(
          name: 'TS. Lan',
          role: 'Giảng viên',
          lang: 'vi',
        );
        await repo1.attachSpeaker(createdSession.id, speaker.id);
        final enrollWav = <int>[
          ...ascii.encode('RIFF'),
          36, 0, 0, 0,
          ...ascii.encode('WAVE'),
          ...ascii.encode('fmt '),
          16, 0, 0, 0, 1, 0, 1, 0, 128, 62, 0, 0, 0, 125, 0, 0, 2, 0, 16, 0,
          ...ascii.encode('data'),
          0, 0, 0, 0,
          ...List<int>.filled(64, 0),
        ];
        await repo1.enrollSpeakerAudio(speaker.id, enrollWav);

        final devices = await repo1.devices();
        await repo1.bindDevice(devices.first.id, createdSession.id);
        await repo1.armDeviceEnrollment(devices.first.id, speaker.id);

        final reply = await repo1.createReplyTurn(
          sessionId: firstSessionId,
          text: 'Em đã kiểm tra hệ số nhiễu.',
          replyToTurnId: firstTurnId,
          sourceLang: 'vi',
        );
        await repo1.deleteTurn(initialTurns.last.id);

        final createdTerm = await repo1.createGlossaryTerm(
          abbreviation: 'QPSK-T',
          en: 'Quadrature test phase',
          vi: 'Điều chế cầu phương thử nghiệm',
        );
        await repo1.updateGlossaryTerm(
          createdTerm.id,
          abbreviation: 'QPSK-U',
          en: 'Quadrature test updated',
          vi: 'Điều chế cầu phương đã cập nhật',
        );
        await repo1.dispose();

        expect(store.raw, isNotNull);

        // Simulate full page reload by loading a brand new repository from store.
        final repo2 = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        final reloadedSessions = await repo2.sessions();
        final reloadedSession = reloadedSessions.firstWhere(
          (s) => s.id == createdSession.id,
        );
        expect(reloadedSession.title, 'Phiên bảo vệ khóa luận');
        expect(reloadedSession.summary, 'Tóm tắt kiểm thử');
        expect(reloadedSession.minutesMd, '# Biên bản\n\nNội dung kiểm thử.');

        final reloadedAttached = await repo2.sessionSpeakerIds(createdSession.id);
        expect(reloadedAttached, contains(speaker.id));

        final reloadedSpeakers = await repo2.speakers();
        final reloadedSpeaker = reloadedSpeakers.firstWhere(
          (s) => s.id == speaker.id,
        );
        expect(reloadedSpeaker.enrollSeconds, greaterThan(0));

        final reloadedDevices = await repo2.devices();
        expect(reloadedDevices.first.activeSessionId, createdSession.id);
        expect(reloadedDevices.first.enrollSpeakerId, speaker.id);

        final reloadedTurns = await repo2.turns(firstSessionId);
        expect(reloadedTurns.any((t) => t.id == reply.id), isTrue);
        expect(reloadedTurns.any((t) => t.id == initialTurns.last.id), isFalse);

        final reloadedGlossary = await repo2.glossary();
        final updatedTerm = reloadedGlossary.firstWhere(
          (t) => t.id == createdTerm.id,
        );
        expect(updatedTerm.en, 'Quadrature test updated');
        expect(updatedTerm.vi, 'Điều chế cầu phương đã cập nhật');

        // Delete a term and clear minutes; verify those persist too.
        await repo2.deleteGlossaryTerm(createdTerm.id);
        await repo2.clearSessionMinutes(createdSession.id);
        await repo2.deleteSpeaker(speaker.id);
        await repo2.dispose();

        final repo3 = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        expect(
          (await repo3.glossary()).any((t) => t.id == createdTerm.id),
          isFalse,
        );
        expect(
          (await repo3.speakers()).any((s) => s.id == speaker.id),
          isFalse,
        );
        final clearedSession = (await repo3.sessions()).firstWhere(
          (s) => s.id == createdSession.id,
        );
        expect(clearedSession.summary, isNull);
        expect(clearedSession.minutesMd, isNull);
        await repo3.dispose();
      },
    );

    test(
      'deleting all sessions and turns reloads cleanly with empty state and still supports creating new items',
      () async {
        final store = _MemoryDemoStateStore();
        final repo1 = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        final allSessionIds = (await repo1.sessions()).map((s) => s.id).toList();
        await repo1.deleteSessions(allSessionIds);
        await repo1.dispose();

        final repo2 = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        expect(await repo2.sessions(), isEmpty);
        final created = await repo2.saveSession(
          title: 'Phiên mới sau khi xóa hết',
          mode: 'glossary',
          historyTurns: 4,
        );
        repo2.addSampleTurn(created.id);
        await Future<void>.delayed(const Duration(milliseconds: 700));
        final turns = await repo2.turns(created.id);
        expect(turns, hasLength(1));
        expect(turns.first.status, 'ok');
        await repo2.dispose();
      },
    );

    test(
      'corrupted stored state is cleared and falls back cleanly to demo.json seed',
      () async {
        final store = _MemoryDemoStateStore()..raw = '{invalid-json';
        final repo = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        expect(store.clearCalls, 1);
        expect(await repo.sessions(), isNotEmpty);
        expect(await repo.glossary(), isNotEmpty);
        await repo.dispose();
      },
    );

    test(
      'deleting all speakers preserves historical turn attribution across reload and subsequent self turns stay student/me',
      () async {
        final store = _MemoryDemoStateStore();
        final repo1 = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        final session = (await repo1.sessions()).first;
        final initialSpeakers = await repo1.speakers();
        for (final sp in initialSpeakers) {
          await repo1.deleteSpeaker(sp.id);
        }
        expect(await repo1.speakers(), isEmpty);

        // Historical turns keep snapshotted speakerName and speakerRole immediately.
        final afterDeleteTurns = await repo1.turns(session.id);
        expect(afterDeleteTurns[0].speakerId, isNull);
        expect(afterDeleteTurns[0].speakerName, 'Prof. Smith');
        expect(afterDeleteTurns[0].speakerRole, 'teacher');
        expect(afterDeleteTurns[1].speakerId, isNull);
        expect(afterDeleteTurns[1].speakerName, 'Minh');
        expect(afterDeleteTurns[1].speakerRole, 'student');

        // Creating a reply after all speakers were deleted keeps self role ('student'), never Prof. Smith.
        final reply = await repo1.createReplyTurn(
          sessionId: session.id,
          text: 'Em xác nhận đã sửa mạch.',
          replyToTurnId: afterDeleteTurns[0].id,
          sourceLang: 'vi',
        );
        expect(reply.speakerId, isNull);
        expect(reply.speakerRole, 'student');
        await repo1.dispose();

        // Reload from store: speakers remain deleted and attribution + minutes survive.
        final repo2 = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        expect(await repo2.speakers(), isEmpty);
        final reloadedTurns = await repo2.turns(session.id);
        expect(reloadedTurns[0].speakerName, 'Prof. Smith');
        expect(reloadedTurns[0].speakerRole, 'teacher');
        expect(reloadedTurns[1].speakerName, 'Minh');
        expect(reloadedTurns[1].speakerRole, 'student');
        expect(reloadedTurns.last.speakerRole, 'student');

        final minutes = MeetingMinutesGenerator.generate(
          session: session,
          turns: reloadedTurns,
          speakers: await repo2.speakers(),
          locale: 'vi',
        );
        expect(minutes.summary, contains('Prof. Smith (Giảng viên)'));
        expect(minutes.summary, contains('Minh (Sinh viên)'));
        expect(minutes.summary, contains('Tôi'));
        await repo2.dispose();
      },
    );

    test(
      'auto-heals legacy persisted Demo state whose demo turns had speaker_id nulled on delete',
      () async {
        final store = _MemoryDemoStateStore();
        final seedRepo = demoRepository();
        final session = (await seedRepo.sessions()).first;
        final seedTurns = await seedRepo.turns(session.id);
        final snapshot = seedRepo.toSnapshotJson();
        await seedRepo.dispose();

        // Simulate legacy state saved before speaker preservation existed:
        // speakers deleted + turns with speaker_id: null and no speaker_name/role.
        snapshot['speakers'] = const <Object?>[];
        snapshot['turns'] = [
          for (final t in seedTurns)
            {...t.toJson(), 'speaker_id': null},
        ];
        store.raw = jsonEncode(snapshot);

        final healedRepo = await DemoRepository.load(
          translator: FakeAppTranslator(),
          store: store,
        );
        expect(await healedRepo.speakers(), isEmpty);
        final healedTurns = await healedRepo.turns(session.id);
        expect(healedTurns[0].speakerName, 'Prof. Smith');
        expect(healedTurns[0].speakerRole, 'teacher');
        expect(healedTurns[1].speakerName, 'Minh');
        expect(healedTurns[1].speakerRole, 'student');
        await healedRepo.dispose();

        // Verify healed snapshot was written back to store.
        final decoded = jsonDecode(store.raw!) as Map<String, dynamic>;
        final persistedTurns = decoded['turns'] as List<dynamic>;
        expect(persistedTurns[0]['speaker_name'], 'Prof. Smith');
        expect(persistedTurns[1]['speaker_role'], 'student');
      },
    );
  });

  group('AppSessionCoordinator auth persistence across reload', () {
    test('persists refresh token on signIn, restores live session on reload, and clears on signOut', () async {
      final configStore = MemoryConfigStore()
        ..value = const AppConfig(
          supabaseUrl: 'https://demo.supabase.co',
          publishableKey: 'sb_publishable_test_key',
          demo: true,
        );
      final authStore = _MemoryAuthSessionStore();

      final mockClient = MockClient((request) async {
        final uri = request.url;
        if (uri.path == '/auth/v1/token' &&
            uri.queryParameters['grant_type'] == 'password') {
          return _jsonResponse({
            'access_token': 'access-1',
            'refresh_token': 'refresh-1',
            'user': {'id': 'user-123'},
          });
        }
        if (uri.path == '/auth/v1/token' &&
            uri.queryParameters['grant_type'] == 'refresh_token') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['refresh_token'], 'refresh-1');
          return _jsonResponse({
            'access_token': 'access-2',
            'refresh_token': 'refresh-2',
            'user': {'id': 'user-123'},
          });
        }
        if (uri.path == '/auth/v1/logout') {
          return _jsonResponse({});
        }
        if (uri.path == '/rest/v1/sessions') return _jsonResponse([]);
        if (uri.path == '/rest/v1/devices') return _jsonResponse([]);
        if (uri.path == '/rest/v1/speakers') return _jsonResponse([]);
        if (uri.path == '/rest/v1/glossary_terms') return _jsonResponse([]);
        return _jsonResponse({}, 404);
      });

      final settings1 = SettingsViewModel(configStore);
      await settings1.load();
      final demo1 = demoRepository();
      final workspace1 = WorkspaceViewModel(demo1);
      final coordinator1 = AppSessionCoordinator(
        settings: settings1,
        workspace: workspace1,
        demoRepository: demo1,
        authStore: authStore,
        httpClient: mockClient,
      );

      await coordinator1.signIn('user@example.com', 'secret123');
      expect(coordinator1.userId, 'user-123');
      expect(settings1.config.demo, isFalse);
      expect(authStore.token, 'refresh-1');
      expect(workspace1.repository.isDemo, isFalse);

      await coordinator1.dispose();
      workspace1.dispose();
      await demo1.dispose();

      // Simulate web page reload with fresh SettingsViewModel & AppSessionCoordinator.
      final settings2 = SettingsViewModel(configStore);
      await settings2.load();
      expect(settings2.config.demo, isFalse);

      final demo2 = demoRepository();
      final workspace2 = WorkspaceViewModel(demo2);
      final coordinator2 = AppSessionCoordinator(
        settings: settings2,
        workspace: workspace2,
        demoRepository: demo2,
        authStore: authStore,
        httpClient: mockClient,
      );

      final restored = await coordinator2.restoreSessionIfAvailable();
      expect(restored, isTrue);
      expect(coordinator2.userId, 'user-123');
      expect(workspace2.repository.isDemo, isFalse);
      expect(authStore.token, 'refresh-2');

      await coordinator2.signOut();
      expect(coordinator2.userId, isNull);
      expect(authStore.token, isNull);
      expect(workspace2.repository.isDemo, isTrue);

      await coordinator2.dispose();
      workspace2.dispose();
      await demo2.dispose();
    });
  });
}
