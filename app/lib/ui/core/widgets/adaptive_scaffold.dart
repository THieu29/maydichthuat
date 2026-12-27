import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/settings/settings_view_model.dart';
import '../l10n.dart';
import '../theme/app_tokens.dart';
import 'glass_surface.dart';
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
      context.l.audioFileNav,
      context.l.devicesSpeakersTab,
      context.l.search,
      context.l.settings,
    ];
    final navLabels = [
      context.l.home,
      context.l.audioFileNav,
      context.l.devicesSpeakersNav,
      context.l.search,
      context.l.settings,
    ];
    const icons = [
      MorphIcons.home,
      MorphIcons.file,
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
            body: AmbientWorkspaceBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    FocusTraversalGroup(
                      child: GlassSurface(
                        strong: true,
                        borderRadius: BorderRadius.zero,
                        elevated: false,
                        border: Border(
                          bottom: BorderSide(color: context.colors.glassStroke),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? AppSpacing.lg : AppSpacing.xl,
                            vertical: 8,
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
                                    boxShadow: [
                                      BoxShadow(
                                        color: context.colors.brandGradientStart
                                            .withValues(alpha: 0.28),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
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
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    context.colors.spine,
                                    theme.brightness == Brightness.dark
                                        ? context.colors.ambientBottom
                                        : context.colors.brandGradientEnd,
                                  ],
                                ),
                                border: Border(
                                  right: BorderSide(
                                    color: context.colors.glassStroke,
                                  ),
                                ),
                              ),
                              child: NavigationRail(
                                key: const Key('navigation-rail'),
                                backgroundColor: Colors.transparent,
                                selectedIndex: shell.currentIndex,
                                scrollable: true,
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
                          ),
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
            ),
            bottomNavigationBar: compact
                ? GlassSurface(
                    strong: true,
                    borderRadius: BorderRadius.zero,
                    elevated: false,
                    border: Border(
                      top: BorderSide(color: context.colors.glassStroke),
                    ),
                    child: NavigationBar(
                      key: const Key('navigation-bar'),
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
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
