import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'morph_icon.dart';

class _LeftEdgeHorizontalDragRecognizer extends HorizontalDragGestureRecognizer {
  _LeftEdgeHorizontalDragRecognizer({required this.edgeWidth});

  double edgeWidth;

  @override
  bool isPointerAllowed(PointerEvent event) {
    if (event is PointerDownEvent && event.localPosition.dx > edgeWidth) {
      return false;
    }
    return super.isPointerAllowed(event);
  }
}

/// Lightweight left-edge horizontal swipe-to-go-back container without blur or
/// shadow overhead. Also handles system back gestures via [PopScope].
class EdgeSwipeBack extends StatefulWidget {
  const EdgeSwipeBack({
    super.key,
    required this.child,
    required this.onBack,
    this.enabled = true,
    this.edgeWidth = 44.0,
  });

  final Widget child;
  final VoidCallback onBack;
  final bool enabled;
  final double edgeWidth;

  @override
  State<EdgeSwipeBack> createState() => _EdgeSwipeBackState();
}

class _EdgeSwipeBackState extends State<EdgeSwipeBack>
    with SingleTickerProviderStateMixin {
  double _dragOffset = 0.0;
  double _snapStartOffset = 0.0;
  late final AnimationController _snapController;

  @override
  void initState() {
    super.initState();
    _snapController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 150),
        )..addListener(() {
          if (!mounted) return;
          final eased = Curves.easeOut.transform(_snapController.value);
          setState(() {
            _dragOffset = _snapStartOffset * (1.0 - eased);
          });
        });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _snapBack(bool disableAnimations) {
    if (disableAnimations || _dragOffset <= 0.5) {
      if (_dragOffset != 0.0) {
        setState(() => _dragOffset = 0.0);
      }
      return;
    }
    _snapStartOffset = _dragOffset;
    _snapController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final colors = context.colors;
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth > 0
              ? constraints.maxWidth
              : 390.0;
          final trigger = math.min(maxWidth * 0.25, 96.0);
          final progress = trigger > 0
              ? (_dragOffset / trigger).clamp(0.0, 1.0)
              : 0.0;

          return RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            gestures: <Type, GestureRecognizerFactory>{
              _LeftEdgeHorizontalDragRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    _LeftEdgeHorizontalDragRecognizer
                  >(
                    () => _LeftEdgeHorizontalDragRecognizer(
                      edgeWidth: widget.edgeWidth,
                    ),
                    (instance) {
                      instance
                        ..edgeWidth = widget.edgeWidth
                        ..onStart = (_) {
                          _snapController.stop();
                        }
                        ..onUpdate = (details) {
                          final next = (_dragOffset + details.delta.dx).clamp(
                            0.0,
                            maxWidth,
                          );
                          if (next != _dragOffset) {
                            setState(() => _dragOffset = next);
                          }
                        }
                        ..onEnd = (details) {
                          final velocity = details.primaryVelocity ?? 0.0;
                          if (_dragOffset >= trigger || velocity >= 450.0) {
                            setState(() => _dragOffset = 0.0);
                            widget.onBack();
                          } else {
                            _snapBack(disableAnimations);
                          }
                        }
                        ..onCancel = () {
                          _snapBack(disableAnimations);
                        };
                    },
                  ),
            },
            child: Stack(
              children: [
                Transform.translate(
                  offset: Offset(disableAnimations ? 0.0 : _dragOffset, 0.0),
                  child: widget.child,
                ),
                if (_dragOffset > 4.0)
                  Positioned(
                    left: 12,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Center(
                          child: Opacity(
                            opacity: progress,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.glassSurfaceStrong,
                                shape: BoxShape.circle,
                                border: Border.all(color: colors.glassStroke),
                              ),
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: Center(
                                  child: MorphIcon(
                                    icon: MorphIcons.arrowLeft,
                                    size: 18,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
