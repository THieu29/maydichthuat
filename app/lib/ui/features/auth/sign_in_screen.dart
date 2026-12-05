import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/auth_repository.dart';
import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/morph_icon.dart';
import '../live_session/workspace_view_model.dart';
import '../settings/settings_view_model.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.settings,
    this.auth,
    this.workspace,
    this.onSignedIn,
  });

  final SettingsViewModel settings;
  final AuthRepository? auth;
  final WorkspaceViewModel? workspace;
  final Future<void> Function()? onSignedIn;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _failed = false;
  bool _signUpMode = false;
  String? _infoMessage;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String _projectHost() {
    final raw = widget.settings.config.supabaseUrl.trim();
    final host = Uri.tryParse(raw)?.host ?? '';
    return host.isEmpty ? 'rahgtyduxampufklgbbf.supabase.co' : host;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = widget.auth;
    if (auth == null) {
      setState(() => _failed = true);
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
      _infoMessage = null;
    });
    try {
      if (_signUpMode) {
        final signedIn = await auth.signUp(
          _email.text.trim(),
          _password.text,
        );
        if (!signedIn) {
          if (mounted) {
            setState(() {
              _infoMessage = context.l.signUpConfirmEmail;
              _signUpMode = false;
            });
          }
          return;
        }
      } else {
        await auth.signIn(_email.text.trim(), _password.text);
      }
      if (widget.onSignedIn != null) {
        await widget.onSignedIn!();
      }
      if (mounted) context.go('/live');
    } on Object {
      if (mounted) {
        setState(() => _failed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _signOut() async {
    final auth = widget.auth;
    if (auth == null) return;
    setState(() => _busy = true);
    try {
      await auth.signOut();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedInUser = widget.auth?.userId;
    final theme = Theme.of(context);
    final host = _projectHost();
    return Scaffold(
      appBar: AppBar(
        title: Text(_signUpMode ? context.l.createAccount : context.l.signIn),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: AutofillGroup(
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: MorphIcon(
                                    icon: MorphIcons.send,
                                    size: 18,
                                    color: theme.colorScheme.onPrimary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  context.l.appTitle,
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          context.l.signInNote,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          key: const Key('supabase-project-pill'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.chipBg,
                            border: Border.all(color: context.colors.chipBorder),
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: Row(
                            children: [
                              ExcludeSemantics(
                                child: MorphIcon(
                                  icon: MorphIcons.cloud,
                                  size: 16,
                                  color: context.colors.chipFg,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  context.l.supabaseProjectLabel(host),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: context.colors.chipFg,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        TextFormField(
                          key: const Key('email-input'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: context.l.email,
                          ),
                          validator: (value) {
                            final v = value?.trim() ?? '';
                            if (v.isEmpty ||
                                !v.contains('@') ||
                                v.startsWith('@') ||
                                v.endsWith('@')) {
                              return context.l.invalidEmail;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TextFormField(
                          key: const Key('password-input'),
                          controller: _password,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.password],
                          decoration: InputDecoration(
                            labelText: context.l.password,
                          ),
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) =>
                              (value == null || value.isEmpty)
                              ? context.l.passwordRequired
                              : null,
                        ),
                        if (_infoMessage != null)
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.lg),
                              child: Row(
                                children: [
                                  MorphIcon(
                                    icon: MorphIcons.checkCircle,
                                    color: context.colors.ok,
                                    size: 18,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      _infoMessage!,
                                      key: const Key('signup-confirm-notice'),
                                      style: TextStyle(color: context.colors.ok),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_failed)
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.lg),
                              child: Row(
                                children: [
                                  MorphIcon(
                                    icon: MorphIcons.alert,
                                    color: theme.colorScheme.error,
                                    size: 18,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      context.l.authError,
                                      key: const Key('auth-error'),
                                      style: TextStyle(
                                        color: theme.colorScheme.error,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xl),
                        FilledButton(
                          key: const Key('sign-in-submit'),
                          onPressed: _busy ? null : _submit,
                          child: Text(
                            _busy
                                ? context.l.loading
                                : _signUpMode
                                ? context.l.createAccount
                                : context.l.signIn,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          key: const Key('toggle-auth-mode'),
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _signUpMode = !_signUpMode;
                                  _failed = false;
                                  _infoMessage = null;
                                }),
                          child: Text(
                            _signUpMode
                                ? context.l.haveAccountSignIn
                                : context.l.createAccount,
                          ),
                        ),
                        if (signedInUser != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton(
                            key: const Key('sign-out-button'),
                            onPressed: _busy ? null : _signOut,
                            child: Text(context.l.signOut),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton(
                          key: const Key('continue-demo'),
                          onPressed: _busy
                              ? null
                              : () async {
                                  final saved = await widget.settings.save(
                                    widget.settings.config.copyWith(demo: true),
                                  );
                                  if (context.mounted && saved) {
                                    context.go('/live');
                                  }
                                },
                          child: Text(context.l.continueDemo),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
