import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vtrans_app/data/repositories/live_workspace_repository.dart';
import 'package:vtrans_app/data/services/speaker_preferences.dart';
import 'package:vtrans_app/data/services/supabase_gateway.dart';

class _DeviceStorage extends Fake implements SharedPreferencesAsync {
  final values = <String, String>{};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}

void main() {
  final requests = <String>[];
  const project = 'https://example.supabase.co';

  Future<LiveWorkspaceRepository> login(
    String account,
    _DeviceStorage storage, {
    String url = project,
    bool oauth = false,
    bool deleted = false,
  }) async {
    final user = {
      'id': account,
      'user_metadata': {'vtrans_speaker_id': 'old-cloud-value'},
    };
    final gateway = SupabaseGateway(
      supabaseUrl: url,
      publishableKey: 'sb_publishable_fixture',
      client: MockClient((request) async {
        final route = '${request.method} ${request.url.path}';
        requests.add(route);
        final Object response = switch (route) {
          'POST /auth/v1/token' => {'user': user, 'access_token': 'test'},
          'GET /auth/v1/user' => user,
          'POST /auth/v1/logout' => <String, dynamic>{},
          'GET /rest/v1/speakers' => [
            if (!deleted)
              {
                'id': 'speaker-$account',
                'owner': account,
                'name': 'Speaker',
                'lang': 'vi',
                'role': 'teacher',
                'created_at': '2026-12-01T00:00:00Z',
              },
          ],
          _ => throw StateError('Unexpected request: $route'),
        };
        return http.Response(jsonEncode(response), 200);
      }),
    );
    addTearDown(gateway.dispose);
    if (oauth) {
      expect(await gateway.completeOAuthSession(accessToken: 'test'), isTrue);
    } else {
      await gateway.signIn('$account@example.com', 'test');
    }
    final repo = LiveWorkspaceRepository(
      gateway: gateway,
      speakerPreferences: SpeakerPreferences(storage),
    );
    addTearDown(repo.dispose);
    await repo.speakers();
    return repo;
  }

  test('two signed-in users on the same device have independent choices without profile writes', () async {
    final device = _DeviceStorage();
    final a = await login('a', device);
    expect(a.identity.speakerId, isNull);
    final before = requests.length;
    await a.setMySpeaker('speaker-a');
    expect(requests, hasLength(before));
    expect(a.identity.speakerId, 'speaker-a');
    await a.gateway.signOut();
    expect(a.identity.speakerId, isNull);

    final b = await login('b', device, oauth: true);
    expect(b.identity.speakerId, isNull);
    await b.setMySpeaker('speaker-b');
    final again = await login('a', device);
    expect(again.identity.speakerId, 'speaker-a');
    await again.setMySpeaker(null);
    expect((await login('a', device)).identity.speakerId, isNull);
    expect(
      (await login('b', device, oauth: true)).identity.speakerId,
      'speaker-b',
    );
    expect(requests, isNot(contains('PUT /auth/v1/user')));
  });

  test(
    'choice stays on this device and project and ignores removed profiles',
    () async {
      final device = _DeviceStorage();
      final repo = await login('a', device);
      await repo.setMySpeaker('speaker-a');
      expect((await login('a', _DeviceStorage())).identity.speakerId, isNull);
      expect(
        (await login(
          'a',
          device,
          url: 'https://second.supabase.co',
        )).identity.speakerId,
        isNull,
      );
      expect(
        (await login('a', device, deleted: true)).identity.speakerId,
        isNull,
      );
    },
  );
}
