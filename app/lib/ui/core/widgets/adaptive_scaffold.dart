import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/settings/settings_view_model.dart';
import '../l10n.dart';
import '../theme/app_tokens.dart';
import 'morph_icon.dart';

class AdaptiveScope extends InheritedWidget {
  const AdaptiveScope({super.key, required this.wide, required super.child});
  final bool wide;
  static bool wideOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdaptiveScope>()?.wide ??
      false;
  @override
  bool updateShouldNotify(AdaptiveScope oldWidget) => oldWidget.wide != wide;
}

class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    super.key,
    required this.shell,
    required this.settings,
  });
  final StatefulNavigationShell shell;
  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) {
    final railLabels = [
      context.l.home,
      context.l.devicesSpeakersTab,
      context.l.search,
      context.l.settings,
    ];
    final navLabels = [
      context.l.home,
      context.l.devicesSpeakersNav,
      context.l.search,
      context.l.settings,
    ];
    const icons = [
      MorphIcons.home,
      MorphIcons.sensorsOn,
      MorphIcons.search,
      MorphIcons.sliders,
    ];
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 600;
        return AdaptiveScope(
          wide: constraints.maxWidth >= 960,
          child: Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  FocusTraversalGroup(
                    child: Material(
                      color: theme.colorScheme.surface,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? AppSpacing.lg : AppSpacing.xl,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            ExcludeSemantics(
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      context.colors.brandGradientStart,
                                      context.colors.brandGradientEnd,
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: MorphIcon(
                                    icon: MorphIcons.languages,
                                    size: 18,
                                    color: AppPalette.onPrimaryLight,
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
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Divider(),
                  if (settings.recovered)
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(context.l.configRecovered),
                      ),
                    ),
                  Expanded(
                    child: Row(
                      children: [
                        if (!compact)
                          FocusTraversalGroup(
                            child: NavigationRail(
                              key: const Key('navigation-rail'),
                              selectedIndex: shell.currentIndex,
                              labelType: NavigationRailLabelType.all,
                              onDestinationSelected: shell.goBranch,
                              destinations: [
                                for (var i = 0; i < railLabels.length; i++)
                                  NavigationRailDestination(
                                    icon: MorphIcon(
                                      icon: icons[i],
                                      key: Key('nav-$i'),
                                      size: 22,
                                    ),
                                    label: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 96,
                                      ),
                                      child: Text(
                                        railLabels[i],
                                        textAlign: TextAlign.center,
                                        maxLines: 3,
                                        softWrap: true,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (!compact) const VerticalDivider(width: 1),
                        Expanded(
                          child: FocusTraversalGroup(
                            child: Semantics(container: true, child: shell),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: compact
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                    ),
                    child: NavigationBar(
                      key: const Key('navigation-bar'),
                      selectedIndex: shell.currentIndex,
                      onDestinationSelected: shell.goBranch,
                      destinations: [
                        for (var i = 0; i < navLabels.length; i++)
                          NavigationDestination(
                            icon: MorphIcon(
                              icon: icons[i],
                              key: Key('nav-$i'),
                              size: 22,
                            ),
                            label: navLabels[i],
                            tooltip: railLabels[i],
                          ),
                      ],
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }
}
