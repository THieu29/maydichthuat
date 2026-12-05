import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Soft SaaS gradient backdrop with subtle non-interactive glow accents.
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
          colors: [colors.ambientTop, colors.ambientMid, colors.ambientBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -120,
            right: -90,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 360,
                  height: 360,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          colors.ambientGlowPrimary,
                          colors.ambientGlowPrimary.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -80,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 320,
                  height: 320,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          colors.ambientGlowAccent,
                          colors.ambientGlowAccent.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// Frosted SaaS card/panel container with semantic fill, border, and optional blur.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.lg)),
    this.padding,
    this.enableBlur = true,
    this.strong = false,
    this.elevated = true,
    this.blurSigma = 14.0,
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
    final inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: resolvedFill,
        border: resolvedBorder,
        borderRadius: borderRadius == BorderRadius.zero ? null : borderRadius,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );

    final clipped = borderRadius == BorderRadius.zero && !enableBlur
        ? inner
        : ClipRRect(
            borderRadius: borderRadius,
            child: enableBlur
                ? BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: blurSigma,
                      sigmaY: blurSigma,
                    ),
                    child: inner,
                  )
                : inner,
          );

    if (!elevated) return clipped;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: colors.glassShadow,
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
        ],
      ),
      child: clipped,
    );
  }
}
