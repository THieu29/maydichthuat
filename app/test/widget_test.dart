import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtrans_app/app.dart';
import 'package:vtrans_app/bootstrap.dart';
import 'package:vtrans_app/data/repositories/auth_repository.dart';
import 'package:vtrans_app/data/repositories/demo_repository.dart';
import 'package:vtrans_app/data/repositories/live_workspace_repository.dart';
import 'package:vtrans_app/data/services/app_audio_player.dart';
import 'package:vtrans_app/data/services/app_audio_recorder.dart';
import 'package:vtrans_app/data/services/app_translator.dart';
import 'package:vtrans_app/data/services/supabase_gateway.dart';
import 'package:vtrans_app/data/services/vtrans_api_client.dart';
import 'package:vtrans_app/domain/formal_translation_formatter.dart';
import 'package:vtrans_app/domain/models/app_config.dart';
import 'package:vtrans_app/domain/models/models.dart';
import 'package:vtrans_app/domain/wav_codec.dart';
import 'package:vtrans_app/l10n/app_localizations.dart';
import 'package:vtrans_app/ui/core/theme/app_theme.dart';
import 'package:vtrans_app/ui/core/widgets/morph_icon.dart';
import 'package:vtrans_app/ui/core/widgets/turn_row.dart';
import 'package:vtrans_app/ui/features/auth/sign_in_screen.dart';
import 'package:vtrans_app/ui/features/live_session/workspace_view_model.dart';
import 'package:vtrans_app/ui/features/settings/settings_screen.dart';
import 'package:vtrans_app/ui/features/settings/settings_view_model.dart';

import 'support.dart';
import 'unit/live_services_test.dart' show jsonResponse, validWavBytes;

Future<(WorkspaceViewModel, SettingsViewModel)> mount(
  WidgetTester tester, {
  Size size = const Size(1280, 800),
  double scale = 1,
  String theme = 'light',
  String locale = 'vi',
  AppAudioRecorder? recorder,
  AppAudioPlayer? audioPlayer,
  AppTranslator? translator,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final repository = demoRepository(translator: translator);
  final settings = SettingsViewModel(
    MemoryConfigStore()..value = AppConfig(theme: theme, locale: locale),
  );
  await settings.load();
  final workspace = WorkspaceViewModel(repository);
  await workspace.refresh();
  await tester.pumpWidget(
    VtransApp(
      settings: settings,
      workspace: workspace,
      recorder: recorder,
      audioPlayer: audioPlayer,
    ),
  );
  await settle(tester);
  addTearDown(() async {
    workspace.dispose();
    settings.dispose();
    await repository.dispose();
  });
  return (workspace, settings);
}

Future<void> settle(WidgetTester tester) async {
  // Drain real stream-cancellation futures as well as Flutter frame work.
  await tester.runAsync(() async {
    await Future<void>.delayed(Duration.zero);
  });
  await tester.pumpAndSettle();
}

void main() {
  for (final size in [
    const Size(390, 844),
    const Size(800, 900),
    const Size(1280, 800),
  ]) {
    for (final theme in ['light', 'dark']) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('all branches fit ${size.width} / $theme / text $scale', (
          tester,
        ) async {
          await mount(tester, size: size, theme: theme, scale: scale);
          expect(find.text('Vi - En Translate'), findsOneWidget);
          expect(find.text('Demo'), findsNothing);
          expect(
            find.textContaining('Dữ liệu mẫu ngoại tuyến'),
            findsNothing,
          );
          expect(find.byKey(const Key('account')), findsNothing);
          expect(
            find.byKey(
              Key(size.width < 600 ? 'navigation-bar' : 'navigation-rail'),
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('turn-inspector')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
          for (var i = 1; i <= 4; i++) {
            await tester.tap(find.byKey(Key('nav-$i')));
            await settle(tester);
            expect(tester.takeException(), isNull, reason: 'branch $i');
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
  testWidgets('audio file tab sits between Home and Devices without gate box', (
    tester,
  ) async {
    await mount(tester, size: const Size(1280, 800));
    final homeY = tester.getCenter(find.byKey(const Key('nav-0'))).dy;
    final audioY = tester.getCenter(find.byKey(const Key('nav-1'))).dy;
    final devicesY = tester.getCenter(find.byKey(const Key('nav-2'))).dy;
    final searchY = tester.getCenter(find.byKey(const Key('nav-3'))).dy;
    final settingsY = tester.getCenter(find.byKey(const Key('nav-4'))).dy;
    expect(homeY, lessThan(audioY));
    expect(audioY, lessThan(devicesY));
    expect(devicesY, lessThan(searchY));
    expect(searchY, lessThan(settingsY));
    await tester.tap(find.byKey(const Key('nav-1')));
    await settle(tester);
    expect(find.text('Dịch tệp âm thanh'), findsOneWidget);
    expect(find.textContaining('Tối đa'), findsNothing);
    expect(find.textContaining('Đăng nhập và kết nối FastAPI'), findsNothing);
  });
  testWidgets('localization and theme can switch and persist', (tester) async {
    final (_, settings) = await mount(tester);
    await tester.tap(find.byKey(const Key('nav-4')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('locale-vi')));
    await settle(tester);
    await tester.tap(find.text('English').last);
    await settle(tester);
    expect(settings.config.locale, 'en');
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Connection'), findsOneWidget);
    expect(find.byKey(const Key('api-url')), findsOneWidget);
    expect(find.byKey(const Key('supabase-url')), findsOneWidget);
    expect(find.byKey(const Key('save-config')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('theme-light')));
    await settle(tester);
    await tester.tap(find.text('Dark').last);
    await settle(tester);
    expect(settings.config.theme, 'dark');
    expect(
      Theme.of(tester.element(find.text('Language'))).brightness,
      Brightness.dark,
    );
  });
  testWidgets('demo creates an empty session, binds device, searches accents', (
    tester,
  ) async {
    final (vm, _) = await mount(tester);
    await tester.tap(find.byKey(const Key('create-session')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('save-session')));
    await settle(tester);
    expect(find.text('Nhập tên từ 1 đến 200 ký tự.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('session-title')),
      'Phiên kiểm thử',
    );
    await tester.tap(find.byKey(const Key('save-session')));
    await settle(tester);
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await settle(tester);
    expect(vm.session?.title, 'Phiên kiểm thử');
    expect(find.text('Hội thoại chưa có lượt nói'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav-2')));
    await settle(tester);
    await tester.ensureVisible(
      find.text('Gắn vào hội thoại đang chọn', skipOffstage: false),
    );
    await settle(tester);
    await tester.tap(find.text('Gắn vào hội thoại đang chọn'));
    await settle(tester);
    expect(vm.devices.first.activeSessionId, vm.sessionId);
    await tester.tap(find.byKey(const Key('nav-3')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('search-input')),
      'phoi hop tro khang',
    );
    await settle(tester);
    expect(find.byType(TurnRow), findsWidgets);
    expect(find.text('Không có kết quả phù hợp'), findsNothing);
  });
  testWidgets(
    'new sample does not hijack scroll; update replaces processing row',
    (tester) async {
      final (vm, _) = await mount(tester);
      final scrollable = find.descendant(
        of: find.byKey(const Key('turn-feed')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      final initialOffset = position.pixels;
      (vm.repository as DemoRepository).addSampleTurn(vm.sessionId!);
      await tester.pump();
      await tester.pump();
      expect(vm.turns, hasLength(13));
      expect(vm.turns.last.status, 'processing');
      expect(position.pixels, initialOffset);
      expect(find.byKey(const Key('new-turns')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 650));
      expect(vm.turns, hasLength(13));
      expect(vm.turns.last.status, 'ok');
      await tester.tap(find.byKey(const Key('new-turns')));
      await settle(tester);
      expect(position.extentAfter, lessThan(2));
    },
  );
  testWidgets('error retry and loading states are visible', (tester) async {
    final (vm, _) = await mount(tester);
    vm.turns = [];
    vm.failed = true;
    vm.notifyListeners();
    await tester.pump();
    expect(find.text('Thử lại'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await settle(tester);
    expect(vm.turns, hasLength(12));
    expect(vm.failed, isFalse);
    vm.turns = [];
    vm.loading = true;
    vm.notifyListeners();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    vm.loading = false;
    vm.notifyListeners();
    await settle(tester);
  });
  testWidgets('mobile controls meet tap target and label guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await mount(tester, size: const Size(390, 844));
    expect(find.bySemanticsLabel(RegExp('Cài đặt')), findsWidgets);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
  testWidgets('2.0x text scaling fits mobile without RenderFlex overflow', (
    tester,
  ) async {
    final (vm, _) = await mount(
      tester,
      size: const Size(390, 844),
      scale: 2.0,
      theme: 'dark',
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(Key('open-session-${vm.sessionId}')));
    await settle(tester);
    await tester.tap(find.byKey(Key('open-session-${vm.sessionId}')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('nav-2')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('nav-3')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('nav-4')));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'live sign-in, health check, WAV upload, signed audio, enrollment & resume catch-up',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final seed = jsonDecode(
        File('assets/demo.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final session = Map<String, dynamic>.from(
        (seed['sessions'] as List<dynamic>).first as Map,
      );
      var device = Map<String, dynamic>.from(
        (seed['devices'] as List<dynamic>).first as Map,
      );
      final speakers = [
        for (final s in seed['speakers'] as List<dynamic>)
          Map<String, dynamic>.from(s as Map),
      ];
      final turns = [
        Map<String, dynamic>.from({
          ...(seed['turns'] as List<dynamic>).first as Map,
          'audio_path': '${session['id']}/turn-1.wav',
        }),
      ];
      var turnsFetchCount = 0;
      Uri? playedUri;

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/auth/v1/token') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['password'] != 'correct-pass') {
            return jsonResponse({'error': 'invalid_grant'}, 400);
          }
          return jsonResponse({
            'access_token': 'live-token',
            'user': {'id': 'u-1'},
          });
        }
        if (path == '/rest/v1/sessions') {
          return jsonResponse([session]);
        }
        if (path == '/rest/v1/devices') {
          return jsonResponse([device]);
        }
        if (path == '/rest/v1/speakers') {
          if (request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final created = <String, dynamic>{
              ...speakers.first,
              'id': 'spk-created',
              'name': body['name'],
              'role': body['role'],
              'lang': body['lang'],
            };
            speakers.add(created);
            return jsonResponse([created], 201);
          }
          if (request.method == 'DELETE') {
            final idFilter = request.url.queryParameters['id'] ?? '';
            final id = idFilter.replaceFirst('eq.', '');
            speakers.removeWhere((s) => s['id'] == id);
            return http.Response('', 204);
          }
          return jsonResponse(speakers);
        }
        if (path == '/rest/v1/session_speakers') {
          if (request.method == 'POST') {
            return http.Response('', 201);
          }
          return jsonResponse([
            {'speaker_id': speakers.first['id']},
          ]);
        }
        if (path == '/rest/v1/turns') {
          turnsFetchCount++;
          return jsonResponse(turns);
        }
        if (path == '/rest/v1/glossary_terms') {
          return jsonResponse(seed['glossary']);
        }
        if (path == '/healthz') {
          return jsonResponse({
            'ok': true,
            'vad': 'silero',
            'speaker_model': '3dspeaker',
            'stt': ['groq/whisper-large-v3'],
            'llm': ['groq/llama-3.3-70b-versatile'],
            'eval_mode': false,
          });
        }
        if (path.endsWith('/turns') && request.method == 'POST') {
          final uploaded = <String, dynamic>{
            ...turns.first,
            'id': 'turn-uploaded',
            'turn_id': 'turn-uploaded',
            'idx': 2,
            'asr_text': 'Em đã đo S11 trên VNA.',
            'translation': 'I measured S11 on the VNA.',
            'status': 'ok',
          };
          turns.add(uploaded);
          return jsonResponse(uploaded);
        }
        if (path.endsWith('/enroll') && path.contains('/v1/devices/')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          device = {
            ...device,
            'enroll_speaker_id': body['speaker_id'],
          };
          return jsonResponse({
            'device_id': device['id'],
            'enroll_speaker_id': body['speaker_id'],
          });
        }
        if (path.startsWith('/storage/v1/object/sign/audio/')) {
          return jsonResponse({
            'signedURL': '/object/sign/audio/sess/turn-1.wav?token=ok',
          });
        }
        return jsonResponse(const {});
      });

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
      final coordinator = AppSessionCoordinator(
        settings: settings,
        workspace: workspace,
        demoRepository: demo,
        httpClient: client,
      );

      await tester.pumpWidget(
        VtransApp(
          settings: settings,
          workspace: workspace,
          auth: coordinator,
          pickWav: () async => validWavBytes(),
          onPlayAudio: (uri) async {
            playedUri = uri;
          },
        ),
      );
      await settle(tester);

      // Redirected to /signin because demo == false and userId == null
      expect(find.byKey(const Key('email-input')), findsOneWidget);

      // Failed sign-in shows authError
      await tester.enterText(
        find.byKey(const Key('email-input')),
        'lecturer@edu.vn',
      );
      await tester.enterText(
        find.byKey(const Key('password-input')),
        'wrong-pass',
      );
      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await settle(tester);
      expect(find.byKey(const Key('auth-error')), findsOneWidget);

      // Valid sign-in enters Live workspace
      await tester.enterText(
        find.byKey(const Key('password-input')),
        'correct-pass',
      );
      await tester.tap(find.byKey(const Key('sign-in-submit')));
      await settle(tester);
      expect(workspace.repository.isDemo, isFalse);
      expect(find.byKey(const Key('check-health')), findsOneWidget);
      expect(find.textContaining('Đã kết nối · Dữ liệu của bạn'), findsNothing);
      expect(workspace.turns, hasLength(1));

      // Check server health
      await tester.tap(find.byKey(const Key('check-health')));
      await settle(tester);
      expect(find.text('Máy chủ phản hồi'), findsOneWidget);

      // Upload WAV turn
      await tester.tap(find.byKey(const Key('upload-wav')));
      await settle(tester);
      expect(workspace.turns, hasLength(2));

      // Select turn 1 and toggle signed audio playback
      await tester.ensureVisible(find.byType(TurnRow).first);
      await settle(tester);
      await tester.tap(find.byType(TurnRow).first);
      await settle(tester);
      await tester.tap(find.byKey(const Key('play-audio')));
      await settle(tester);
      expect(playedUri?.toString(), contains('/storage/v1/object/sign/audio/'));
      expect(find.text('Dừng phát'), findsOneWidget);

      // App resume triggers catch-up refresh
      final beforeResume = turnsFetchCount;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(turnsFetchCount, greaterThan(beforeResume));

      // Dedicated Devices & Speakers tab: arm enrollment, add speaker, attach via picker, and delete speaker
      await tester.tap(find.byKey(const Key('nav-2')));
      await settle(tester);
      await tester.tap(find.byKey(Key('arm-enroll-${device['id']}')));
      await settle(tester);
      expect(find.byKey(Key('disarm-enroll-${device['id']}')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('add-speaker'), skipOffstage: false),
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('add-speaker')));
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('speaker-name')),
        'KS. Minh',
      );
      // Empty custom role is rejected; suggestion chip fills it and custom text overrides cleanly.
      await tester.tap(find.byKey(const Key('save-speaker')));
      await settle(tester);
      expect(find.text('Nhập vai trò từ 1 đến 60 ký tự.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('role-chip-Phản biện')));
      await settle(tester);
      expect(
        tester.widget<TextFormField>(find.byKey(const Key('speaker-role'))).controller?.text,
        'Phản biện',
      );
      await tester.enterText(
        find.byKey(const Key('speaker-role')),
        'Kỹ sư RF',
      );
      await tester.tap(find.byKey(const Key('save-speaker')));
      await settle(tester);
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
      });
      await settle(tester);
      expect(workspace.speakers.any((s) => s.name == 'KS. Minh' && s.role == 'Kỹ sư RF'), isTrue);
      expect(find.text('KS. Minh', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('Kỹ sư RF', skipOffstage: false), findsOneWidget);

      // Attach KS. Minh to selected session via picker & verify SnackBar notification
      await tester.ensureVisible(
        find.byKey(const Key('attach-speaker-spk-created'), skipOffstage: false),
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('attach-speaker-spk-created')));
      await settle(tester);
      expect(find.byKey(const Key('attach-speaker-dialog')), findsOneWidget);
      expect(
        find.byKey(const Key('attach-speaker-session-dropdown')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('confirm-attach-speaker-btn')));
      await settle(tester);
      expect(find.textContaining('Đã thêm KS. Minh vào hội thoại'), findsOneWidget);

      // Delete KS. Minh & verify SnackBar notification
      await tester.ensureVisible(
        find.byKey(const Key('delete-speaker-spk-created'), skipOffstage: false),
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('delete-speaker-spk-created')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-speaker-btn')));
      await settle(tester);
      expect(workspace.speakers.any((s) => s.id == 'spk-created'), isFalse);
      expect(find.text('Đã xóa người tham gia KS. Minh'), findsOneWidget);

      await coordinator.dispose();
      workspace.dispose();
      settings.dispose();
      await demo.dispose();
    },
  );

  testWidgets(
    'separated summary and minutes icon dialogs generate, copy, and persist cleanly',
    (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      final (vm, _) = await mount(tester);

      // Right-side Summary icon opens Summary-only dialog
      await tester.tap(find.byKey(const Key('open-summary')));
      await settle(tester);
      expect(find.byKey(const Key('generate-minutes-btn')), findsOneWidget);
      expect(find.byKey(const Key('copy-summary-btn')), findsNothing);

      await tester.tap(find.byKey(const Key('generate-minutes-btn')));
      await settle(tester);
      expect(find.byKey(const Key('minutes-summary-text')), findsOneWidget);
      expect(find.byKey(const Key('minutes-md-text')), findsNothing);
      expect(find.byKey(const Key('copy-summary-btn')), findsOneWidget);
      expect(vm.session?.summary, isNotNull);
      expect(vm.session?.summary, isNot(contains('[#02')));
      expect(vm.session?.minutesMd, contains('BIÊN BẢN CUỘC HỌP'));
      expect(vm.session?.minutesMd, isNot(contains('### #01')));

      await tester.tap(find.byKey(const Key('copy-summary-btn')));
      await settle(tester);
      expect(copiedText, equals(vm.session?.summary));

      await tester.tap(find.byKey(const Key('close-minutes-btn')));
      await settle(tester);

      // Right-side Minutes icon opens Minutes-only dialog
      await tester.tap(find.byKey(const Key('open-minutes')));
      await settle(tester);
      expect(find.byKey(const Key('minutes-md-text')), findsOneWidget);
      expect(find.byKey(const Key('minutes-summary-text')), findsNothing);
      await tester.tap(find.byKey(const Key('copy-minutes-btn')));
      await settle(tester);
      expect(copiedText, equals(vm.session?.minutesMd));
      await tester.tap(find.byKey(const Key('close-minutes-btn')));
      await settle(tester);

      // Home conversation card shows ready status badge & clean edit/delete actions
      expect(find.textContaining('Đã có biên bản'), findsAtLeastNWidgets(1));
    },
  );

  testWidgets(
    'home conversations support single delete, select-all delete, and delete-all',
    (tester) async {
      final (vm, _) = await mount(tester);
      final s2 = await vm.repository.saveSession(
        title: 'Cuộc họp số 2',
        mode: 'glossary',
        historyTurns: 4,
      );
      final s3 = await vm.repository.saveSession(
        title: 'Cuộc họp số 3',
        mode: 'independent',
        historyTurns: 0,
      );
      await tester.runAsync(() => vm.refresh());
      await settle(tester);
      expect(vm.sessions, hasLength(3));

      await tester.ensureVisible(find.byKey(Key('delete-session-${s3.id}')));
      await settle(tester);
      await tester.tap(find.byKey(Key('delete-session-${s3.id}')));
      await settle(tester);
      await tester.tap(find.text('Hủy'));
      await settle(tester);
      expect(vm.sessions, hasLength(3));

      await tester.tap(find.byKey(Key('delete-session-${s3.id}')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-btn')));
      await settle(tester);
      expect(vm.sessions, hasLength(2));
      expect(vm.sessions.any((s) => s.id == s3.id), isFalse);

      // Select all -> delete selected
      await tester.ensureVisible(find.byKey(const Key('select-all-sessions')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('select-all-sessions')));
      await settle(tester);
      expect(find.byKey(const Key('delete-selected-sessions')), findsOneWidget);
      await tester.tap(find.byKey(const Key('delete-selected-sessions')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-btn')));
      await settle(tester);
      expect(vm.sessions, isEmpty);
      expect(find.text('Chưa có hội thoại'), findsWidgets);

      // Recreate a session and verify delete-all button works directly
      await vm.repository.saveSession(
        title: 'Cuộc họp mới ${s2.title}',
        mode: 'glossary_history',
        historyTurns: 6,
      );
      await tester.runAsync(() => vm.refresh());
      await settle(tester);
      expect(vm.sessions, hasLength(1));

      await tester.tap(find.byKey(const Key('delete-all-sessions')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-btn')));
      await settle(tester);
      expect(vm.sessions, isEmpty);
    },
  );

  testWidgets(
    'home conversations and dedicated devices tab pass mobile a11y guidelines',
    (tester) async {
      final handle = tester.ensureSemantics();
      await mount(tester, size: const Size(390, 844));
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.byKey(const Key('nav-2')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    },
  );

  testWidgets(
    'home list, conversation opening, and minutes dialog fit mobile at 2.0x text scale',
    (tester) async {
      final (vm, _) = await mount(
        tester,
        size: const Size(390, 844),
        scale: 2.0,
        theme: 'dark',
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(Key('open-session-${vm.sessionId}')));
      await settle(tester);
      await tester.tap(find.byKey(Key('open-session-${vm.sessionId}')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('open-minutes')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('open-minutes')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('generate-minutes-btn')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('close-minutes-btn')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(
        find.byKey(const Key('back-to-conversations')),
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('back-to-conversations')));
      await settle(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'minutes dialog deletes saved minutes cleanly and home shows labeled actions',
    (tester) async {
      final (vm, _) = await mount(tester);
      final initialTurns = vm.turns.length;

      expect(find.byKey(const Key('delete-current-session')), findsNothing);
      expect(find.byKey(const Key('add-sample')), findsNothing);
      expect(find.text('Thầy giáo & người tham gia khác'), findsNothing);
      expect(find.text('Phía tôi'), findsNothing);
      expect(find.textContaining(RegExp(r'\d+ hội thoại')), findsNothing);
      expect(find.text('Thiết bị ngắt kết nối'), findsNothing);
      expect(find.text('Trang chủ'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-minutes')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('generate-minutes-btn')));
      await settle(tester);
      expect(find.byKey(const Key('delete-minutes-btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete-minutes-btn')));
      await settle(tester);
      expect(find.text('Xóa biên bản cuộc họp?'), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await settle(tester);
      expect(vm.session?.summary, isNotNull);

      await tester.tap(find.byKey(const Key('delete-minutes-btn')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-minutes-btn')));
      await settle(tester);
      expect(vm.session?.summary, isNull);
      expect(vm.session?.minutesMd, isNull);
      expect(vm.session?.summarizedAt, isNull);
      expect(vm.turns, hasLength(initialTurns));
      expect(find.byKey(const Key('delete-minutes-btn')), findsNothing);
      expect(find.textContaining('Chưa có biên bản'), findsOneWidget);

      await tester.tap(find.byKey(const Key('close-minutes-btn')));
      await settle(tester);

      final sid = vm.sessionId!;
      await tester.ensureVisible(find.byKey(Key('edit-session-$sid')));
      await settle(tester);
      final editBtn = tester.widget<IconButton>(
        find.byKey(Key('edit-session-$sid')),
      );
      final deleteBtn = tester.widget<IconButton>(
        find.byKey(Key('delete-session-$sid')),
      );
      expect(editBtn.tooltip, 'Sửa hội thoại');
      expect(deleteBtn.tooltip, 'Xóa cuộc hội thoại');
      expect(find.byTooltip('Làm mới'), findsNothing);
      final summaryBtn = tester.widget<IconButton>(
        find.byKey(const Key('open-summary')),
      );
      expect(summaryBtn.tooltip, 'Tóm tắt');
    },
  );

  testWidgets(
    'search screen displays 3-column glossary table, validates and adds terms',
    (tester) async {
      final (vm, _) = await mount(tester);
      await tester.tap(find.byKey(const Key('nav-3')));
      await settle(tester);

      expect(find.byKey(const Key('glossary-table')), findsOneWidget);
      expect(find.text('Từ viết tắt'), findsOneWidget);
      expect(find.text('Tiếng Anh'), findsOneWidget);
      expect(find.text('Tiếng Việt'), findsOneWidget);
      expect(find.text('LPF'), findsOneWidget);

      await tester.tap(find.byKey(const Key('add-glossary-term')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('save-glossary-term')));
      await settle(tester);
      expect(
        find.text('Nhập thuật ngữ tiếng Anh và tiếng Việt từ 1 đến 120 ký tự'),
        findsAtLeastNWidgets(1),
      );

      await tester.enterText(find.byKey(const Key('glossary-abbr')), 'AGC');
      await tester.enterText(
        find.byKey(const Key('glossary-en')),
        'automatic gain control',
      );
      await tester.enterText(
        find.byKey(const Key('glossary-vi')),
        'điều khiển độ lợi tự động',
      );
      await tester.tap(find.byKey(const Key('save-glossary-term')));
      await settle(tester);

      expect(vm.glossary.first.displayAbbreviation, 'AGC');
      expect(find.text('AGC'), findsOneWidget);
      expect(find.text('Low-Pass Filter'), findsOneWidget);
      expect(find.text('Automatic Gain Control'), findsOneWidget);
      expect(find.text('Điều khiển độ lợi tự động'), findsOneWidget);
      expect(find.text('Thuật ngữ'), findsOneWidget);
      expect(find.text('Thuật ngữ ĐT–VT'), findsNothing);
      expect(find.text('Tìm nội dung, thuật ngữ…'), findsOneWidget);
      expect(find.textContaining('không cần dấu'), findsNothing);

      await tester.enterText(find.byKey(const Key('search-input')), 'AGC');
      await settle(tester);
      expect(find.text('Automatic Gain Control'), findsOneWidget);
      expect(find.text('Bộ lọc thông thấp'), findsNothing);

      // Reopen dialog and reject duplicate term
      await tester.tap(find.byKey(const Key('add-glossary-term')));
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('glossary-en')),
        'automatic gain control',
      );
      await tester.enterText(
        find.byKey(const Key('glossary-vi')),
        'điều khiển độ lợi tự động',
      );
      await tester.tap(find.byKey(const Key('save-glossary-term')));
      await settle(tester);
      expect(
        find.text('Thuật ngữ tiếng Anh và tiếng Việt này đã tồn tại'),
        findsOneWidget,
      );

      // Dismiss duplicate dialog and clear search, then edit and delete the created term
      await tester.tap(find.text('Hủy'));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('search-input')), '');
      await settle(tester);

      final createdId = vm.glossary.first.id;
      await tester.tap(find.byKey(Key('edit-glossary-$createdId')));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('glossary-abbr')), 'VGA');
      await tester.enterText(
        find.byKey(const Key('glossary-en')),
        'variable gain amplifier',
      );
      await tester.enterText(
        find.byKey(const Key('glossary-vi')),
        'bộ khuếch đại điều khiển',
      );
      await tester.tap(find.byKey(const Key('save-glossary-term')));
      await settle(tester);

      expect(vm.glossary.first.displayAbbreviation, 'VGA');
      expect(find.text('VGA'), findsOneWidget);
      expect(find.text('Variable Gain Amplifier'), findsOneWidget);
      expect(find.text('Bộ khuếch đại điều khiển'), findsOneWidget);
      expect(find.text('AGC'), findsNothing);

      await tester.tap(find.byKey(Key('delete-glossary-$createdId')));
      await settle(tester);
      expect(find.text('Xóa thuật ngữ này?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-delete-glossary-btn')));
      await settle(tester);

      expect(vm.glossary.any((t) => t.id == createdId), isFalse);
      expect(find.text('VGA'), findsNothing);
      expect(find.text('Variable Gain Amplifier'), findsNothing);
    },
  );

  testWidgets(
    'glossary table and settings pass mobile a11y guidelines',
    (tester) async {
      final handle = tester.ensureSemantics();
      await mount(tester, size: const Size(390, 844));
      await tester.tap(find.byKey(const Key('nav-3')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.byKey(const Key('nav-4')));
      await settle(tester);
      expect(find.text('Kết nối'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    },
  );

  testWidgets(
    'glossary table, add-term dialog, and settings fit mobile at 2.0x text scale',
    (tester) async {
      await mount(tester, size: const Size(390, 844), scale: 2.0, theme: 'dark');
      await tester.tap(find.byKey(const Key('nav-3')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('add-glossary-term')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('add-glossary-term')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Hủy'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('nav-4')));
      await settle(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'conversation bubbles align student right and teacher plus other speakers left with original audio and translation toggle',
    (tester) async {
      final (vm, _) = await mount(tester);
      final feedScrollable = find.descendant(
        of: find.byKey(const Key('turn-feed')),
        matching: find.byType(Scrollable),
      );

      // Expand turn #3 ('low-noise amplifier', no 'LNA' in source) -> expands unspoken LNA to full Vietnamese
      final turn3ToggleKey = Key('toggle-translation-${vm.turns[2].id}');
      await tester.scrollUntilVisible(
        find.byKey(turn3ToggleKey),
        200,
        scrollable: feedScrollable,
      );
      await tester.ensureVisible(find.byKey(turn3ToggleKey));
      await settle(tester);
      await tester.tap(find.byKey(turn3ToggleKey));
      await settle(tester);
      final expectedTurn3 = FormalTranslationFormatter.format(
        vm.turns[2].translation!,
        targetLang: vm.turns[2].tgtLang ?? 'vi',
        sourceText: vm.turns[2].asrText,
        glossaryHits: vm.turns[2].glossaryHits,
      );
      expect(
        expectedTurn3,
        contains('và bộ khuếch đại tạp âm thấp như thế nào'),
      );
      expect(
        find.descendant(
          of: find.byKey(ValueKey(vm.turns[2].id)),
          matching: find.text(expectedTurn3, skipOffstage: false),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(ValueKey(vm.turns[2].id)),
          matching: find.textContaining('mạch LNA', skipOffstage: false),
        ),
        findsNothing,
      );
      await tester.tap(find.byKey(turn3ToggleKey));
      await settle(tester);

      final sp3 = Speaker.fromJson({
        'id': 'sp-guest-1',
        'owner': vm.sessions.first.owner,
        'name': 'TS. Lan',
        'role': 'other',
        'lang': 'vi',
        'created_at': '2026-11-22T00:00:00Z',
      });
      final sp4 = Speaker.fromJson({
        'id': 'sp-guest-2',
        'owner': vm.sessions.first.owner,
        'name': 'KS. Nam',
        'role': 'other',
        'lang': 'en',
        'created_at': '2026-11-22T00:00:00Z',
      });
      vm.speakers = [...vm.speakers, sp3, sp4];
      final base = vm.turns.first;
      vm.turns = [
        vm.turns[0], // teacher
        vm.turns[1], // student
        Turn.fromJson({
          ...base.toJson(),
          'id': 'turn-other-1',
          'idx': 3,
          'speaker_id': sp3.id,
          'asr_text': 'Ý kiến phản biện 1.',
          'translation': 'Reviewer comment 1.',
        }),
        Turn.fromJson({
          ...base.toJson(),
          'id': 'turn-other-2',
          'idx': 4,
          'speaker_id': sp4.id,
          'asr_text': 'Reviewer comment 2.',
          'translation': 'Ý kiến phản biện 2.',
        }),
      ];
      vm.notifyListeners();
      await settle(tester);

      // Bubble numbering and 'Âm thanh gốc' are not shown in chat bubbles; 'Âm thanh gốc' & VAD chart belong in TurnInspector
      expect(find.text('#01'), findsNothing);
      expect(find.text('#02'), findsNothing);
      expect(find.text('Âm thanh gốc'), findsNothing);

      // Left/right bubble alignment: student right, teacher and both 'other' speakers left
      Alignment alignmentOf(String turnId) {
        final row = find.byKey(ValueKey(turnId));
        final align = tester.widget<Align>(
          find.descendant(of: row, matching: find.byType(Align)).first,
        );
        return align.alignment as Alignment;
      }

      await tester.scrollUntilVisible(
        find.byKey(ValueKey(vm.turns[0].id)),
        -240,
        scrollable: feedScrollable,
      );
      await settle(tester);
      expect(alignmentOf(vm.turns[0].id), Alignment.centerLeft);
      await tester.scrollUntilVisible(
        find.byKey(ValueKey(vm.turns[1].id)),
        240,
        scrollable: feedScrollable,
      );
      await settle(tester);
      expect(alignmentOf(vm.turns[1].id), Alignment.centerRight);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('turn-other-1')),
        240,
        scrollable: feedScrollable,
      );
      await settle(tester);
      expect(alignmentOf('turn-other-1'), Alignment.centerLeft);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('turn-other-2')),
        240,
        scrollable: feedScrollable,
      );
      await settle(tester);
      expect(alignmentOf('turn-other-2'), Alignment.centerLeft);

      // Scroll back to turn 1: tap bubble to populate TurnInspector with Âm thanh gốc, VAD chart, and Delete at bottom
      await tester.scrollUntilVisible(
        find.byKey(ValueKey(vm.turns[0].id)),
        -240,
        scrollable: feedScrollable,
      );
      await settle(tester);
      final formalFirstTranslation = FormalTranslationFormatter.format(
        vm.turns[0].translation!,
        targetLang: vm.turns[0].tgtLang ?? 'vi',
      );
      expect(find.text(vm.turns[0].asrText!), findsOneWidget);
      expect(find.text(formalFirstTranslation), findsNothing);
      await tester.tap(find.text(vm.turns[0].asrText!));
      await settle(tester);

      final inspectorFinder = find.byKey(const Key('turn-inspector'));
      final bubbleFinder = find.byKey(ValueKey(vm.turns[0].id));
      expect(
        find.descendant(of: bubbleFinder, matching: find.text('Âm thanh gốc')),
        findsNothing,
      );
      expect(
        find.descendant(of: bubbleFinder, matching: find.text('Xóa')),
        findsNothing,
      );
      expect(
        find.byKey(Key('delete-turn-${vm.turns[0].id}')),
        findsNothing,
      );
      expect(
        find.descendant(of: inspectorFinder, matching: find.text('Âm thanh gốc')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: inspectorFinder, matching: find.text('#1')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: inspectorFinder,
          matching: find.byKey(const Key('voice-activity-chart')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: inspectorFinder,
          matching: find.text('Nhận diện giọng nói'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: inspectorFinder,
          matching: find.textContaining('Giọng nói ('),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: inspectorFinder,
          matching: find.textContaining('Tạp âm ('),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('turn-waveform-chart'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('voice-activity-chart'))).dy,
        ),
      );
      if (vm.turns[0].glossaryHits.isNotEmpty) {
        final inspectorGlossary = find.descendant(
          of: inspectorFinder,
          matching: find.text('Thuật ngữ'),
        );
        expect(
          tester.getTopLeft(find.byKey(const Key('voice-activity-chart'))).dy,
          lessThan(tester.getTopLeft(inspectorGlossary).dy),
        );
      }
      final inspectorDelete = find.descendant(
        of: inspectorFinder,
        matching: find.byKey(const Key('inspector-delete-turn')),
      );
      expect(inspectorDelete, findsOneWidget);

      final toggleKey = Key('toggle-translation-${vm.turns[0].id}');
      await tester.scrollUntilVisible(
        find.byKey(toggleKey),
        120,
        scrollable: feedScrollable,
      );
      await settle(tester);
      expect(
        find.descendant(of: find.byKey(toggleKey), matching: find.text('Xem bản dịch')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(toggleKey));
      await settle(tester);
      expect(find.text(formalFirstTranslation), findsOneWidget);
      expect(formalFirstTranslation, contains('Xin chào Minh.'));
      expect(formalFirstTranslation, contains('vui lòng trình bày'));
      expect(formalFirstTranslation, isNot(contains('nhé')));
      expect(formalFirstTranslation, isNot(contains('giúp thầy')));
      expect(
        find.descendant(of: find.byKey(toggleKey), matching: find.text('Ẩn bản dịch')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(toggleKey));
      await settle(tester);
      expect(find.text(formalFirstTranslation), findsNothing);
    },
  );

  testWidgets(
    'disconnected device records actual transcript, translates accurately, and shows measured waveform on inspect',
    (tester) async {
      const heardText = 'Em kiểm tra mạch bộ lọc thông dải mới.';
      const expectedMt = 'I am testing the new band-pass filter circuit.';
      final recorder = _FakeAppAudioRecorder(transcript: heardText);
      final player = _FakeAppAudioPlayer();
      final translator = FakeAppTranslator(
        translations: const {heardText: expectedMt},
      );
      final (vm, _) = await mount(
        tester,
        recorder: recorder,
        audioPlayer: player,
        translator: translator,
      );
      final feedScrollable = find.descendant(
        of: find.byKey(const Key('turn-feed')),
        matching: find.byType(Scrollable),
      );

      expect(find.textContaining('Ngắt kết nối'), findsOneWidget);
      final langToggle = find.byKey(const Key('record-lang-toggle'));
      expect(langToggle, findsOneWidget);
      expect(
        find.descendant(of: langToggle, matching: find.text('VI → EN')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('record-app-audio')), findsOneWidget);

      await tester.tap(langToggle);
      await settle(tester);
      expect(
        find.descendant(of: langToggle, matching: find.text('EN → VI')),
        findsOneWidget,
      );
      await tester.tap(langToggle);
      await settle(tester);
      expect(
        find.descendant(of: langToggle, matching: find.text('VI → EN')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('record-app-audio')));
      await settle(tester);
      expect(recorder.recording, isTrue);
      expect(recorder.lastLanguageCode, 'vi');
      expect(find.textContaining('Đang nghe: $heardText'), findsOneWidget);
      expect(find.byKey(const Key('stop-app-recording')), findsOneWidget);
      expect(find.byKey(const Key('cancel-app-recording')), findsOneWidget);

      await tester.tap(find.byKey(const Key('stop-app-recording')));
      await settle(tester);
      expect(recorder.recording, isFalse);
      expect(vm.turns, hasLength(13));
      final recordedTurn = vm.turns.last;
      expect(recordedTurn.asrText, heardText);
      expect(recordedTurn.translation, expectedMt);
      expect(recordedTurn.asrText, isNot(contains('Demo ngoại tuyến')));
      expect(vm.localAudio(recordedTurn.id), isNotNull);
      expect(vm.selectedTurnId, recordedTurn.id);
      final waveformFinder = find.byKey(const Key('turn-waveform-chart'));
      expect(waveformFinder, findsOneWidget);
      expect(find.textContaining('PCM16'), findsNothing);
      expect(find.textContaining('Biểu đồ dạng sóng'), findsNothing);

      // Interactive waveform tap seeks & starts playback
      final box = tester.renderObject<RenderBox>(waveformFinder);
      final tapPoint =
          box.localToGlobal(Offset(box.size.width * 0.4, box.size.height * 0.4));
      await tester.tapAt(tapPoint);
      await settle(tester);
      expect(player.playedByteCalls, 1);
      expect(player.lastInitialFraction, greaterThan(0.1));
      expect(vm.playingTurnId, recordedTurn.id);

      // Tap inspector audio stop button
      final audioBtn = find.byKey(const Key('play-audio'));
      await tester.ensureVisible(audioBtn);
      await settle(tester);
      await tester.tap(audioBtn);
      await settle(tester);
      expect(player.stopCalls, greaterThanOrEqualTo(1));
      expect(vm.playingTurnId, isNull);

      // Per-turn Reply and per-turn Delete on recorded turn
      final replyBtn = find.byKey(Key('reply-turn-${recordedTurn.id}'));
      await tester.scrollUntilVisible(replyBtn, 160, scrollable: feedScrollable);
      await settle(tester);
      await tester.tap(replyBtn);
      await settle(tester);
      expect(find.byKey(const Key('turn-reply-composer')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('reply-input')),
        'band-pass filter',
      );
      await tester.tap(find.byKey(const Key('send-reply')));
      await settle(tester);
      expect(vm.turns, hasLength(14));
      final replyTurn = vm.turns.last;
      expect(replyTurn.replyToTurnId, recordedTurn.id);
      expect(replyTurn.translation, 'bộ lọc thông dải');
      expect(find.byKey(const Key('turn-reply-composer')), findsNothing);

      expect(
        find.byKey(Key('delete-turn-${replyTurn.id}')),
        findsNothing,
      );
      final deleteReplyBtn = find.byKey(const Key('inspector-delete-turn'));
      await tester.ensureVisible(deleteReplyBtn);
      await settle(tester);
      await tester.tap(deleteReplyBtn);
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-turn-btn')));
      await settle(tester);
      expect(vm.turns, hasLength(13));
      expect(vm.turns.any((t) => t.id == replyTurn.id), isFalse);

      // Simulate online hardware device -> hide in-app recorder fallback
      vm.devices = [
        Device(
          id: 'desk-online',
          owner: vm.sessions.first.owner,
          name: 'Desk Demo',
          activeSessionId: vm.sessionId,
          enrollSpeakerId: null,
          lastSeen: DateTime.now().toUtc(),
        ),
      ];
      vm.notifyListeners();
      await settle(tester);
      expect(find.textContaining('Desk Demo'), findsNothing);
      expect(find.textContaining(RegExp(r'\d+ lượt nói')), findsNothing);
      expect(find.text('Hoàn tất'), findsNothing);
      expect(find.byKey(const Key('record-app-audio')), findsNothing);
    },
  );

  testWidgets(
    'tapping a turn on mobile 390px opens waveform chart sheet and passes a11y guidelines',
    (tester) async {
      final handle = tester.ensureSemantics();
      final (vm, _) = await mount(tester, size: const Size(390, 844));
      await tester.tap(find.byKey(Key('open-session-${vm.sessionId}')));
      await settle(tester);
      final feedScrollable = find.descendant(
        of: find.byKey(const Key('turn-feed')),
        matching: find.byType(Scrollable),
      );
      final firstTurnCard = find.byKey(ValueKey(vm.turns.first.id));
      await tester.scrollUntilVisible(
        firstTurnCard,
        200,
        scrollable: feedScrollable,
      );
      await settle(tester);
      expect(find.text('#01'), findsNothing);
      await tester.tap(find.textContaining('Good morning Minh'));
      await settle(tester);
      expect(find.text('Âm thanh gốc'), findsOneWidget);
      expect(find.text('#1'), findsNothing);
      expect(find.byKey(const Key('turn-waveform-chart')), findsOneWidget);
      expect(find.byKey(const Key('voice-activity-chart')), findsOneWidget);
      expect(find.text('Nhận diện giọng nói'), findsOneWidget);
      expect(find.textContaining('Giọng nói ('), findsOneWidget);
      expect(find.textContaining('Tạp âm ('), findsOneWidget);
      expect(find.text('Biểu đồ dạng sóng'), findsNothing);
      expect(find.textContaining('PCM16'), findsNothing);
      expect(find.byKey(const Key('inspector-delete-turn')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.ensureVisible(find.byKey(const Key('inspector-delete-turn')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('inspector-delete-turn')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-turn-btn')));
      await settle(tester);
      expect(vm.turns, hasLength(11));
      expect(find.byKey(const Key('turn-waveform-chart')), findsNothing);
      handle.dispose();
    },
  );

  testWidgets(
    'expanded conversation bubble passes mobile a11y guidelines at 390px',
    (tester) async {
      final handle = tester.ensureSemantics();
      final (vm, _) = await mount(tester, size: const Size(390, 844));
      await tester.tap(find.byKey(Key('open-session-${vm.sessionId}')));
      await settle(tester);
      final feedScrollable = find.descendant(
        of: find.byKey(const Key('turn-feed')),
        matching: find.byType(Scrollable),
      );
      final toggleBtn = find.byKey(Key('toggle-translation-${vm.turns.first.id}'));
      await tester.scrollUntilVisible(
        toggleBtn,
        200,
        scrollable: feedScrollable,
      );
      await settle(tester);
      await tester.tap(toggleBtn);
      await settle(tester);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    },
  );

  testWidgets(
    'expanded conversation bubble fits mobile 390px at 2.0x text scale',
    (tester) async {
      final (vmDark, _) = await mount(
        tester,
        size: const Size(390, 844),
        scale: 2.0,
        theme: 'dark',
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(
        find.byKey(Key('open-session-${vmDark.sessionId}')),
      );
      await settle(tester);
      await tester.tap(find.byKey(Key('open-session-${vmDark.sessionId}')));
      await settle(tester);
      final feedScrollable = find.descendant(
        of: find.byKey(const Key('turn-feed')),
        matching: find.byType(Scrollable),
      );
      final toggleBtn = find.byKey(
        Key('toggle-translation-${vmDark.turns.first.id}'),
      );
      await tester.scrollUntilVisible(
        toggleBtn,
        200,
        scrollable: feedScrollable,
      );
      await settle(tester);
      await tester.tap(toggleBtn);
      await settle(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'flat conversations omit sub-sessions and history turns, and devices tab picks session and deletes speaker',
    (tester) async {
      final (vm, _) = await mount(tester);

      // Sub-sessions are removed: only main conversations exist
      expect(find.text('Thêm phiên nhỏ'), findsNothing);

      await tester.tap(find.byKey(const Key('create-session')));
      await settle(tester);
      expect(find.byKey(const Key('session-history-turns')), findsNothing);
      expect(find.text('Số lượt lịch sử'), findsNothing);
      expect(find.text('Số lượt lịch sử (0–30)'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('session-title')),
        'Hội thoại đồ án mới',
      );
      await tester.tap(find.byKey(const Key('save-session')));
      await settle(tester);
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
      });
      await settle(tester);
      expect(
        vm.sessions.any(
          (s) => s.title == 'Hội thoại đồ án mới' && s.historyTurns == 6,
        ),
        isTrue,
      );

      // Dedicated Thiết bị & Người nói tab: add speaker with free-text role, attach to chosen session + notification, delete speaker + notification
      await tester.tap(find.byKey(const Key('nav-2')));
      await settle(tester);
      await tester.ensureVisible(
        find.byKey(const Key('add-speaker'), skipOffstage: false),
      );
      await settle(tester);
      await tester.tap(find.byKey(const Key('add-speaker')));
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('speaker-name')),
        'PGS. Hà',
      );
      await tester.tap(find.byKey(const Key('role-chip-Phản biện')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('save-speaker')));
      await settle(tester);
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
      });
      await settle(tester);
      final added = vm.speakers.firstWhere((s) => s.name == 'PGS. Hà');
      expect(added.role, 'Phản biện');

      await tester.ensureVisible(
        find.byKey(Key('attach-speaker-${added.id}'), skipOffstage: false),
      );
      await settle(tester);
      await tester.tap(find.byKey(Key('attach-speaker-${added.id}')));
      await settle(tester);
      expect(find.byKey(const Key('attach-speaker-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-attach-speaker-btn')));
      await settle(tester);
      expect(find.textContaining('Đã thêm PGS. Hà vào hội thoại'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(Key('delete-speaker-${added.id}'), skipOffstage: false),
      );
      await settle(tester);
      await tester.tap(find.byKey(Key('delete-speaker-${added.id}')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-delete-speaker-btn')));
      await settle(tester);
      expect(vm.speakers.any((s) => s.id == added.id), isFalse);
      expect(find.text('Đã xóa người tham gia PGS. Hà'), findsOneWidget);
    },
  );

  testWidgets(
    'self turns align right with Tôi label and preserve attribution after all speakers are deleted',
    (tester) async {
      final (vm, _) = await mount(
        tester,
        translator: FakeAppTranslator(
          translations: const {
            'Em sẽ kiểm tra lại suy hao chèn.': 'I will re-check the insertion loss.',
          },
        ),
      );
      final feedScrollable = find.descendant(
        of: find.byKey(const Key('turn-feed')),
        matching: find.byType(Scrollable),
      );
      Alignment alignmentOf(String turnId) {
        final row = find.byKey(ValueKey(turnId));
        final align = tester.widget<Align>(
          find.descendant(of: row, matching: find.byType(Align)).first,
        );
        return align.alignment as Alignment;
      }

      // Before deleting speakers: self turns use "Tôi" (not "Minh · Tôi") on right,
      // and other speakers show name + role on left.
      expect(find.text('Minh · Tôi'), findsNothing);
      expect(find.text('Tôi'), findsWidgets);
      expect(find.text('Prof. Smith · Giảng viên'), findsWidgets);
      expect(alignmentOf(vm.turns[0].id), Alignment.centerLeft);
      expect(alignmentOf(vm.turns[1].id), Alignment.centerRight);

      // Delete both Prof. Smith and Minh.
      await tester.runAsync(() async {
        for (final sp in List<Speaker>.from(vm.speakers)) {
          await vm.deleteSpeaker(sp.id);
        }
      });
      await settle(tester);
      expect(vm.speakers, isEmpty);

      await tester.scrollUntilVisible(
        find.byKey(ValueKey(vm.turns[0].id)),
        -240,
        scrollable: feedScrollable,
      );
      await settle(tester);

      // Deleted speakers' historical turns must keep side, name, role, avatar, and never show duplicate fallback.
      expect(find.text('Người nói · Người nói'), findsNothing);
      expect(find.text('Minh · Tôi'), findsNothing);
      expect(find.text('Prof. Smith · Giảng viên'), findsWidgets);
      expect(find.text('Tôi'), findsWidgets);
      expect(find.text('P'), findsWidgets);
      expect(alignmentOf(vm.turns[0].id), Alignment.centerLeft);
      expect(alignmentOf(vm.turns[1].id), Alignment.centerRight);

      // Replying to Prof. Smith after all speakers were deleted aligns right as "Tôi".
      await tester.tap(find.byKey(Key('reply-turn-${vm.turns[0].id}')));
      await settle(tester);
      expect(find.text('Trả lời #1 · Prof. Smith'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('reply-input')),
        'Em sẽ kiểm tra lại suy hao chèn.',
      );
      await tester.tap(find.byKey(const Key('send-reply')));
      await settle(tester);
      final replyTurn = vm.turns.last;
      await tester.scrollUntilVisible(
        find.byKey(ValueKey(replyTurn.id)),
        240,
        scrollable: feedScrollable,
      );
      await settle(tester);
      expect(alignmentOf(replyTurn.id), Alignment.centerRight);
      expect(find.text('Trả lời #1 · Prof. Smith · Giảng viên'), findsOneWidget);
    },
  );
  testWidgets(
    'startup splash shows translation icon then fades to main workspace',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = demoRepository();
      final settings = SettingsViewModel(
        MemoryConfigStore()..value = const AppConfig(),
      );
      await settings.load();
      final workspace = WorkspaceViewModel(repository);
      await workspace.refresh();
      addTearDown(() async {
        workspace.dispose();
        settings.dispose();
        await repository.dispose();
      });

      await tester.pumpWidget(
        VtransApp(
          settings: settings,
          workspace: workspace,
          splashDuration: const Duration(milliseconds: 650),
        ),
      );
      await tester.pump();

      final splashFinder = find.byKey(const Key('startup-splash'));
      expect(splashFinder, findsOneWidget);
      expect(
        find.descendant(
          of: splashFinder,
          matching: find.byWidgetPredicate(
            (w) => w is MorphIcon && w.icon == MorphIcons.languages,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: splashFinder,
          matching: find.text('Vi - En Translate'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 220));
      await settle(tester);

      expect(splashFinder, findsNothing);
      expect(find.byKey(const Key('navigation-rail')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('startup splash fits mobile 390px at 2.0x text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    final repository = demoRepository();
    final settings = SettingsViewModel(
      MemoryConfigStore()..value = const AppConfig(),
    );
    await settings.load();
    final workspace = WorkspaceViewModel(repository);
    await workspace.refresh();
    addTearDown(() async {
      workspace.dispose();
      settings.dispose();
      await repository.dispose();
    });

    await tester.pumpWidget(
      VtransApp(
        settings: settings,
        workspace: workspace,
        splashDuration: const Duration(milliseconds: 650),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('startup-splash')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 220));
    await settle(tester);

    expect(find.byKey(const Key('startup-splash')), findsNothing);
    expect(find.byKey(const Key('navigation-bar')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'mobile left-edge swipe goes back to conversation list; mid-screen swipe does not',
    (tester) async {
      await mount(tester, size: const Size(390, 844));
      await tester.tap(find.text('Tiến độ đồ án · Tầng thu RF'));
      await settle(tester);

      final swipeFinder = find.byKey(const Key('edge-swipe-back'));
      expect(swipeFinder, findsOneWidget);

      await tester.dragFrom(const Offset(180, 400), const Offset(150, 0));
      await settle(tester);
      expect(swipeFinder, findsOneWidget);

      await tester.dragFrom(const Offset(12, 400), const Offset(150, 0));
      await settle(tester);
      expect(swipeFinder, findsNothing);
      expect(find.text('Tạo hội thoại'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'settings connection card checks FastAPI /healthz and saves VTrans server URL',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final client = MockClient((request) async {
        expect(request.url.toString(), 'http://127.0.0.1:8000/healthz');
        return http.Response(
          jsonEncode({
            'ok': true,
            'vad': 'silero',
            'speaker_model': 'eres2net',
            'stt': ['whisper-large-v3', 'gemini-2.5-flash'],
            'llm': ['llama-3.3-70b-versatile', 'gemini-2.5-flash'],
            'eval_mode': false,
          }),
          200,
        );
      });
      final store = MemoryConfigStore()..value = AppConfig.environment();
      final settings = SettingsViewModel(store);
      await settings.load();
      addTearDown(settings.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: appTheme(Brightness.light),
          home: Scaffold(
            body: SettingsScreen(model: settings, httpClient: client),
          ),
        ),
      );
      await settle(tester);

      await tester.ensureVisible(find.byKey(const Key('api-url')));
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('api-url')),
        'http://127.0.0.1:8000/',
      );
      await tester.ensureVisible(find.byKey(const Key('settings-check-health')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('settings-check-health')));
      await settle(tester);

      expect(find.byKey(const Key('health-status-text')), findsOneWidget);
      expect(find.textContaining('Máy chủ phản hồi'), findsOneWidget);
      expect(find.textContaining('whisper-large-v3'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('save-config')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('save-config')));
      await settle(tester);

      expect(settings.config.apiUrl, 'http://127.0.0.1:8000');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'app lifecycle resumed refreshes signed-in live workspace automatically',
    (tester) async {
      var sessionsCalls = 0;
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/auth/v1/token') {
          return jsonResponse({
            'access_token': 'sb-jwt',
            'user': {'id': 'user-1'},
          });
        }
        if (path == '/rest/v1/sessions') {
          sessionsCalls++;
          return jsonResponse(const []);
        }
        return jsonResponse(const []);
      });
      final gateway = SupabaseGateway(
        supabaseUrl: AppConfig.defaultSupabaseUrl,
        publishableKey: AppConfig.defaultPublishableKey,
        client: client,
      );
      await gateway.signIn('user@example.com', 'password123');

      final store = MemoryConfigStore()
        ..value = AppConfig.environment().copyWith(demo: false);
      final settings = SettingsViewModel(store);
      await settings.load();
      final repo = demoRepository();
      final coordinator = AppSessionCoordinator(
        settings: settings,
        workspace: WorkspaceViewModel(repo),
        demoRepository: repo,
        httpClient: client,
      );
      final liveRepo = LiveWorkspaceRepository(gateway: gateway);
      await coordinator.workspace.useRepository(liveRepo);
      addTearDown(() async {
        await coordinator.dispose();
        await liveRepo.dispose();
        await gateway.dispose();
        await repo.dispose();
        coordinator.workspace.dispose();
        settings.dispose();
      });

      final fakeAuth = _SignedInAuthStub('user-1');
      await tester.pumpWidget(
        VtransApp(
          settings: settings,
          workspace: coordinator.workspace,
          auth: fakeAuth,
        ),
      );
      await settle(tester);

      final beforeResume = sessionsCalls;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);

      expect(sessionsCalls, greaterThan(beforeResume));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'sign-in screen shows Google and GitHub OAuth buttons, handles disabled provider, and fits mobile 2.0x',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final settings = SettingsViewModel(
        MemoryConfigStore()..value = AppConfig.environment(),
      );
      await settings.load();
      addTearDown(settings.dispose);

      final auth = _RecordingOAuthStub(
        disabledProviders: const {OAuthProvider.google},
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: appTheme(Brightness.light),
          home: SignInScreen(settings: settings, auth: auth),
        ),
      );
      await settle(tester);

      expect(find.byKey(const Key('sign-in-google')), findsOneWidget);
      expect(find.byKey(const Key('sign-in-github')), findsOneWidget);
      expect(find.text('Tiếp tục với Google'), findsOneWidget);
      expect(find.text('Tiếp tục với GitHub'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byKey(const Key('sign-in-google')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('sign-in-google')));
      await settle(tester);

      expect(auth.calledProviders, [OAuthProvider.google]);
      expect(
        find.text('Đăng nhập bằng Google chưa được bật trên máy chủ xác thực.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const Key('sign-in-github')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('sign-in-github')));
      await settle(tester);

      expect(auth.calledProviders, [OAuthProvider.google, OAuthProvider.github]);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('changing my speaker moves existing turns to the right', (tester) async {
    final (vm, _) = await mount(tester);
    final teacher = vm.speaker(vm.turns.first.speakerId)!;
    final student = vm.speaker(vm.turns[1].speakerId)!;
    final account = SpeakerIdentity(accountId: teacher.owner, speakerId: teacher.id);
    expect(account.matches(teacher), isTrue);
    expect(account.matches(student), isFalse);
    expect(SpeakerIdentity(accountId: student.owner, speakerId: null).matches(student), isFalse);
    expect(SpeakerIdentity(accountId: 'other', speakerId: teacher.id).matches(teacher), isFalse);
    await tester.tap(find.byKey(const Key('nav-2')));
    await settle(tester);
    final select = find.byKey(Key('my-speaker-${teacher.id}'));
    await tester.ensureVisible(select);
    await settle(tester);
    await tester.tap(select);
    await settle(tester);
    expect(vm.identity.speakerId, teacher.id);
    await tester.tap(find.byKey(const Key('nav-0')));
    await settle(tester);
    AlignmentGeometry side(Turn turn) => tester.widget<Align>(
      find.descendant(of: find.byKey(ValueKey(turn.id)), matching: find.byType(Align)).first,
    ).alignment;
    expect(side(vm.turns.first), Alignment.centerRight);
    expect(side(vm.turns[1]), Alignment.centerLeft);
  });

  testWidgets('cancel a Vietnamese sample without saving', (tester) async {
    final recorder = _FakeAppAudioRecorder();
    final (vm, _) = await mount(tester, size: const Size(360, 740), recorder: recorder);
    final speaker = vm.speakers.firstWhere((s) => s.lang == 'vi');
    await tester.tap(find.byKey(const Key('nav-2')));
    await settle(tester);
    final button = find.byKey(Key('enroll-mic-${speaker.id}'));
    await tester.ensureVisible(button);
    await settle(tester);
    await tester.tap(button);
    await settle(tester);
    expect(find.textContaining('Sáng nay, tôi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice-sample-action')));
    await tester.pump(const Duration(seconds: 4));
    expect(recorder.recording, isTrue);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextButton)));
    await settle(tester);
    expect(recorder.recording, isFalse);
    expect(vm.speaker(speaker.id)!.enrollSeconds, speaker.enrollSeconds);
  });

  testWidgets(
    'devices tab records mic voice sample directly to enroll speaker',
    (tester) async {
      final fakeRecorder = _FakeAppAudioRecorder();
      final (vm, _) = await mount(
        tester,
        size: const Size(390, 844),
        recorder: fakeRecorder,
      );
      await tester.tap(find.byKey(const Key('nav-2')));
      await settle(tester);

      final speaker = vm.speakers.first;
      final beforeSeconds = speaker.enrollSeconds;
      final enrollBtn = find.byKey(Key('enroll-mic-${speaker.id}'));
      await tester.ensureVisible(enrollBtn);
      await settle(tester);
      expect(enrollBtn, findsOneWidget);

      await tester.tap(enrollBtn);
      await settle(tester);
      expect(fakeRecorder.recording, isFalse);
      expect(find.byKey(const Key('voice-passage')),findsOneWidget);
      final action = find.byKey(const Key('voice-sample-action'));
      await tester.tap(action);
      await settle(tester);
      expect(fakeRecorder.recording, isTrue);
      expect(find.byKey(const Key('voice-passage')),findsOneWidget);
      expect(find.textContaining('Dừng & lưu mẫu'), findsOneWidget);

      await tester.tap(action);
      await settle(tester);
      expect(fakeRecorder.recording, isFalse);

      final updated = vm.speakers.firstWhere((s) => s.id == speaker.id);
      expect(updated.enrollSeconds, greaterThan(beforeSeconds));
      expect(
        find.textContaining('Đã lưu mẫu giọng cho ${speaker.name}'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

final class _SignedInAuthStub implements AuthRepository {
  _SignedInAuthStub(this.userId);

  @override
  final String? userId;

  @override
  Stream<String?> get userChanges => const Stream<String?>.empty();

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<bool> signUp(String email, String password) async => true;

  @override
  Future<void> signInWithOAuth(OAuthProvider provider) async {}

  @override
  Future<void> signOut() async {}
}

final class _RecordingOAuthStub implements AuthRepository {
  _RecordingOAuthStub({this.disabledProviders = const {}});

  final Set<OAuthProvider> disabledProviders;
  final List<OAuthProvider> calledProviders = [];

  @override
  String? get userId => null;

  @override
  Stream<String?> get userChanges => const Stream<String?>.empty();

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<bool> signUp(String email, String password) async => true;

  @override
  Future<void> signInWithOAuth(OAuthProvider provider) async {
    calledProviders.add(provider);
    if (disabledProviders.contains(provider)) {
      throw const VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: 400,
        detail: 'provider_disabled',
      );
    }
  }

  @override
  Future<void> signOut() async {}
}

final class _FakeAppAudioRecorder implements AppAudioRecorder {
  _FakeAppAudioRecorder({
    this.transcript = 'Em kiểm tra mạch bộ lọc thông dải mới.',
  });

  final String? transcript;
  bool recording = false;
  String lastLanguageCode = 'vi';

  @override
  bool get isSupported => true;

  @override
  bool get isRecording => recording;

  @override
  Future<void> start({
    String languageCode = 'vi',
    void Function(String transcript)? onTranscript,
  }) async {
    recording = true;
    lastLanguageCode = languageCode;
    final text = transcript;
    if (text != null && text.isNotEmpty) {
      onTranscript?.call(text);
    }
  }

  @override
  Future<RecordedClip> stop() async {
    recording = false;
    return RecordedClip(
      wavBytes: WavCodec.createToneWav(seconds: 1.2),
      durationSeconds: 1.2,
      transcript: transcript,
      sourceLang: lastLanguageCode,
      speechRecognitionAvailable: true,
    );
  }

  @override
  Future<void> cancel() async {
    recording = false;
  }

  @override
  Future<void> dispose() async {}
}

final class _FakeAppAudioPlayer implements AppAudioPlayer {
  int playedByteCalls = 0;
  int seekCalls = 0;
  int stopCalls = 0;
  double lastInitialFraction = 0.0;

  @override
  Future<void> playBytes(
    Uint8List wavBytes, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  }) async {
    playedByteCalls++;
    lastInitialFraction = initialFraction;
    onProgress?.call(initialFraction > 0 ? initialFraction : 0.5);
  }

  @override
  Future<void> playUri(
    Uri uri, {
    double initialFraction = 0.0,
    VoidCallback? onEnded,
    void Function(double progress)? onProgress,
  }) async {
    lastInitialFraction = initialFraction;
  }

  @override
  Future<void> seek(double fraction) async {
    seekCalls++;
    lastInitialFraction = fraction;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {}
}
