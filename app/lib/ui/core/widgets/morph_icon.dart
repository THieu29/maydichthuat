import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../domain/morph_engine.dart';
import 'morph_icons_data.g.dart';

/// 24x24 stroke icons sourced directly from the cloned guillermolg00/morphicons
/// repository (`morph_icons_data.g.dart`) plus 3 app-specific compound glyphs.
abstract final class MorphIcons {
  static const activity = GeneratedMorphIcons.activity;
  static const alert = GeneratedMorphIcons.alert;
  static const arrowDown = GeneratedMorphIcons.arrowDown;
  static const book = GeneratedMorphIcons.book;
  static const check = GeneratedMorphIcons.check;
  static const checkCircle = GeneratedMorphIcons.checkCircle;
  static const chevronDown = GeneratedMorphIcons.chevronDown;
  static const chevronRight = GeneratedMorphIcons.chevronRight;
  static const chevronUp = GeneratedMorphIcons.chevronUp;
  static const circle = GeneratedMorphIcons.circle;
  static const clock = GeneratedMorphIcons.clock;
  static const cloud = GeneratedMorphIcons.cloud;
  static const copy = GeneratedMorphIcons.copy;
  static const edit = GeneratedMorphIcons.edit;
  static const file = GeneratedMorphIcons.file;
  static const globe = GeneratedMorphIcons.globe;
  static const graduation = GeneratedMorphIcons.graduation;
  static const info = GeneratedMorphIcons.info;
  static const mic = GeneratedMorphIcons.mic;
  static const monitor = GeneratedMorphIcons.monitor;
  static const play = GeneratedMorphIcons.play;
  static const plus = GeneratedMorphIcons.plus;
  static const refresh = GeneratedMorphIcons.refresh;
  static const reply = GeneratedMorphIcons.undo;
  static const search = GeneratedMorphIcons.search;
  static const send = GeneratedMorphIcons.send;
  static const sliders = GeneratedMorphIcons.sliders;
  static const sparkles = GeneratedMorphIcons.sparkles;
  static const stop = GeneratedMorphIcons.stop;
  static const trash = GeneratedMorphIcons.trash;
  static const upload = GeneratedMorphIcons.upload;
  static const user = GeneratedMorphIcons.user;
  static const users = GeneratedMorphIcons.users;
  static const wifi = GeneratedMorphIcons.wifi;
  static const x = GeneratedMorphIcons.x;
  static const xCircle = GeneratedMorphIcons.xCircle;

  // Semantic aliases and compound glyphs not exported by lucide-outline.ts.
  static const summarize = GeneratedMorphIcons.file;
  static const sensorsOn = GeneratedMorphIcons.wifi;

  static const selectAll = MorphIconData('select-all', [
    MorphRect(x: 3, y: 3, width: 18, height: 18, rx: 3, ry: 3),
    MorphPath('m8 12l2.5 2.5L16 9'),
  ]);

  static const deselect = MorphIconData('deselect', [
    MorphRect(x: 3, y: 3, width: 18, height: 18, rx: 3, ry: 3),
    MorphPath('M8 12h8'),
  ]);

  static const sensorsOff = MorphIconData('wifi-off', [
    MorphLine(2, 2, 22, 22),
    MorphPath('M8.5 16.429a5 5 0 0 1 7 0'),
    MorphPath('M5 12.859a10 10 0 0 1 5.17-2.69'),
    MorphPath('M19 12.859a10 10 0 0 0-2.007-1.523'),
    MorphPath('M2 8.82a15 15 0 0 1 4.177-2.643'),
    MorphPath('M22 8.82a15 15 0 0 0-11.288-3.764'),
    MorphCircle(cx: 12, cy: 20, r: 1),
  ]);

  static const home = MorphIconData('home', [
    MorphPath('M3 10.5L12 3l9 7.5'),
    MorphPath('M5 9.5V20a1 1 0 0 0 1 1h4v-6h4v6h4a1 1 0 0 0 1-1V9.5'),
  ]);

  static const arrowLeft = MorphIconData('arrow-left', [
    MorphLine(19, 12, 5, 12),
    MorphPath('m12 19-7-7 7-7'),
  ]);

  static const layers = MorphIconData('layers', [
    MorphPath('M12 2L2 7l10 5 10-5-10-5z'),
    MorphPath('M2 12l10 5 10-5'),
    MorphPath('M2 17l10 5 10-5'),
  ]);

  static const languages = MorphIconData('languages', [
    MorphPath('M5 8L11 14'),
    MorphPath('M4 14L10 8L12 5'),
    MorphPath('M2 5H14'),
    MorphPath('M7 2H8'),
    MorphPath('M22 22L17 12L12 22'),
    MorphPath('M14 18H20'),
  ]);

  static const google = MorphIconData('google', [
    MorphPath('M12 12H20.5A8.5 8.5 0 1 1 18 6'),
  ]);

  static const github = MorphIconData('github', [
    MorphPath(
      'M15 22v-4a4.8 4.8 0 0 0-1-3.5c3 0 6-2 6-5.5.08-1.25-.27-2.48-1-3.5.28-1.15.28-2.35 0-3.5 0 0-1 0-3 1.5-2.64-.5-5.36-.5-8 0C6 2 5 2 5 2c-.3 1.15-.3 2.35 0 3.5A5.403 5.403 0 0 0 4 9c0 3.5 3 5.5 6 5.5-.39.49-.68 1.05-.85 1.65-.17.6-.22 1.23-.15 1.85v4',
    ),
    MorphPath('M9 18c-4.51 2-5-2-7-2'),
  ]);

  static const List<MorphIconData> all = [
    activity,
    alert,
    arrowDown,
    arrowLeft,
    book,
    check,
    checkCircle,
    chevronDown,
    chevronRight,
    chevronUp,
    circle,
    clock,
    cloud,
    copy,
    edit,
    file,
    github,
    globe,
    google,
    graduation,
    home,
    info,
    languages,
    layers,
    mic,
    monitor,
    play,
    plus,
    refresh,
    reply,
    search,
    send,
    sliders,
    sparkles,
    stop,
    trash,
    upload,
    user,
    users,
    wifi,
    x,
    xCircle,
    selectAll,
    deselect,
    sensorsOff,
  ];
}

class MorphIcon extends StatefulWidget {
  const MorphIcon({
    super.key,
    required this.icon,
    this.size = 20,
    this.color,
    this.strokeWidth = 2.0,
    this.semanticLabel,
  });

  final MorphIconData icon;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  @override
  State<MorphIcon> createState() => _MorphIconState();
}

class _MorphIconState extends State<MorphIcon>
    with SingleTickerProviderStateMixin {
  // Matches morphicons SPRING_PRESETS.snappy (k=420, c=30, settle tol=(1e-3, 2e-2)).
  static const SpringDescription _snappySpring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 30,
  );
  static const Tolerance _springTolerance = Tolerance(
    distance: 1e-3,
    velocity: 2e-2,
  );

  late final AnimationController _controller;
  late MorphIconData _current;
  MorphPlan? _plan;
  List<MorphFrameSubpath>? _frame;
  bool _flying = false;

  @override
  void initState() {
    super.initState();
    _current = widget.icon;
    _controller = AnimationController.unbounded(vsync: this, value: 1.0)
      ..addListener(_onTick)
      ..addStatusListener(_onStatus);
  }

  @override
  void didUpdateWidget(covariant MorphIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.icon.id == _current.id) return;

    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (reducedMotion) {
      _controller.stop();
      _controller.value = 1.0;
      _plan = null;
      _frame = null;
      _flying = false;
      _current = widget.icon;
      return;
    }

    final fromSampled = (_flying && _frame != null)
        ? [
            for (final sub in _frame!)
              MorphSampledSubpath(pts: sub.pts, closed: sub.closed),
          ]
        : MorphEngine.sampledOf(_current);

    final nextPlan = _flying
        ? MorphEngine.buildPlan(fromSampled, MorphEngine.sampledOf(widget.icon))
        : MorphEngine.planBetween(_current, widget.icon);

    final velocity = _flying ? _controller.velocity.clamp(-14.0, 14.0) : 0.0;
    _current = widget.icon;
    _plan = nextPlan;
    _flying = true;
    _frame = MorphEngine.interpolate(nextPlan, 0.0);
    _controller.value = 0.0;
    _controller.animateWith(
      SpringSimulation(
        _snappySpring,
        0.0,
        1.0,
        velocity,
        tolerance: _springTolerance,
      ),
    );
  }

  void _onTick() {
    final plan = _plan;
    if (!_flying || plan == null) return;
    _frame = MorphEngine.interpolate(plan, _controller.value);
    if (mounted) setState(() {});
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      if (!_flying) return;
      setState(() {
        _flying = false;
        _plan = null;
        _frame = null;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        widget.color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    final customPaint = SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(
        painter: _MorphIconPainter(
          icon: _current,
          frame: _flying ? _frame : null,
          color: effectiveColor,
          strokeWidth: widget.strokeWidth,
        ),
      ),
    );

    if (widget.semanticLabel != null) {
      return Semantics(
        label: widget.semanticLabel,
        child: ExcludeSemantics(child: customPaint),
      );
    }
    return ExcludeSemantics(child: customPaint);
  }
}

final class _MorphIconPainter extends CustomPainter {
  const _MorphIconPainter({
    required this.icon,
    required this.frame,
    required this.color,
    required this.strokeWidth,
  });

  final MorphIconData icon;
  final List<MorphFrameSubpath>? frame;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = strokeWidth * scale;

    final path = Path();
    final currentFrame = frame;
    if (currentFrame != null) {
      for (final sub in currentFrame) {
        final pts = sub.pts;
        if (pts.length < 2) continue;
        path.moveTo(pts[0] * scale, pts[1] * scale);
        for (var i = 2; i + 1 < pts.length; i += 2) {
          path.lineTo(pts[i] * scale, pts[i + 1] * scale);
        }
        if (sub.closed) path.close();
      }
    } else {
      for (final sub in MorphEngine.cubicsOf(icon)) {
        final pts = sub.pts;
        if (pts.length < 2) continue;
        path.moveTo(pts[0] * scale, pts[1] * scale);
        for (var i = 2; i + 5 < pts.length; i += 6) {
          path.cubicTo(
            pts[i] * scale,
            pts[i + 1] * scale,
            pts[i + 2] * scale,
            pts[i + 3] * scale,
            pts[i + 4] * scale,
            pts[i + 5] * scale,
          );
        }
        if (sub.closed) path.close();
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MorphIconPainter oldDelegate) =>
      oldDelegate.icon.id != icon.id ||
      oldDelegate.frame != frame ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
