import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme/app_tokens.dart';
import 'settings_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.model});
  final SettingsViewModel model;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final theme = Theme.of(context);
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
              Material(
                color: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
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
                        key: ValueKey('theme-${model.config.theme}'),
                        initialValue: model.config.theme,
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
                        onChanged: model.busy
                            ? null
                            : (value) => model.save(
                                model.config.copyWith(theme: value),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DropdownButtonFormField<String>(
                        key: ValueKey('locale-${model.config.locale}'),
                        initialValue: model.config.locale,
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
                        onChanged: model.busy
                            ? null
                            : (value) => model.save(
                                model.config.copyWith(locale: value),
                              ),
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
