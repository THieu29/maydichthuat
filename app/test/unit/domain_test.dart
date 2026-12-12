import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtrans_app/domain/models/app_config.dart';
import 'package:vtrans_app/domain/models/models.dart';
import 'package:vtrans_app/domain/search_text.dart';
import 'package:vtrans_app/domain/turn_feed_merger.dart';

void main() {
  final seed = jsonDecode(
    File('assets/demo.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  Map<String, dynamic> row(String key) =>
      Map<String, dynamic>.from((seed[key] as List<dynamic>).first as Map);
  group('strict backend JSON contracts', () {
    test('all 12 turns and 200 glossary rows parse and round trip', () {
      for (final raw in seed['turns'] as List<dynamic>) {
        final turn = Turn.fromJson(raw as Map<String, dynamic>);
        expect(Turn.fromJson(turn.toJson()).toJson(), turn.toJson());
        expect(turn.toJson().containsKey('speaker_name'), isFalse);
        expect(turn.toJson().containsKey('speaker_role'), isFalse);
      }
      final snapTurn = Turn.fromJson({
        ...row('turns'),
        'speaker_name': 'Prof. Smith',
        'speaker_role': 'teacher',
      });
      expect(snapTurn.speakerName, 'Prof. Smith');
      expect(snapTurn.speakerRole, 'teacher');
      expect(Turn.fromJson(snapTurn.toJson()).toJson(), snapTurn.toJson());
      expect(seed['turns'], hasLength(12));
      expect(seed['glossary'], hasLength(200));
      for (final raw in seed['glossary'] as List<dynamic>) {
        final term = GlossaryTerm.fromJson(raw as Map<String, dynamic>);
        expect(GlossaryTerm.fromJson(term.toJson()).toJson(), term.toJson());
      }
    });
    test(
      'sessions, speakers, devices round trip without privileged columns',
      () {
        final session = Session.fromJson(row('sessions'));
        expect(Session.fromJson(session.toJson()).toJson(), session.toJson());
        final speaker = Speaker.fromJson({
          ...row('speakers'),
          'emb_current': [1, 2],
        });
        expect(speaker.toJson(), isNot(contains('emb_current')));
        expect(Speaker.fromJson(speaker.toJson()).toJson(), speaker.toJson());
        final device = Device.fromJson({
          ...row('devices'),
          'token_hash': 'server-only-fixture',
        });
        expect(device.toJson(), isNot(contains('token_hash')));
        expect(Device.fromJson(device.toJson()).toJson(), device.toJson());
      },
    );
    test(
      'rejects malformed required fields, status, numbers, lists and dates',
      () {
        for (final patch in <Map<String, dynamic>>[
          {'id': null},
          {'idx': '1'},
          {'idx': 1.2},
          {'status': 'unknown'},
          {'src_lang': 'fr'},
          {'created_at': 'yesterday'},
          {
            'glossary_hits': [
              [1, 2],
            ],
          },
          {
            'glossary_hits': [
              ['a'],
            ],
          },
          {'spk_score': double.nan},
        ]) {
          expect(
            () => Turn.fromJson({...row('turns'), ...patch}),
            throwsFormatException,
          );
        }
        final largeHistory = Session.fromJson({
          ...row('sessions'),
          'history_turns': 120,
        });
        expect(largeHistory.historyTurns, 120);
        expect(
          () => Session.fromJson({...row('sessions'), 'history_turns': -1}),
          throwsFormatException,
        );
        final customRoleSpeaker = Speaker.fromJson({
          ...row('speakers'),
          'role': '  Phản biện  ',
        });
        expect(customRoleSpeaker.role, 'Phản biện');
        expect(Speaker.isSelfRole('Sinh viên'), isTrue);
        expect(Speaker.isSelfRole('Tôi'), isTrue);
        expect(Speaker.isTeacherRole('Giảng viên'), isTrue);
        expect(Speaker.isSelfRole('Phản biện'), isFalse);
        expect(Speaker.isTeacherRole('Phản biện'), isFalse);
        expect(
          () => Speaker.fromJson({...row('speakers'), 'role': '   '}),
          throwsFormatException,
        );
        expect(
          () => Speaker.fromJson({...row('speakers'), 'role': 'r' * 61}),
          throwsFormatException,
        );
        expect(
          () =>
              GlossaryTerm.fromJson({...row('glossary'), 'aliases_vi': 'bad'}),
          throwsFormatException,
        );
      },
    );
    test('nested collections are immutable', () {
      final t = Turn.fromJson(row('turns'));
      expect(() => t.glossaryHits.first.add('x'), throwsUnsupportedError);
      expect(() => t.glossaryHits.clear(), throwsUnsupportedError);
    });
  });
  test(
    'merge catch-up, duplicates, out-of-order events and processing to ok',
    () {
      final first = Turn.fromJson(row('turns'));
      final later = Turn.fromJson({
        ...first.toJson(),
        'id': 'second',
        'idx': 2,
        'status': 'processing',
        'translation': null,
      });
      final completed = Turn.fromJson({
        ...later.toJson(),
        'status': 'ok',
        'translation': 'Finished',
      });
      final base = [later];
      final merged = TurnFeedMerger.merge(base, [first, completed, first]);
      expect(merged.map((t) => t.id), [first.id, 'second']);
      expect(merged.last.status, 'ok');
      expect(merged.last.translation, 'Finished');
      expect(base.single.status, 'processing');
      expect(TurnFeedMerger.upsert(merged, completed), hasLength(2));
    },
  );
  group('safe configuration', () {
    for (final url in [
      'https://project.supabase.co',
      'https://api.example.com/v1',
      'http://localhost:8000',
      'http://127.0.0.1:8000',
    ]) {
      test(
        'accepts $url',
        () => expect(AppConfig.validateEndpointUrl(url), isNull),
      );
    }
    for (final url in [
      '',
      'javascript:alert(1)',
      'ftp://host',
      'http://example.com',
      'http://localhost.evil',
      'https://user:pass@host',
      'https://host/?key=secret',
      'https://host/#fragment',
      'https://host bad',
    ]) {
      test(
        'rejects unsafe URL $url',
        () => expect(AppConfig.validateEndpointUrl(url), isNotNull),
      );
    }
    test('allows public keys only', () {
      String jwt(String role) =>
          'header.${base64Url.encode(utf8.encode(jsonEncode({'role': role})))}.signature';
      expect(AppConfig.isPublicKey('sb_publishable_fixture'), isTrue);
      expect(AppConfig.isPublicKey(jwt('anon')), isTrue);
      expect(AppConfig.isPublicKey(jwt('service_role')), isFalse);
      expect(AppConfig.isPublicKey('sb_secret_fixture'), isFalse);
      expect(AppConfig.isPublicKey('invalid'), isFalse);
    });
    test('invalid persisted config is rejected', () {
      expect(
        () => AppConfig.fromJson({
          ...const AppConfig().toJson(),
          'apiUrl': 'http://evil',
        }),
        throwsFormatException,
      );
    });
  });
  test('accent insensitive Vietnamese and combining mark search', () {
    expect(
      searchText('ĐỒ ÁN – phối hợp trở kháng'),
      'do an – phoi hop tro khang',
    );
    expect(searchText('a\u0301'), 'a');
  });
}
