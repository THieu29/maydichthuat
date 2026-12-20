import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/vtrans_api_client.dart';
import '../../../domain/models/app_config.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/morph_icon.dart';
import 'settings_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.model,
    this.auth,
    this.httpClient,
  });

  final SettingsViewModel model;
  final AuthRepository? auth;
  final http.Client? httpClient;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _apiUrl;
  late final TextEditingController _supabaseUrl;
  late final TextEditingController _publicKey;
  late bool _demo;
  AppConfig? _lastConfig;
  bool _checkingHealth = false;
  bool? _healthOk;
  String? _healthDetail;

  @override
  void initState() {
    super.initState();
    final cfg = widget.model.config;
    _apiUrl = TextEditingController(text: cfg.apiUrl);
    _supabaseUrl = TextEditingController(text: cfg.supabaseUrl);
    _publicKey = TextEditingController(text: cfg.publishableKey);
    _demo = cfg.demo;
    _lastConfig = cfg;
    widget.model.addListener(_syncFromModel);
  }

  @override
  void didUpdateWidget(SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model != widget.model) {
      oldWidget.model.removeListener(_syncFromModel);
      widget.model.addListener(_syncFromModel);
      _syncFromModel();
    }
  }

  @override
  void dispose() {
    widget.model.removeListener(_syncFromModel);
    _apiUrl.dispose();
    _supabaseUrl.dispose();
    _publicKey.dispose();
    super.dispose();
  }

  void _syncFromModel() {
    final cfg = widget.model.config;
    if (_lastConfig == cfg) return;
    _lastConfig = cfg;
    if (_apiUrl.text != cfg.apiUrl) _apiUrl.text = cfg.apiUrl;
    if (_supabaseUrl.text != cfg.supabaseUrl) {
      _supabaseUrl.text = cfg.supabaseUrl;
    }
    if (_publicKey.text != cfg.publishableKey) {
      _publicKey.text = cfg.publishableKey;
    }
    if (_demo != cfg.demo && mounted) {
      setState(() => _demo = cfg.demo);
    }
  }

  Future<bool> _saveConnection({bool? demoOverride}) async {
    if (!_form.currentState!.validate()) return false;
    final nextDemo = demoOverride ?? _demo;
    final next = widget.model.config.copyWith(
      demo: nextDemo,
      apiUrl: _apiUrl.text.trim().replaceAll(RegExp(r'/+$'), ''),
      supabaseUrl: _supabaseUrl.text.trim().replaceAll(RegExp(r'/+$'), ''),
      publishableKey: _publicKey.text.trim(),
    );
    final saved = await widget.model.save(next);
    if (!mounted) return saved;
    if (saved) {
      setState(() => _demo = nextDemo);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              nextDemo ? context.l.demoMode : context.l.liveBanner,
            ),
          ),
        );
    } else {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.l.saveError)));
    }
    return saved;
  }

  Future<void> _toggleDemo(bool value) async {
    if (!value) {
      if (_supabaseUrl.text.trim().isEmpty) {
        _supabaseUrl.text = AppConfig.defaultSupabaseUrl;
      }
      if (_publicKey.text.trim().isEmpty) {
        _publicKey.text = AppConfig.defaultPublishableKey;
      }
    }
    setState(() => _demo = value);
    await _saveConnection(demoOverride: value);
  }

  Future<void> _checkServerHealth() async {
    final raw = _apiUrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    if (raw.isEmpty || AppConfig.validateEndpointUrl(raw) != null) {
      setState(() {
        _healthOk = false;
        _healthDetail = context.l.invalidUrl;
      });
      return;
    }
    setState(() {
      _checkingHealth = true;
      _healthOk = null;
      _healthDetail = null;
    });
    try {
      final client = VtransApiClient(
        baseUrl: raw,
        accessToken: () => null,
        client: widget.httpClient,
      );
      final status = await client.healthz();
      if (!mounted) return;
      final models = [
        if (status.stt.isNotEmpty) 'STT: ${status.stt.join(", ")}',
        if (status.llm.isNotEmpty) 'LLM: ${status.llm.join(", ")}',
      ].join(' · ');
      setState(() {
        _healthOk = status.ok;
        _healthDetail = status.ok
            ? (models.isEmpty
                  ? context.l.healthy
                  : '${context.l.healthy} · $models')
            : context.l.requestFailed;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _healthOk = false;
        _healthDetail = context.apiErrorMessage(error);
      });
    } finally {
      if (mounted) setState(() => _checkingHealth = false);
    }
  }

  Future<void> _saveAndSignIn() async {
    if (_supabaseUrl.text.trim().isEmpty) {
      _supabaseUrl.text = AppConfig.defaultSupabaseUrl;
    }
    if (_publicKey.text.trim().isEmpty) {
      _publicKey.text = AppConfig.defaultPublishableKey;
    }
    setState(() => _demo = false);
    final saved = await _saveConnection(demoOverride: false);
    if (saved && mounted) {
      GoRouter.maybeOf(context)?.go('/signin');
    }
  }

  Future<void> _signOut() async {
    final auth = widget.auth;
    if (auth == null) return;
    await auth.signOut();
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(context.l.signOut)));
    }
  }

  Widget _statusPill(BuildContext context) {
    final theme = Theme.of(context);
    final cfg = widget.model.config;
    final signedIn = widget.auth?.userId != null;
    final String label;
    final Color bg;
    final Color fg;
    if (cfg.demo) {
      label = context.l.demoMode;
      bg = context.colors.demoBackground;
      fg = context.colors.demoInk;
    } else if (signedIn && cfg.apiReady) {
      label = context.l.liveBanner;
      bg = context.colors.accentEmeraldBg;
      fg = context.colors.accentEmeraldFg;
    } else {
      label = signedIn ? 'Supabase' : context.l.signIn;
      bg = context.colors.badgeBg;
      fg = context.colors.badgeFg;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.auth;
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.model,
        if (auth != null) _StreamListenable(auth.userChanges),
      ]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final signedIn = auth?.userId != null;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    context.l.settings,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                GlassSurface(
                  strong: true,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          context.l.appearance,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DropdownButtonFormField<String>(
                        key: ValueKey('theme-${widget.model.config.theme}'),
                        initialValue: widget.model.config.theme,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.l.appearance,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'system',
                            child: Text(context.l.systemTheme),
                          ),
                          DropdownMenuItem(
                            value: 'light',
                            child: Text(context.l.lightTheme),
                          ),
                          DropdownMenuItem(
                            value: 'dark',
                            child: Text(context.l.darkTheme),
                          ),
                        ],
                        onChanged: widget.model.busy
                            ? null
                            : (value) => widget.model.save(
                                widget.model.config.copyWith(theme: value),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DropdownButtonFormField<String>(
                        key: ValueKey('locale-${widget.model.config.locale}'),
                        initialValue: widget.model.config.locale,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.l.language,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'vi',
                            child: Text('Tiếng Việt'),
                          ),
                          DropdownMenuItem(value: 'en', child: Text('English')),
                        ],
                        onChanged: widget.model.busy
                            ? null
                            : (value) => widget.model.save(
                                widget.model.config.copyWith(locale: value),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                GlassSurface(
                  key: const Key('connection-card'),
                  strong: true,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                context.l.connection,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            _statusPill(context),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SwitchListTile.adaptive(
                          key: const Key('demo-mode-switch'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(context.l.demoMode),
                          subtitle: Text(context.l.demoNote),
                          value: _demo,
                          onChanged: widget.model.busy ? null : _toggleDemo,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          key: const Key('api-url'),
                          controller: _apiUrl,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: context.l.apiUrl,
                            hintText: 'https://... / http://127.0.0.1:8000',
                          ),
                          validator: (value) {
                            final v = (value ?? '').trim();
                            if (v.isEmpty) return null;
                            return AppConfig.validateEndpointUrl(v) != null
                                ? context.l.invalidUrl
                                : null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          key: const Key('supabase-url'),
                          controller: _supabaseUrl,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: context.l.supabaseUrl,
                          ),
                          validator: (value) {
                            final v = (value ?? '').trim();
                            if (v.isEmpty && _demo) return null;
                            return AppConfig.validateEndpointUrl(v) != null
                                ? context.l.invalidUrl
                                : null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          key: const Key('public-key'),
                          controller: _publicKey,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: context.l.publicKey,
                          ),
                          validator: (value) {
                            final v = (value ?? '').trim();
                            if (v.isEmpty && _demo) return null;
                            return AppConfig.isPublicKey(v)
                                ? null
                                : context.l.invalidKey;
                          },
                        ),
                        if (_healthDetail != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: Row(
                              children: [
                                MorphIcon(
                                  icon: (_healthOk ?? false)
                                      ? MorphIcons.checkCircle
                                      : MorphIcons.alert,
                                  size: 18,
                                  color: (_healthOk ?? false)
                                      ? context.colors.ok
                                      : theme.colorScheme.error,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    _healthDetail!,
                                    key: const Key('health-status-text'),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: (_healthOk ?? false)
                                          ? context.colors.ok
                                          : theme.colorScheme.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            FilledButton.icon(
                              key: const Key('save-config'),
                              onPressed: widget.model.busy
                                  ? null
                                  : () => _saveConnection(),
                              icon: const MorphIcon(
                                icon: MorphIcons.check,
                                size: 18,
                              ),
                              label: Text(context.l.save),
                            ),
                            OutlinedButton.icon(
                              key: const Key('settings-check-health'),
                              onPressed: _checkingHealth
                                  ? null
                                  : _checkServerHealth,
                              icon: MorphIcon(
                                icon: _checkingHealth
                                    ? MorphIcons.clock
                                    : MorphIcons.activity,
                                size: 18,
                              ),
                              label: Text(context.l.health),
                            ),
                            if (!signedIn)
                              OutlinedButton.icon(
                                key: const Key('settings-sign-in'),
                                onPressed: widget.model.busy
                                    ? null
                                    : _saveAndSignIn,
                                icon: const MorphIcon(
                                  icon: MorphIcons.send,
                                  size: 18,
                                ),
                                label: Text(context.l.signIn),
                              )
                            else
                              OutlinedButton.icon(
                                key: const Key('settings-sign-out'),
                                onPressed: widget.model.busy ? null : _signOut,
                                icon: const MorphIcon(
                                  icon: MorphIcons.x,
                                  size: 18,
                                ),
                                label: Text(context.l.signOut),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

final class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
