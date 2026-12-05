import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'app.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/demo_repository.dart';
import 'data/repositories/live_workspace_repository.dart';
import 'data/services/app_audio_player.dart';
import 'data/services/app_audio_recorder.dart';
import 'data/services/config_service.dart';
import 'data/services/supabase_gateway.dart';
import 'data/services/vtrans_api_client.dart';
import 'domain/models/app_config.dart';
import 'ui/core/l10n.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/widgets/state_view.dart';
import 'ui/features/live_session/workspace_view_model.dart';
import 'ui/features/settings/settings_view_model.dart';

final class AppSessionCoordinator implements AuthRepository {
  AppSessionCoordinator({
    required this.settings,
    required this.workspace,
    required this.demoRepository,
    this.httpClient,
    this.realtimeConnector,
  }) {
    settings.addListener(_onSettingsChanged);
  }

  final SettingsViewModel settings;
  final WorkspaceViewModel workspace;
  final DemoRepository demoRepository;
  final http.Client? httpClient;
  final RealtimeSocketConnector? realtimeConnector;
  final _userChanges = StreamController<String?>.broadcast();

  SupabaseGateway? _gateway;
  LiveWorkspaceRepository? _liveRepository;

  @override
  String? get userId => _gateway?.userId;

  @override
  Stream<String?> get userChanges => _userChanges.stream;

  void _onSettingsChanged() {
    if (settings.config.demo && workspace.repository != demoRepository) {
      unawaited(_switchToDemo());
    }
  }

  Future<void> _switchToDemo() async {
    final oldLive = _liveRepository;
    final oldGateway = _gateway;
    _liveRepository = null;
    _gateway = null;
    _userChanges.add(null);
    await workspace.useRepository(demoRepository);
    await oldLive?.dispose();
    await oldGateway?.dispose();
  }

  @override
  Future<void> signIn(String email, String password) async {
    final cfg = _resolvedSupabaseConfig();
    final nextGateway = SupabaseGateway(
      supabaseUrl: cfg.supabaseUrl,
      publishableKey: cfg.publishableKey,
      client: httpClient,
      realtimeConnector: realtimeConnector,
    );
    try {
      await nextGateway.signIn(email, password);
    } on Object {
      await nextGateway.dispose();
      rethrow;
    }
    await _activateGateway(nextGateway, cfg);
  }

  @override
  Future<bool> signUp(String email, String password) async {
    final cfg = _resolvedSupabaseConfig();
    final nextGateway = SupabaseGateway(
      supabaseUrl: cfg.supabaseUrl,
      publishableKey: cfg.publishableKey,
      client: httpClient,
      realtimeConnector: realtimeConnector,
    );
    final bool signedIn;
    try {
      signedIn = await nextGateway.signUp(email, password);
    } on Object {
      await nextGateway.dispose();
      rethrow;
    }
    if (!signedIn) {
      await nextGateway.dispose();
      return false;
    }
    await _activateGateway(nextGateway, cfg);
    return true;
  }

  AppConfig _resolvedSupabaseConfig() {
    final cfg = settings.config;
    if (!cfg.supabaseReady) {
      throw const VtransApiException(
        VtransErrorCode.sessionExpired,
        statusCode: 400,
      );
    }
    return cfg;
  }

  Future<void> _activateGateway(
    SupabaseGateway nextGateway,
    AppConfig cfg,
  ) async {
    final nextApi = cfg.apiReady
        ? VtransApiClient(
            baseUrl: cfg.apiUrl,
            accessToken: () => nextGateway.accessToken,
            client: httpClient,
          )
        : null;
    final nextLive = LiveWorkspaceRepository(
      gateway: nextGateway,
      api: nextApi,
    );
    final prevLive = _liveRepository;
    final prevGateway = _gateway;
    _gateway = nextGateway;
    _liveRepository = nextLive;
    if (cfg.demo) {
      await settings.save(cfg.copyWith(demo: false));
    }
    _userChanges.add(nextGateway.userId);
    await workspace.useRepository(nextLive);
    await prevLive?.dispose();
    await prevGateway?.dispose();
  }

  @override
  Future<void> signOut() async {
    final currentGateway = _gateway;
    await currentGateway?.signOut();
    await _switchToDemo();
  }

  Future<void> dispose() async {
    settings.removeListener(_onSettingsChanged);
    await _liveRepository?.dispose();
    await _gateway?.dispose();
    await _userChanges.close();
  }
}

/// Prepare local data before attaching the focus/navigation tree. Replacing a
/// temporary MaterialApp during browser accessibility activation can leave a
/// detached focus geometry in Flutter's view-focus traversal.
Future<void> launchApp() async {
  try {
    final settings = SettingsViewModel(ConfigService());
    await settings.load();
    final repository = await DemoRepository.load();
    final workspace = WorkspaceViewModel(repository);
    await workspace.refresh();
    final coordinator = AppSessionCoordinator(
      settings: settings,
      workspace: workspace,
      demoRepository: repository,
    );
    runApp(
      VtransApp(
        settings: settings,
        workspace: workspace,
        auth: coordinator,
        recorder: createAppAudioRecorder(),
        audioPlayer: createAppAudioPlayer(),
      ),
    );
  } on Object {
    runApp(
      MaterialApp(
        theme: appTheme(Brightness.light),
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: StateView(title: context.l.loadError, onRetry: launchApp),
          ),
        ),
      ),
    );
  }
}
