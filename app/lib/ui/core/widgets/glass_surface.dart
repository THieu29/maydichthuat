import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Soft SaaS gradient backdrop without expensive radial glow compositing.
class AmbientWorkspaceBackground extends StatelessWidget {
  const AmbientWorkspaceBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.ambientTop, colors.ambientBottom],
        ),
      ),
      child: child,
    );
  }
}

/// Lightweight SaaS card/panel container with semantic fill and border.
/// Heavy `BackdropFilter` blurs and large drop shadows are intentionally
/// omitted to keep CanvasKit web and mobile scrolling smooth.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.lg)),
    this.padding,
    this.enableBlur = false,
    this.strong = false,
    this.elevated = false,
    this.blurSigma = 0.0,
    this.fillColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.border,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool enableBlur;
  final bool strong;
  final bool elevated;
  final double blurSigma;
  final Color? fillColor;
  final Color? borderColor;
  final double borderWidth;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final resolvedFill =
        fillColor ?? (strong ? colors.glassSurfaceStrong : colors.glassSurface);
    final resolvedBorder =
        border ??
        Border.all(
          color: borderColor ?? colors.glassStroke,
          width: borderWidth,
        );
    final surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: resolvedFill,
        border: resolvedBorder,
        borderRadius: borderRadius == BorderRadius.zero ? null : borderRadius,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );

    if (borderRadius == BorderRadius.zero) {
      return surface;
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: surface,
    );
  }
}
