import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/demo_repository.dart';
import 'data/repositories/live_workspace_repository.dart';
import 'data/services/app_audio_player.dart';
import 'data/services/app_audio_recorder.dart';
import 'data/services/config_service.dart';
import 'data/services/oauth_launcher.dart';
import 'data/services/realtime_socket.dart';
import 'data/services/supabase_gateway.dart';
import 'data/services/vtrans_api_client.dart';
import 'domain/models/app_config.dart';
import 'ui/core/l10n.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/widgets/state_view.dart';
import 'ui/features/live_session/workspace_view_model.dart';
import 'ui/features/settings/settings_view_model.dart';

abstract interface class AuthSessionStore {
  Future<String?> loadRefreshToken();
  Future<void> saveRefreshToken(String token);
  Future<void> clear();
}

final class SharedPrefsAuthSessionStore implements AuthSessionStore {
  SharedPrefsAuthSessionStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const key = 'vtrans.auth_refresh.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> loadRefreshToken() => _preferences.getString(key);

  @override
  Future<void> saveRefreshToken(String token) =>
      _preferences.setString(key, token);

  @override
  Future<void> clear() => _preferences.remove(key);
}

final class AppSessionCoordinator implements AuthRepository {
  AppSessionCoordinator({
    required this.settings,
    required this.workspace,
    required this.demoRepository,
    this.authStore,
    this.httpClient,
    this.realtimeConnector,
    this.oauthLauncher,
    this.pendingOAuthConsumer,
  }) {
    settings.addListener(_onSettingsChanged);
  }

  final SettingsViewModel settings;
  final WorkspaceViewModel workspace;
  final DemoRepository demoRepository;
  final AuthSessionStore? authStore;
  final http.Client? httpClient;
  final RealtimeSocketConnector? realtimeConnector;
  final Future<OAuthCallbackPayload?> Function(
    Uri Function(Uri redirectTo) buildAuthorizeUri,
  )?
  oauthLauncher;
  final OAuthCallbackPayload? Function()? pendingOAuthConsumer;
  final _userChanges = StreamController<String?>.broadcast();
  String? lastOAuthError;

  SupabaseGateway? _gateway;
  LiveWorkspaceRepository? _liveRepository;
  String _activeApiUrl = '';

  @override
  String? get userId => _gateway?.userId;

  @override
  Stream<String?> get userChanges => _userChanges.stream;

  void _onSettingsChanged() {
    if (settings.config.demo && workspace.repository != demoRepository) {
      unawaited(_switchToDemo());
    } else if (!settings.config.demo) {
      if (_gateway != null && settings.config.apiUrl != _activeApiUrl) {
        unawaited(_activateGateway(_gateway!, settings.config));
      } else if (_gateway == null) {
        unawaited(restoreSessionIfAvailable());
      }
    }
  }

  Future<void> _switchToDemo() async {
    final oldLive = _liveRepository;
    final oldGateway = _gateway;
    _liveRepository = null;
    _gateway = null;
    _activeApiUrl = '';
    try {
      await authStore?.clear();
    } on Object {
      // Ignore storage errors while clearing local session token.
    }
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

  @override
  Future<void> signInWithOAuth(OAuthProvider provider) async {
    lastOAuthError = null;
    final cfg = _resolvedSupabaseConfig();
    final nextGateway = SupabaseGateway(
      supabaseUrl: cfg.supabaseUrl,
      publishableKey: cfg.publishableKey,
      client: httpClient,
      realtimeConnector: realtimeConnector,
    );
    final enabled = await nextGateway.isOAuthProviderEnabled(provider);
    if (enabled == false) {
      await nextGateway.dispose();
      throw const VtransApiException(
        VtransErrorCode.requestFailed,
        statusCode: 400,
        detail: 'provider_disabled',
      );
    }
    final OAuthCallbackPayload? payload;
    try {
      final launcher = oauthLauncher ?? launchOAuthFlow;
      payload = await launcher(
        (redirectTo) => nextGateway.buildOAuthAuthorizeUri(
          provider,
          redirectTo: redirectTo,
        ),
      );
    } on Object {
      await nextGateway.dispose();
      rethrow;
    }
    if (payload == null) {
      await nextGateway.dispose();
      return;
    }
    if (payload.hasError) {
      await nextGateway.dispose();
      throw VtransApiException(
        VtransErrorCode.sessionExpired,
        statusCode: 400,
        detail: payload.errorDescription ?? payload.error,
      );
    }
    final ok = await nextGateway.completeOAuthSession(
      accessToken: payload.accessToken ?? '',
      refreshToken: payload.refreshToken,
    );
    if (!ok) {
      await nextGateway.dispose();
      throw const VtransApiException(
        VtransErrorCode.sessionExpired,
        statusCode: 401,
      );
    }
    await _activateGateway(nextGateway, cfg);
  }

  Future<bool> completePendingOAuthIfAvailable() async {
    final payload = pendingOAuthConsumer?.call();
    if (payload == null) return false;
    if (payload.hasError) {
      lastOAuthError = payload.errorDescription ?? payload.error;
      return false;
    }
    if (!payload.hasSession) return false;
    final cfg = _resolvedSupabaseConfig();
    final nextGateway = SupabaseGateway(
      supabaseUrl: cfg.supabaseUrl,
      publishableKey: cfg.publishableKey,
      client: httpClient,
      realtimeConnector: realtimeConnector,
    );
    final ok = await nextGateway.completeOAuthSession(
      accessToken: payload.accessToken ?? '',
      refreshToken: payload.refreshToken,
    );
    if (!ok) {
      await nextGateway.dispose();
      lastOAuthError = 'oauth_session_invalid';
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
    _activeApiUrl = cfg.apiUrl;
    if (cfg.demo) {
      await settings.save(cfg.copyWith(demo: false));
    }
    final refreshToken = nextGateway.refreshToken;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await authStore?.saveRefreshToken(refreshToken);
      } on Object {
        // Ignore storage errors while keeping active in-memory session.
      }
    }
    _userChanges.add(nextGateway.userId);
    await workspace.useRepository(nextLive);
    await prevLive?.dispose();
    await prevGateway?.dispose();
  }

  Future<bool> restoreSessionIfAvailable() async {
    final store = authStore;
    if (store == null) return false;
    final cfg = settings.config;
    if (cfg.demo || !cfg.supabaseReady) return false;
    String? token;
    try {
      token = await store.loadRefreshToken();
    } on Object {
      return false;
    }
    final clean = token?.trim();
    if (clean == null || clean.isEmpty) return false;
    final nextGateway = SupabaseGateway(
      supabaseUrl: cfg.supabaseUrl,
      publishableKey: cfg.publishableKey,
      client: httpClient,
      realtimeConnector: realtimeConnector,
    );
    final restored = await nextGateway.restoreSession(refreshToken: clean);
    if (!restored) {
      await nextGateway.dispose();
      try {
        await store.clear();
      } on Object {
        // Ignore storage errors while clearing stale session token.
      }
      return false;
    }
    await _activateGateway(nextGateway, cfg);
    return true;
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
    final coordinator = AppSessionCoordinator(
      settings: settings,
      workspace: workspace,
      demoRepository: repository,
      authStore: SharedPrefsAuthSessionStore(),
      realtimeConnector: connectRealtimeSocket,
      oauthLauncher: launchOAuthFlow,
      pendingOAuthConsumer: consumePendingOAuthCallback,
    );
    final completedOAuth = await coordinator.completePendingOAuthIfAvailable();
    final restoredLive =
        completedOAuth || await coordinator.restoreSessionIfAvailable();
    if (!restoredLive) {
      await workspace.refresh();
    }
    runApp(
      VtransApp(
        settings: settings,
        workspace: workspace,
        auth: coordinator,
        recorder: createAppAudioRecorder(),
        audioPlayer: createAppAudioPlayer(),
        splashDuration: kIsWeb
            ? Duration.zero
            : const Duration(milliseconds: 650),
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
