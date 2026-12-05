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
    final isDemo = settings.config.demo;
    final pillBg = isDemo ? context.colors.demoBackground : context.colors.badgeBg;
    final pillFg = isDemo ? context.colors.demoInk : context.colors.badgeFg;
    final pillBorder = isDemo
        ? context.colors.demoInk.withValues(alpha: 0.25)
        : theme.colorScheme.outlineVariant;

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
                                    icon: MorphIcons.send,
                                    size: 17,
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
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: pillBg,
                                  border: Border.all(color: pillBorder),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ExcludeSemantics(
                                      child: MorphIcon(
                                        icon: isDemo
                                            ? MorphIcons.sparkles
                                            : MorphIcons.cloud,
                                        size: 15,
                                        color: pillFg,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        isDemo ? 'Demo' : context.l.connected,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: pillFg,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            IconButton(
                              key: const Key('account'),
                              tooltip: context.l.signIn,
                              style: IconButton.styleFrom(
                                backgroundColor: context.colors.inputFill,
                                shape: const CircleBorder(),
                              ),
                              onPressed: () => context.push('/signin'),
                              icon: const MorphIcon(
                                icon: MorphIcons.user,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Divider(),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? AppSpacing.lg : AppSpacing.xl,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDemo
                            ? context.colors.demoBackground
                            : context.colors.rail,
                        border: Border(
                          bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: MorphIcon(
                              icon: isDemo
                                  ? MorphIcons.info
                                  : MorphIcons.checkCircle,
                              size: 16,
                              color: isDemo
                                  ? context.colors.demoInk
                                  : theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              isDemo
                                  ? context.l.demoBanner
                                  : context.l.liveBanner,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDemo
                                    ? context.colors.demoInk
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
