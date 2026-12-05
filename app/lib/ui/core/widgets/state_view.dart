import 'package:flutter/material.dart';

import '../l10n.dart';
import '../theme/app_tokens.dart';
import 'morph_icon.dart';

class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
    this.loading = false,
  });
  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.rail,
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: loading
                    ? ExcludeSemantics(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            value: reducedMotion ? 0.65 : null,
                          ),
                        ),
                      )
                    : ExcludeSemantics(
                        child: MorphIcon(
                          icon: onRetry == null
                              ? MorphIcons.book
                              : MorphIcons.alert,
                          size: 28,
                          color: theme.colorScheme.primary,
                        ),
                      ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Text(
                    message!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (onRetry != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xl),
                  child: OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const MorphIcon(icon: MorphIcons.refresh, size: 18),
                    label: Text(context.l.retry),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
