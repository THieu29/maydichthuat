import 'package:flutter/material.dart';

import 'app_tokens.dart';

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final tokens = dark ? VtransColors.dark : VtransColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: dark ? AppPalette.primaryDark : AppPalette.primaryLight,
    brightness: brightness,
    primary: dark ? AppPalette.primaryDark : AppPalette.primaryLight,
    onPrimary: dark ? AppPalette.onPrimaryDark : AppPalette.onPrimaryLight,
    primaryContainer: tokens.spineIndicator,
    onPrimaryContainer: tokens.onSpineIndicator,
    surface: dark ? AppPalette.surfaceDark : AppPalette.surfaceLight,
    onSurface: dark ? AppPalette.inkDark : AppPalette.inkLight,
    onSurfaceVariant: dark
        ? AppPalette.secondaryDark
        : AppPalette.secondaryLight,
    outline: dark ? AppPalette.outlineDark : AppPalette.outlineLight,
    outlineVariant: dark ? AppPalette.dividerDark : AppPalette.dividerLight,
    error: tokens.error,
    onError: dark ? AppPalette.onErrorDark : AppPalette.onErrorLight,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Inter',
    materialTapTargetSize: MaterialTapTargetSize.padded,
    scaffoldBackgroundColor: dark
        ? AppPalette.canvasDark
        : AppPalette.canvasLight,
    extensions: [tokens],
  );
  WidgetStateProperty<BorderSide?> focusBorder(BorderSide? baseSide) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: scheme.primary, width: 2)
            : baseSide,
      );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.md),
  );
  final selectedSpineLabel = dark
      ? tokens.onSpineIndicator
      : AppPalette.onPrimaryLight;
  return base.copyWith(
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.glassSurfaceStrong,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(color: tokens.glassStroke),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: scheme.primary,
      selectionColor: scheme.primary.withValues(alpha: 0.22),
      selectionHandleColor: scheme.primary,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(
        scheme.outline.withValues(alpha: 0.45),
      ),
      radius: const Radius.circular(AppRadii.sm),
    ),
    textTheme: base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.5),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.45),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: buttonShape,
      ).copyWith(side: focusBorder(null)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        backgroundColor: scheme.surface,
        shape: buttonShape,
        side: BorderSide(color: scheme.outlineVariant),
      ).copyWith(side: focusBorder(BorderSide(color: scheme.outlineVariant))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
      ).copyWith(side: focusBorder(null)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
      ).copyWith(side: focusBorder(null)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      filled: true,
      fillColor: tokens.inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: tokens.spine,
      indicatorColor: tokens.spineIndicator,
      selectedIconTheme: IconThemeData(color: tokens.onSpineIndicator),
      unselectedIconTheme: IconThemeData(color: tokens.onSpine),
      selectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: selectedSpineLabel,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: tokens.onSpine,
        fontWeight: FontWeight.w500,
      ),
      minWidth: 80,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: tokens.navBarBg,
      surfaceTintColor: tokens.navBarBg,
      indicatorColor: tokens.navBarIndicator,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? tokens.navBarIndicatorFg
              : tokens.navBarFg,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => base.textTheme.labelMedium?.copyWith(
          color: states.contains(WidgetState.selected)
              ? tokens.navBarIndicatorFg
              : tokens.navBarFg,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
        ),
      ),
    ),
  );
}
