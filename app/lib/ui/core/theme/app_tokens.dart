import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0;
}

abstract final class AppRadii {
  static const sm = 8.0, md = 12.0, lg = 16.0, xl = 18.0, pill = 999.0;
}

abstract final class AppPalette {
  static const canvasLight = Color(0xFFEEF2F8), canvasDark = Color(0xFF18191A);
  static const surfaceLight = Color(0xFFFFFFFF),
      surfaceDark = Color(0xFF242526);
  static const inkLight = Color(0xFF14181F), inkDark = Color(0xFFF0F2F5);
  static const secondaryLight = Color(0xFF525C6B),
      secondaryDark = Color(0xFFB5BDC9);
  static const primaryLight = Color(0xFF005CE6),
      primaryDark = Color(0xFF7CB8FF);
  static const onPrimaryLight = Color(0xFFFFFFFF),
      onPrimaryDark = Color(0xFF041B3D);
  static const outlineLight = Color(0xFF8A94A6),
      outlineDark = Color(0xFF565E6B);
  static const dividerLight = Color(0xFFDCE2EC),
      dividerDark = Color(0xFF36393F);
  static const onErrorLight = Color(0xFFFFFFFF),
      onErrorDark = Color(0xFF2B0707);

  static const avatarLightColors = <Color>[
    Color(0xFF005CE6),
    Color(0xFF4F46E5),
    Color(0xFF0B7A57),
    Color(0xFF0A7485),
    Color(0xFFC24E00),
    Color(0xFFB81D62),
  ];

  static const avatarDarkColors = <Color>[
    Color(0xFF2563EB),
    Color(0xFF4F46E5),
    Color(0xFF0F766E),
    Color(0xFF15803D),
    Color(0xFFB45309),
    Color(0xFFBE185D),
  ];
}

@immutable
final class VtransColors extends ThemeExtension<VtransColors> {
  const VtransColors({
    required this.rail,
    required this.spine,
    required this.onSpine,
    required this.spineIndicator,
    required this.onSpineIndicator,
    required this.navBarBg,
    required this.navBarFg,
    required this.navBarIndicator,
    required this.navBarIndicatorFg,
    required this.chatCanvas,
    required this.bubbleIncoming,
    required this.bubbleIncomingBorder,
    required this.bubbleOutgoing,
    required this.bubbleOutgoingBorder,
    required this.voiceChipIncoming,
    required this.voiceChipOutgoing,
    required this.inputFill,
    required this.brandGradientStart,
    required this.brandGradientEnd,
    required this.accentVioletBg,
    required this.accentVioletFg,
    required this.accentEmeraldBg,
    required this.accentEmeraldFg,
    required this.accentAmberBg,
    required this.accentAmberFg,
    required this.bubbleShadow,
    required this.teacher,
    required this.student,
    required this.ok,
    required this.processing,
    required this.error,
    required this.demoBackground,
    required this.demoInk,
    required this.chipBg,
    required this.chipFg,
    required this.chipBorder,
    required this.badgeBg,
    required this.badgeFg,
    required this.selectedTint,
    required this.vadSpeech,
    required this.vadNoise,
  });

  final Color rail;
  final Color spine;
  final Color onSpine;
  final Color spineIndicator;
  final Color onSpineIndicator;
  final Color navBarBg;
  final Color navBarFg;
  final Color navBarIndicator;
  final Color navBarIndicatorFg;
  final Color chatCanvas;
  final Color bubbleIncoming;
  final Color bubbleIncomingBorder;
  final Color bubbleOutgoing;
  final Color bubbleOutgoingBorder;
  final Color voiceChipIncoming;
  final Color voiceChipOutgoing;
  final Color inputFill;
  final Color brandGradientStart;
  final Color brandGradientEnd;
  final Color accentVioletBg;
  final Color accentVioletFg;
  final Color accentEmeraldBg;
  final Color accentEmeraldFg;
  final Color accentAmberBg;
  final Color accentAmberFg;
  final Color bubbleShadow;
  final Color teacher;
  final Color student;
  final Color ok;
  final Color processing;
  final Color error;
  final Color demoBackground;
  final Color demoInk;
  final Color chipBg;
  final Color chipFg;
  final Color chipBorder;
  final Color badgeBg;
  final Color badgeFg;
  final Color selectedTint;
  final Color vadSpeech;
  final Color vadNoise;

  /// Picks a lively deterministic WCAG-AA avatar fill color for a name or title.
  Color avatarColorFor(String seed, Brightness brightness) {
    final list = brightness == Brightness.dark
        ? AppPalette.avatarDarkColors
        : AppPalette.avatarLightColors;
    var hash = 0;
    for (final rune in seed.trim().toLowerCase().runes) {
      hash = (hash * 31 + rune) & 0x7fffffff;
    }
    return list[hash % list.length];
  }

  /// Returns high-contrast foreground color paired with [avatarColorFor].
  Color avatarForeground(Brightness brightness) => AppPalette.onPrimaryLight;

  static const light = VtransColors(
    rail: Color(0xFFF5F7FB),
    spine: Color(0xFF005CE6),
    onSpine: Color(0xFFE8F1FF),
    spineIndicator: Color(0xFFE5F1FF),
    onSpineIndicator: Color(0xFF0047B3),
    navBarBg: Color(0xFFFFFFFF),
    navBarFg: Color(0xFF4E5968),
    navBarIndicator: Color(0xFFE5F1FF),
    navBarIndicatorFg: Color(0xFF004CC2),
    chatCanvas: Color(0xFFEEF2F8),
    bubbleIncoming: Color(0xFFFFFFFF),
    bubbleIncomingBorder: Color(0xFFDCE2EC),
    bubbleOutgoing: Color(0xFFE5F1FF),
    bubbleOutgoingBorder: Color(0xFFB8D6FF),
    voiceChipIncoming: Color(0xFFF0F3F8),
    voiceChipOutgoing: Color(0xFFD2E6FF),
    inputFill: Color(0xFFF0F3F8),
    brandGradientStart: Color(0xFF0062FF),
    brandGradientEnd: Color(0xFF4F46E5),
    accentVioletBg: Color(0xFFEFEAFF),
    accentVioletFg: Color(0xFF5230C8),
    accentEmeraldBg: Color(0xFFE3F7EF),
    accentEmeraldFg: Color(0xFF086647),
    accentAmberBg: Color(0xFFFFF1E0),
    accentAmberFg: Color(0xFF9A4300),
    bubbleShadow: Color(0x120F172A),
    teacher: Color(0xFF0052CC),
    student: Color(0xFF0E6B4E),
    ok: Color(0xFF0E6B4E),
    processing: Color(0xFFA14B00),
    error: Color(0xFFC62828),
    demoBackground: Color(0xFFFFF4D6),
    demoInk: Color(0xFF5C3800),
    chipBg: Color(0xFFE5F1FF),
    chipFg: Color(0xFF0047B3),
    chipBorder: Color(0xFFBDD8FF),
    badgeBg: Color(0xFFEAF2FF),
    badgeFg: Color(0xFF0047B3),
    selectedTint: Color(0xFFE5F1FF),
    vadSpeech: Color(0xFF005CE6),
    vadNoise: Color(0xFFD97706),
  );

  static const dark = VtransColors(
    rail: Color(0xFF1F2124),
    spine: Color(0xFF181C24),
    onSpine: Color(0xFFC7D0DC),
    spineIndicator: Color(0xFF1D3B68),
    onSpineIndicator: Color(0xFFD6E7FF),
    navBarBg: Color(0xFF242526),
    navBarFg: Color(0xFFB5BDC9),
    navBarIndicator: Color(0xFF1A3866),
    navBarIndicatorFg: Color(0xFFCFE3FF),
    chatCanvas: Color(0xFF18191A),
    bubbleIncoming: Color(0xFF242526),
    bubbleIncomingBorder: Color(0xFF36393F),
    bubbleOutgoing: Color(0xFF152E52),
    bubbleOutgoingBorder: Color(0xFF284D85),
    voiceChipIncoming: Color(0xFF303338),
    voiceChipOutgoing: Color(0xFF1E4073),
    inputFill: Color(0xFF303338),
    brandGradientStart: Color(0xFF2563EB),
    brandGradientEnd: Color(0xFF4F46E5),
    accentVioletBg: Color(0xFF2A2152),
    accentVioletFg: Color(0xFFD6C7FF),
    accentEmeraldBg: Color(0xFF14382C),
    accentEmeraldFg: Color(0xFF86EFAC),
    accentAmberBg: Color(0xFF3F260B),
    accentAmberFg: Color(0xFFFDBA74),
    bubbleShadow: Color(0x2E000000),
    teacher: Color(0xFF8AC0FF),
    student: Color(0xFF6EE7B7),
    ok: Color(0xFF4ADE80),
    processing: Color(0xFFFBBF24),
    error: Color(0xFFFCA5A5),
    demoBackground: Color(0xFF3B2908),
    demoInk: Color(0xFFFDE68A),
    chipBg: Color(0xFF1A3359),
    chipFg: Color(0xFFD4E6FF),
    chipBorder: Color(0xFF2D528A),
    badgeBg: Color(0xFF193257),
    badgeFg: Color(0xFFC4DFFF),
    selectedTint: Color(0xFF1A3154),
    vadSpeech: Color(0xFF60A5FA),
    vadNoise: Color(0xFFF59E0B),
  );

  @override
  VtransColors copyWith({
    Color? rail,
    Color? spine,
    Color? onSpine,
    Color? spineIndicator,
    Color? onSpineIndicator,
    Color? navBarBg,
    Color? navBarFg,
    Color? navBarIndicator,
    Color? navBarIndicatorFg,
    Color? chatCanvas,
    Color? bubbleIncoming,
    Color? bubbleIncomingBorder,
    Color? bubbleOutgoing,
    Color? bubbleOutgoingBorder,
    Color? voiceChipIncoming,
    Color? voiceChipOutgoing,
    Color? inputFill,
    Color? brandGradientStart,
    Color? brandGradientEnd,
    Color? accentVioletBg,
    Color? accentVioletFg,
    Color? accentEmeraldBg,
    Color? accentEmeraldFg,
    Color? accentAmberBg,
    Color? accentAmberFg,
    Color? bubbleShadow,
    Color? teacher,
    Color? student,
    Color? ok,
    Color? processing,
    Color? error,
    Color? demoBackground,
    Color? demoInk,
    Color? chipBg,
    Color? chipFg,
    Color? chipBorder,
    Color? badgeBg,
    Color? badgeFg,
    Color? selectedTint,
    Color? vadSpeech,
    Color? vadNoise,
  }) => VtransColors(
    rail: rail ?? this.rail,
    spine: spine ?? this.spine,
    onSpine: onSpine ?? this.onSpine,
    spineIndicator: spineIndicator ?? this.spineIndicator,
    onSpineIndicator: onSpineIndicator ?? this.onSpineIndicator,
    navBarBg: navBarBg ?? this.navBarBg,
    navBarFg: navBarFg ?? this.navBarFg,
    navBarIndicator: navBarIndicator ?? this.navBarIndicator,
    navBarIndicatorFg: navBarIndicatorFg ?? this.navBarIndicatorFg,
    chatCanvas: chatCanvas ?? this.chatCanvas,
    bubbleIncoming: bubbleIncoming ?? this.bubbleIncoming,
    bubbleIncomingBorder: bubbleIncomingBorder ?? this.bubbleIncomingBorder,
    bubbleOutgoing: bubbleOutgoing ?? this.bubbleOutgoing,
    bubbleOutgoingBorder: bubbleOutgoingBorder ?? this.bubbleOutgoingBorder,
    voiceChipIncoming: voiceChipIncoming ?? this.voiceChipIncoming,
    voiceChipOutgoing: voiceChipOutgoing ?? this.voiceChipOutgoing,
    inputFill: inputFill ?? this.inputFill,
    brandGradientStart: brandGradientStart ?? this.brandGradientStart,
    brandGradientEnd: brandGradientEnd ?? this.brandGradientEnd,
    accentVioletBg: accentVioletBg ?? this.accentVioletBg,
    accentVioletFg: accentVioletFg ?? this.accentVioletFg,
    accentEmeraldBg: accentEmeraldBg ?? this.accentEmeraldBg,
    accentEmeraldFg: accentEmeraldFg ?? this.accentEmeraldFg,
    accentAmberBg: accentAmberBg ?? this.accentAmberBg,
    accentAmberFg: accentAmberFg ?? this.accentAmberFg,
    bubbleShadow: bubbleShadow ?? this.bubbleShadow,
    teacher: teacher ?? this.teacher,
    student: student ?? this.student,
    ok: ok ?? this.ok,
    processing: processing ?? this.processing,
    error: error ?? this.error,
    demoBackground: demoBackground ?? this.demoBackground,
    demoInk: demoInk ?? this.demoInk,
    chipBg: chipBg ?? this.chipBg,
    chipFg: chipFg ?? this.chipFg,
    chipBorder: chipBorder ?? this.chipBorder,
    badgeBg: badgeBg ?? this.badgeBg,
    badgeFg: badgeFg ?? this.badgeFg,
    selectedTint: selectedTint ?? this.selectedTint,
    vadSpeech: vadSpeech ?? this.vadSpeech,
    vadNoise: vadNoise ?? this.vadNoise,
  );

  @override
  VtransColors lerp(covariant VtransColors? other, double t) => other == null
      ? this
      : VtransColors(
          rail: Color.lerp(rail, other.rail, t)!,
          spine: Color.lerp(spine, other.spine, t)!,
          onSpine: Color.lerp(onSpine, other.onSpine, t)!,
          spineIndicator: Color.lerp(spineIndicator, other.spineIndicator, t)!,
          onSpineIndicator: Color.lerp(
            onSpineIndicator,
            other.onSpineIndicator,
            t,
          )!,
          navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
          navBarFg: Color.lerp(navBarFg, other.navBarFg, t)!,
          navBarIndicator: Color.lerp(
            navBarIndicator,
            other.navBarIndicator,
            t,
          )!,
          navBarIndicatorFg: Color.lerp(
            navBarIndicatorFg,
            other.navBarIndicatorFg,
            t,
          )!,
          chatCanvas: Color.lerp(chatCanvas, other.chatCanvas, t)!,
          bubbleIncoming: Color.lerp(
            bubbleIncoming,
            other.bubbleIncoming,
            t,
          )!,
          bubbleIncomingBorder: Color.lerp(
            bubbleIncomingBorder,
            other.bubbleIncomingBorder,
            t,
          )!,
          bubbleOutgoing: Color.lerp(
            bubbleOutgoing,
            other.bubbleOutgoing,
            t,
          )!,
          bubbleOutgoingBorder: Color.lerp(
            bubbleOutgoingBorder,
            other.bubbleOutgoingBorder,
            t,
          )!,
          voiceChipIncoming: Color.lerp(
            voiceChipIncoming,
            other.voiceChipIncoming,
            t,
          )!,
          voiceChipOutgoing: Color.lerp(
            voiceChipOutgoing,
            other.voiceChipOutgoing,
            t,
          )!,
          inputFill: Color.lerp(inputFill, other.inputFill, t)!,
          brandGradientStart: Color.lerp(
            brandGradientStart,
            other.brandGradientStart,
            t,
          )!,
          brandGradientEnd: Color.lerp(
            brandGradientEnd,
            other.brandGradientEnd,
            t,
          )!,
          accentVioletBg: Color.lerp(accentVioletBg, other.accentVioletBg, t)!,
          accentVioletFg: Color.lerp(accentVioletFg, other.accentVioletFg, t)!,
          accentEmeraldBg: Color.lerp(
            accentEmeraldBg,
            other.accentEmeraldBg,
            t,
          )!,
          accentEmeraldFg: Color.lerp(
            accentEmeraldFg,
            other.accentEmeraldFg,
            t,
          )!,
          accentAmberBg: Color.lerp(accentAmberBg, other.accentAmberBg, t)!,
          accentAmberFg: Color.lerp(accentAmberFg, other.accentAmberFg, t)!,
          bubbleShadow: Color.lerp(bubbleShadow, other.bubbleShadow, t)!,
          teacher: Color.lerp(teacher, other.teacher, t)!,
          student: Color.lerp(student, other.student, t)!,
          ok: Color.lerp(ok, other.ok, t)!,
          processing: Color.lerp(processing, other.processing, t)!,
          error: Color.lerp(error, other.error, t)!,
          demoBackground: Color.lerp(demoBackground, other.demoBackground, t)!,
          demoInk: Color.lerp(demoInk, other.demoInk, t)!,
          chipBg: Color.lerp(chipBg, other.chipBg, t)!,
          chipFg: Color.lerp(chipFg, other.chipFg, t)!,
          chipBorder: Color.lerp(chipBorder, other.chipBorder, t)!,
          badgeBg: Color.lerp(badgeBg, other.badgeBg, t)!,
          badgeFg: Color.lerp(badgeFg, other.badgeFg, t)!,
          selectedTint: Color.lerp(selectedTint, other.selectedTint, t)!,
          vadSpeech: Color.lerp(vadSpeech, other.vadSpeech, t)!,
          vadNoise: Color.lerp(vadNoise, other.vadNoise, t)!,
        );
}

extension VtransTheme on BuildContext {
  VtransColors get colors => Theme.of(this).extension<VtransColors>()!;
}
