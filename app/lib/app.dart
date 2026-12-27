import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/repositories/auth_repository.dart';
import 'data/services/app_audio_player.dart';
import 'data/services/app_audio_recorder.dart';
import 'l10n/app_localizations.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/widgets/adaptive_scaffold.dart';
import 'ui/core/widgets/startup_splash_screen.dart';
import 'ui/features/audio_file/audio_file_screen.dart';
import 'ui/features/auth/sign_in_screen.dart';
import 'ui/features/home/home_workspace_screen.dart';
import 'ui/features/live_session/workspace_view_model.dart';
import 'ui/features/search_glossary/search_screen.dart';
import 'ui/features/sessions_devices/sessions_devices_screen.dart';
import 'ui/features/settings/settings_screen.dart';
import 'ui/features/settings/settings_view_model.dart';

class VtransApp extends StatefulWidget {
  const VtransApp({
    super.key,
    required this.settings,
    required this.workspace,
    this.auth,
    this.onSignedIn,
    this.pickWav,
    this.onPlayAudio,
    this.recorder,
    this.audioPlayer,
    this.splashDuration = Duration.zero,
  });
  final SettingsViewModel settings;
  final WorkspaceViewModel workspace;
  final AuthRepository? auth;
  final Future<void> Function()? onSignedIn;
  final Future<List<int>?> Function()? pickWav;
  final Future<void> Function(Uri uri)? onPlayAudio;
  final AppAudioRecorder? recorder;
  final AppAudioPlayer? audioPlayer;
  final Duration splashDuration;
  @override
  State<VtransApp> createState() => _VtransAppState();
}

class _VtransAppState extends State<VtransApp> with WidgetsBindingObserver {
  StreamSubscription<String?>? _authSub;
  bool _disableAnimations = false;
  bool _showSplash = false;
  bool _fadingSplash = false;
  Timer? _splashTimer;
  Timer? _fadeTimer;
  late final GoRouter _router = GoRouter(
    initialLocation: '/live',
    refreshListenable: widget.settings,
    redirect: (context, state) {
      final live = !widget.settings.config.demo;
      final signedIn = widget.auth?.userId != null;
      if (live && !signedIn && state.uri.path != '/signin') return '/signin';
      if (live && signedIn && state.uri.path == '/signin') return '/live';
      return null;
    },
    routes: [
      GoRoute(
        path: '/signin',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: SignInScreen(
            settings: widget.settings,
            auth: widget.auth,
            workspace: widget.workspace,
            onSignedIn: widget.onSignedIn,
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            AdaptiveScaffold(shell: shell, settings: widget.settings),
        branches: [
          _branch(
            '/live',
            HomeWorkspaceScreen(
              model: widget.workspace,
              pickWav: widget.pickWav,
              onPlayAudio: widget.onPlayAudio,
              recorder: widget.recorder,
              audioPlayer: widget.audioPlayer,
            ),
          ),
          _branch(
            '/audio',
            AudioFileScreen(
              model: widget.workspace,
              settings: widget.settings,
            ),
          ),
          _branch(
            '/devices',
            DevicesSpeakersScreen(
              model: widget.workspace,
              pickWav: widget.pickWav,
              recorder: widget.recorder,
            ),
          ),
          _branch('/search', SearchScreen(model: widget.workspace)),
          _branch(
            '/settings',
            SettingsScreen(model: widget.settings, auth: widget.auth),
          ),
        ],
      ),
    ],
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _disableAnimations =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (widget.splashDuration > Duration.zero) {
      _showSplash = true;
      _splashTimer = Timer(widget.splashDuration, () {
        if (!mounted) return;
        if (_disableAnimations) {
          setState(() => _showSplash = false);
        } else {
          setState(() => _fadingSplash = true);
          _fadeTimer = Timer(const Duration(milliseconds: 180), () {
            if (mounted) setState(() => _showSplash = false);
          });
        }
      });
    }
    _authSub = widget.auth?.userChanges.listen((_) {
      if (mounted) _router.refresh();
    });
  }

  @override
  void didChangeAccessibilityFeatures() {
    final next =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (next != _disableAnimations && mounted) {
      setState(() => _disableAnimations = next);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !widget.settings.config.demo &&
        widget.auth?.userId != null &&
        !widget.workspace.loading) {
      unawaited(widget.workspace.refresh());
    }
  }

  StatefulShellBranch _branch(String path, Widget screen) =>
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: path,
            pageBuilder: (context, state) =>
                NoTransitionPage<void>(key: state.pageKey, child: screen),
          ),
        ],
      );
  @override
  void dispose() {
    _splashTimer?.cancel();
    _fadeTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_authSub?.cancel());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.settings,
    builder: (context, _) => MaterialApp.router(
      title: 'Vi - En Translate',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      locale: Locale(widget.settings.config.locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: switch (widget.settings.config.theme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      themeAnimationDuration: _disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 180),
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        if (!_showSplash) return content;
        return Stack(
          children: [
            content,
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _fadingSplash,
                child: AnimatedOpacity(
                  opacity: _fadingSplash ? 0.0 : 1.0,
                  duration: _disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: const StartupSplashScreen(key: Key('startup-splash')),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
