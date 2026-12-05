// Core SVG path parsing, Gauss-Legendre arc-length resampling, closed-form
// 2D Procrustes alignment, and polar interpolation ported from
// guillermolg00/morphicons (MIT License, see third_party/morphicons/LICENSE).

import 'dart:math' as math;
import 'dart:typed_data';

sealed class MorphElement {
  const MorphElement();
}

final class MorphPath extends MorphElement {
  const MorphPath(this.d);
  final String d;
}

final class MorphRect extends MorphElement {
  const MorphRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.rx,
    this.ry,
  });

  final double x;
  final double y;
  final double width;
  final double height;
  final double? rx;
  final double? ry;
}

final class MorphCircle extends MorphElement {
  const MorphCircle({required this.cx, required this.cy, required this.r});

  final double cx;
  final double cy;
  final double r;
}

final class MorphLine extends MorphElement {
  const MorphLine(this.x1, this.y1, this.x2, this.y2);

  final double x1;
  final double y1;
  final double x2;
  final double y2;
}

final class MorphIconData {
  const MorphIconData(this.id, this.elements);

  final String id;
  final List<MorphElement> elements;
}

final class MorphCubicSubpath {
  const MorphCubicSubpath({required this.pts, required this.closed});

  /// Packed cubic Bézier points `[p0, c1, c2, p1, ...]`, length 2 * (3m + 1).
  final Float64List pts;
  final bool closed;
}

final class MorphSampledSubpath {
  const MorphSampledSubpath({required this.pts, required this.closed});

  final Float64List pts;
  final bool closed;
}

final class MorphFrameSubpath {
  const MorphFrameSubpath({required this.pts, required this.closed});

  final Float64List pts;
  final bool closed;
}

final class MorphPlanItem {
  MorphPlanItem({
    required this.a,
    required this.aC,
    required this.bT,
    required this.bO,
    required this.ca,
    required this.cb,
    required this.theta,
    required this.lnSigma,
    required this.res,
    required this.closed,
    this.blockOff,
    this.blockDrift,
  });

  final Float64List a;
  final Float64List aC;
  final Float64List bT;
  final Float64List bO;
  final (double, double) ca;
  final (double, double) cb;
  double theta;
  double lnSigma;
  double res;
  final bool closed;
  (double, double)? blockOff;
  (double, double)? blockDrift;
}

final class MorphPlan {
  const MorphPlan({required this.items, required this.n});

  final List<MorphPlanItem> items;
  final int n;
}

abstract final class MorphEngine {
  /// Default sample count per subpath (matches morphicons' `resampleIcon`).
  static const int defaultSamples = 64;

  /// Default angular threshold for anchoring corners (22.5°).
  static const double cornerThreshold = math.pi / 8;

  /// Quarter-circle cubic control-point factor `(4/3) * tan(pi / 8)`.
  static final double _kappa = (4.0 / 3.0) * math.tan(math.pi / 8);

  static const double _lenWeight = 0.35;
  static const double _lambda = 0.05;
  static const double _globalEps = 5e-3;
  static const int _permMax = 8;
  static const int _surjMax = 100000;

  // 8-point Gauss-Legendre symmetric quadrature nodes/weights on [-1, 1].
  static const List<double> _gx = [
    0.18343464249564978,
    0.525532409916329,
    0.7966664774136267,
    0.9602898564975363,
  ];
  static const List<double> _gw = [
    0.362683783378362,
    0.31370664587788727,
    0.22238103445337448,
    0.10122853629037626,
  ];

  static final Map<String, List<MorphCubicSubpath>> _cubicCache = {};
  static final Map<String, List<MorphSampledSubpath>> _sampledCache = {};
  static final Map<String, MorphPlan> _planCache = {};

  static List<MorphCubicSubpath> cubicsOf(MorphIconData icon) =>
      _cubicCache.putIfAbsent(icon.id, () => _compileCubics(icon.elements));

  static List<MorphSampledSubpath> sampledOf(
    MorphIconData icon, {
    int n = defaultSamples,
  }) {
    if (n != defaultSamples) {
      return cubicsOf(icon)
          .map((c) => MorphSampledSubpath(pts: resamplePath(c, n: n), closed: c.closed))
          .toList(growable: false);
    }
    return _sampledCache.putIfAbsent(
      icon.id,
      () => cubicsOf(icon)
          .map(
            (c) => MorphSampledSubpath(
              pts: resamplePath(c, n: defaultSamples),
              closed: c.closed,
            ),
          )
          .toList(growable: false),
    );
  }

  static MorphPlan planBetween(MorphIconData src, MorphIconData dst) {
    final key = '${src.id}->${dst.id}';
    return _planCache.putIfAbsent(
      key,
      () => buildPlan(sampledOf(src), sampledOf(dst)),
    );
  }

  static List<MorphCubicSubpath> parsePathToCubics(String d) {
    final out = <MorphCubicSubpath>[];
    for (final raw in _parsePath(d)) {
      final compiled = _lowerSubpath(raw);
      if (compiled != null) out.add(compiled);
    }
    return List.unmodifiable(out);
  }

  static List<MorphCubicSubpath> _compileCubics(List<MorphElement> elements) {
    final out = <MorphCubicSubpath>[];
    void push(MorphCubicSubpath? p) {
      if (p != null) out.add(p);
    }

    for (final el in elements) {
      switch (el) {
        case MorphPath(:final d):
          out.addAll(parsePathToCubics(d));
        case MorphLine(:final x1, :final y1, :final x2, :final y2):
          final b = _CubicBuilder(x1, y1);
          b.line(x2, y2);
          push(b.finish(false));
        case MorphCircle(:final cx, :final cy, :final r):
          push(_ellipsePath(cx, cy, r, r));
        case MorphRect(:final x, :final y, :final width, :final height, :final rx, :final ry):
          push(_rectPath(x, y, width, height, rx: rx, ry: ry));
      }
    }
    return List.unmodifiable(out);
  }

  static MorphCubicSubpath? _ellipsePath(
    double cx,
    double cy,
    double rx,
    double ry,
  ) {
    if (rx < 1e-12 || ry < 1e-12) return null;
    final kx = _kappa * rx;
    final ky = _kappa * ry;
    final e = cx + rx;
    final w = cx - rx;
    final s = cy + ry;
    final n = cy - ry;
    final b = _CubicBuilder(e, cy);
    b.cubic(e, cy + ky, cx + kx, s, cx, s);
    b.cubic(cx - kx, s, w, cy + ky, w, cy);
    b.cubic(w, cy - ky, cx - kx, n, cx, n);
    b.cubic(cx + kx, n, e, cy - ky, e, cy);
    return b.finish(true);
  }

  static MorphCubicSubpath? _rectPath(
    double x,
    double y,
    double w,
    double h, {
    double? rx,
    double? ry,
  }) {
    if (w < 1e-12 || h < 1e-12) return null;
    var rrx = rx ?? ry ?? 0;
    var rry = ry ?? rx ?? 0;
    rrx = rrx.clamp(0.0, w / 2).toDouble();
    rry = rry.clamp(0.0, h / 2).toDouble();
    if (rrx < 1e-12 || rry < 1e-12) {
      final b = _CubicBuilder(x, y);
      b.line(x + w, y);
      b.line(x + w, y + h);
      b.line(x, y + h);
      return b.finish(true);
    }
    final xa = x + rrx;
    final xb = x + w - rrx;
    final xr = x + w;
    final ya = y + rry;
    final yb = y + h - rry;
    final yd = y + h;
    final kx = _kappa * rrx;
    final ky = _kappa * rry;
    final b = _CubicBuilder(xa, y);
    b.line(xb, y);
    b.cubic(xb + kx, y, xr, ya - ky, xr, ya);
    b.line(xr, yb);
    b.cubic(xr, yb + ky, xb + kx, yd, xb, yd);
    b.line(xa, yd);
    b.cubic(xa - kx, yd, x, yb + ky, x, yb);
    b.line(x, ya);
    b.cubic(x, ya - ky, xa - kx, y, xa, y);
    return b.finish(true);
  }

  static MorphCubicSubpath? _lowerSubpath(_RawSubpath raw) {
    final b = _CubicBuilder(raw.x0, raw.y0);
    for (final s in raw.segs) {
      switch (s) {
        case _RawLine(:final x, :final y):
          b.line(x, y);
        case _RawCubic(:final x1, :final y1, :final x2, :final y2, :final x, :final y):
          b.cubic(x1, y1, x2, y2, x, y);
        case _RawQuad(:final x1, :final y1, :final x, :final y):
          b.quad(x1, y1, x, y);
        case _RawArc(
          :final rx,
          :final ry,
          :final rotDeg,
          :final large,
          :final sweep,
          :final x,
          :final y,
        ):
          b.arc(rx, ry, rotDeg, large, sweep, x, y);
      }
    }
    return b.finish(raw.closed);
  }

  static Float64List resamplePath(
    MorphCubicSubpath path, {
    int n = defaultSamples,
    double threshold = cornerThreshold,
  }) {
    final p = path.pts;
    final m = (p.length ~/ 2 - 1) ~/ 3;
    final out = Float64List(2 * n);
    Float64List fill() {
      for (var i = 0; i < n; i++) {
        out[2 * i] = p[0];
        out[2 * i + 1] = p[1];
      }
      return out;
    }

    if (m < 1) return fill();
    final lens = List<double>.filled(m, 0);
    var totalLen = 0.0;
    for (var k = 0; k < m; k++) {
      lens[k] = _segLen(p, k);
      totalLen += lens[k];
    }
    if (totalLen < 1e-12) return fill();

    final corners = _detectCorners(p, m, closed: path.closed, threshold: threshold);
    final anchors = path.closed
        ? (corners.isNotEmpty ? corners : [0])
        : (<int>{0, ...corners, m}.toList()..sort());

    final runs = <(int, int)>[];
    if (path.closed) {
      for (var j = 0; j < anchors.length; j++) {
        final a = anchors[j];
        final b = j + 1 < anchors.length ? anchors[j + 1] : anchors[0] + m;
        runs.add((a, b));
      }
    } else {
      for (var j = 0; j + 1 < anchors.length; j++) {
        runs.add((anchors[j], anchors[j + 1]));
      }
    }

    final runLens = [
      for (final (a, b) in runs)
        () {
          var s = 0.0;
          for (var k = a; k < b; k++) {
            s += lens[k % m];
          }
          return s;
        }(),
    ];

    final intervals = path.closed ? n : n - 1;
    if (runs.length > intervals) {
      throw ArgumentError('Sample count n=$n too small for ${runs.length} runs');
    }

    final sumRunLens = runLens.fold<double>(0, (a, b) => a + b);
    final safeTotal = sumRunLens == 0 ? 1.0 : sumRunLens;
    final ideal = [for (final l in runLens) (intervals * l) / safeTotal];
    final counts = [for (final q in ideal) math.max(1, q.floor())];
    var remainder = intervals - counts.fold<int>(0, (a, b) => a + b);
    if (remainder > 0) {
      final order = [
        for (var idx = 0; idx < ideal.length; idx++)
          (((ideal[idx] - ideal[idx].floor()) * 1e9).round(), idx),
      ]..sort((a, b) {
          final cmp = b.$1.compareTo(a.$1);
          return cmp != 0 ? cmp : a.$2.compareTo(b.$2);
        });
      for (var j = 0; j < remainder; j++) {
        counts[order[j % order.length].$2]++;
      }
    }
    while (remainder < 0) {
      var bi = 0;
      for (var idx = 1; idx < counts.length; idx++) {
        if (counts[idx] > counts[bi]) bi = idx;
      }
      if (counts[bi] <= 1) break;
      counts[bi]--;
      remainder++;
    }

    var w = 0;
    for (var r = 0; r < runs.length; r++) {
      final (k0, k1) = runs[r];
      final cnt = counts[r];
      final lr = runLens[r];
      final vi = 6 * (k0 % m);
      out[2 * w] = p[vi];
      out[2 * w + 1] = p[vi + 1];
      w++;
      var seg = k0;
      var acc = 0.0;
      for (var j = 1; j < cnt; j++) {
        final target = (lr * j) / cnt;
        while (seg < k1 - 1 && acc + lens[seg % m] < target) {
          acc += lens[seg % m];
          seg++;
        }
        final k = seg % m;
        final ls = lens[k];
        final t = ls > 1e-12 ? _invert(p, k, target - acc, ls) : 0.0;
        _evalPoint(p, k, t, out, 2 * w);
        w++;
      }
    }
    if (!path.closed) {
      final vi = 6 * m;
      out[2 * w] = p[vi];
      out[2 * w + 1] = p[vi + 1];
    }
    return out;
  }

  static ({double theta, double sigma, double res}) procrustes(
    Float64List a,
    Float64List b,
    (double, double) ca,
    (double, double) cb,
  ) {
    final n = a.length ~/ 2;
    var sxx = 0.0, sxy = 0.0, syx = 0.0, syy = 0.0, na = 0.0, nb = 0.0;
    for (var i = 0; i < n; i++) {
      final ax = a[2 * i] - ca.$1;
      final ay = a[2 * i + 1] - ca.$2;
      final bx = b[2 * i] - cb.$1;
      final by = b[2 * i + 1] - cb.$2;
      sxx += ax * bx;
      syy += ay * by;
      sxy += ax * by;
      syx += ay * bx;
      na += ax * ax + ay * ay;
      nb += bx * bx + by * by;
    }
    final theta = math.atan2(sxy - syx, sxx + syy);
    final num = math.cos(theta) * (sxx + syy) + math.sin(theta) * (sxy - syx);
    var sigma = na > 1e-12 ? num / na : 1.0;
    if (sigma <= 1e-6) sigma = 1e-6;
    final res2 = math.max(0.0, sigma * sigma * na - 2 * sigma * num + nb);
    final res = nb > 1e-12 ? math.sqrt(res2 / nb) : 0.0;
    return (theta: theta, sigma: sigma, res: res);
  }

  static MorphPlan buildPlan(
    List<MorphSampledSubpath> srcSubs,
    List<MorphSampledSubpath> dstSubs,
  ) {
    final p = srcSubs.length;
    final q = dstSubs.length;
    if (p == 0 || q == 0) {
      throw ArgumentError('Icon has no subpaths');
    }
    final aList = [for (final s in srcSubs) s.pts];
    final bList = [for (final s in dstSubs) s.pts];
    final pairs = _pairUp(aList, bList);
    final items = [
      for (final (si, di) in pairs)
        _makeItem(
          aList[si],
          bList[di],
          aClosed: srcSubs[si].closed,
          bClosed: dstSubs[di].closed,
        ),
    ];
    final n = aList.first.length ~/ 2;
    if (items.length > 1) {
      _applyGlobal(items, n);
    }
    return MorphPlan(items: List.unmodifiable(items), n: n);
  }

  static List<MorphFrameSubpath> interpolate(MorphPlan plan, double t) {
    final out = <MorphFrameSubpath>[];
    final n = plan.n;
    for (final it in plan.items) {
      final buf = Float64List(2 * n);
      final s = math.exp(it.lnSigma * t);
      final ang = it.theta * t;
      final cos = math.cos(ang) * s;
      final sin = math.sin(ang) * s;
      final double cx;
      final double cy;
      if (it.blockOff != null && it.blockDrift != null) {
        final (ox, oy) = it.blockOff!;
        final (dx, dy) = it.blockDrift!;
        cx = it.ca.$1 + dx * t + (ox * cos - oy * sin - ox);
        cy = it.ca.$2 + dy * t + (ox * sin + oy * cos - oy);
      } else {
        cx = it.ca.$1 + (it.cb.$1 - it.ca.$1) * t;
        cy = it.ca.$2 + (it.cb.$2 - it.ca.$2) * t;
      }
      for (var i = 0; i < n; i++) {
        final px = it.aC[2 * i] + (it.bT[2 * i] - it.aC[2 * i]) * t;
        final py = it.aC[2 * i + 1] + (it.bT[2 * i + 1] - it.aC[2 * i + 1]) * t;
        buf[2 * i] = cx + px * cos - py * sin;
        buf[2 * i + 1] = cy + px * sin + py * cos;
      }
      out.add(MorphFrameSubpath(pts: buf, closed: it.closed));
    }
    return out;
  }

  static (double, double) _centroid(Float64List p) {
    final n = p.length ~/ 2;
    var cx = 0.0, cy = 0.0;
    for (var i = 0; i < n; i++) {
      cx += p[2 * i];
      cy += p[2 * i + 1];
    }
    return (cx / n, cy / n);
  }

  static double _polyLen(Float64List p) {
    final n = p.length ~/ 2;
    var total = 0.0;
    for (var i = 1; i < n; i++) {
      total += _hypot(p[2 * i] - p[2 * i - 2], p[2 * i + 1] - p[2 * i - 1]);
    }
    return total;
  }

  static Float64List _reversePts(Float64List p) {
    final n = p.length ~/ 2;
    final out = Float64List(2 * n);
    for (var i = 0; i < n; i++) {
      out[2 * i] = p[2 * (n - 1 - i)];
      out[2 * i + 1] = p[2 * (n - 1 - i) + 1];
    }
    return out;
  }

  static Float64List _rotatePts(Float64List p, int off) {
    final n = p.length ~/ 2;
    final out = Float64List(2 * n);
    for (var i = 0; i < n; i++) {
      final j = (i + off) % n;
      out[2 * i] = p[2 * j];
      out[2 * i + 1] = p[2 * j + 1];
    }
    return out;
  }

  static ({
    (double, double) ca,
    (double, double) cb,
    Float64List a,
    Float64List b,
    double theta,
    double sigma,
    double res,
  })
  _alignPair(
    Float64List aPts,
    Float64List bPts, {
    required bool aClosed,
    required bool bClosed,
  }) {
    final ca = _centroid(aPts);
    final cb = _centroid(bPts);
    final varyA = aClosed && !bClosed;
    final base = varyA ? aPts : bPts;
    final offs = (aClosed || bClosed) ? base.length ~/ 2 : 1;
    var bestScore = double.infinity;
    var best = base;
    var sim = (theta: 0.0, sigma: 1.0, res: 0.0);

    for (var dir = 0; dir < 2; dir++) {
      final walk = dir == 1 ? _reversePts(base) : base;
      for (var off = 0; off < offs; off++) {
        final cand = off > 0 ? _rotatePts(walk, off) : walk;
        final s = varyA
            ? procrustes(cand, bPts, ca, cb)
            : procrustes(aPts, cand, ca, cb);
        final score = s.res + (_lambda * s.theta.abs()) / math.pi;
        if (score < bestScore) {
          bestScore = score;
          best = cand;
          sim = s;
        }
      }
    }

    return varyA
        ? (
            ca: ca,
            cb: cb,
            a: best,
            b: bPts,
            theta: sim.theta,
            sigma: sim.sigma,
            res: sim.res,
          )
        : (
            ca: ca,
            cb: cb,
            a: aPts,
            b: best,
            theta: sim.theta,
            sigma: sim.sigma,
            res: sim.res,
          );
  }

  static List<List<double>> _costMatrix(
    List<Float64List> aList,
    List<Float64List> bList,
  ) {
    final cbs = [for (final b in bList) _centroid(b)];
    final lbs = [for (final b in bList) _polyLen(b)];
    return [
      for (final a in aList)
        () {
          final ca = _centroid(a);
          final la = _polyLen(a);
          return [
            for (var j = 0; j < cbs.length; j++)
              _hypot(ca.$1 - cbs[j].$1, ca.$2 - cbs[j].$2) +
                  _lenWeight * (la - lbs[j]).abs(),
          ];
        }(),
    ];
  }

  static List<int> _bestPermutation(List<List<double>> cost) {
    final n = cost.length;
    if (n > _permMax) {
      final pairs = <(double, int, int)>[];
      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          pairs.add((cost[i][j], i, j));
        }
      }
      pairs.sort((x, y) => x.$1.compareTo(y.$1));
      final out = List<int>.filled(n, -1);
      final used = List<bool>.filled(n, false);
      for (final (_, i, j) in pairs) {
        if (out[i] < 0 && !used[j]) {
          out[i] = j;
          used[j] = true;
        }
      }
      return out;
    }

    final idx = List<int>.generate(n, (i) => i);
    var best = List<int>.from(idx);
    var bc = double.infinity;

    void perm(int k, double acc) {
      if (acc >= bc) return;
      if (k == n) {
        bc = acc;
        best = List<int>.from(idx);
        return;
      }
      for (var i = k; i < n; i++) {
        final tmp = idx[k];
        idx[k] = idx[i];
        idx[i] = tmp;
        perm(k + 1, acc + cost[k][idx[k]]);
        idx[i] = idx[k];
        idx[k] = tmp;
      }
    }

    perm(0, 0);
    return best;
  }

  static List<int> _bestSurjection(List<List<double>> cost) {
    final big = cost.length;
    final small = cost.first.length;
    if (math.pow(small, big) > _surjMax) {
      final f = [
        for (final row in cost)
          () {
            var m = 0;
            for (var j = 1; j < row.length; j++) {
              if (row[j] < row[m]) m = j;
            }
            return m;
          }(),
      ];
      final mult = List<int>.filled(small, 0);
      for (final s in f) {
        mult[s]++;
      }
      for (var s = 0; s < small; s++) {
        if (mult[s] > 0) continue;
        var bi = -1;
        var bc = double.infinity;
        for (var i = 0; i < big; i++) {
          if (mult[f[i]] < 2) continue;
          final extra = cost[i][s] - cost[i][f[i]];
          if (extra < bc) {
            bc = extra;
            bi = i;
          }
        }
        if (bi >= 0) {
          mult[f[bi]]--;
          f[bi] = s;
          mult[s]++;
        }
      }
      return f;
    }

    List<int>? best;
    var bc = double.infinity;
    final f = List<int>.filled(big, 0);
    final mult = List<int>.filled(small, 0);

    void rec(int i, double acc, int covered) {
      if (acc >= bc || small - covered > big - i) return;
      if (i == big) {
        bc = acc;
        best = List<int>.from(f);
        return;
      }
      for (var s = 0; s < small; s++) {
        f[i] = s;
        mult[s]++;
        rec(i + 1, acc + cost[i][s], covered + (mult[s] == 1 ? 1 : 0));
        mult[s]--;
      }
    }

    rec(0, 0, 0);
    return best!;
  }

  static List<(int, int)> _pairUp(
    List<Float64List> aList,
    List<Float64List> bList,
  ) {
    final p = aList.length;
    final q = bList.length;
    if (p == q) {
      final perm = _bestPermutation(_costMatrix(aList, bList));
      return [for (var i = 0; i < p; i++) (i, perm[i])];
    }
    if (p < q) {
      final f = _bestSurjection(_costMatrix(bList, aList));
      return [for (var j = 0; j < q; j++) (f[j], j)];
    }
    final f = _bestSurjection(_costMatrix(aList, bList));
    return [for (var i = 0; i < p; i++) (i, f[i])];
  }

  static MorphPlanItem _makeItem(
    Float64List aPts,
    Float64List bPts, {
    required bool aClosed,
    required bool bClosed,
  }) {
    final n = aPts.length ~/ 2;
    final al = _alignPair(aPts, bPts, aClosed: aClosed, bClosed: bClosed);
    final a = al.a;
    final aC = Float64List(2 * n);
    final bT = Float64List(2 * n);
    final bO = Float64List(2 * n);
    final cos = math.cos(-al.theta);
    final sin = math.sin(-al.theta);
    for (var i = 0; i < n; i++) {
      aC[2 * i] = a[2 * i] - al.ca.$1;
      aC[2 * i + 1] = a[2 * i + 1] - al.ca.$2;
      final bx = al.b[2 * i] - al.cb.$1;
      final by = al.b[2 * i + 1] - al.cb.$2;
      bT[2 * i] = (bx * cos - by * sin) / al.sigma;
      bT[2 * i + 1] = (bx * sin + by * cos) / al.sigma;
      bO[2 * i] = al.b[2 * i];
      bO[2 * i + 1] = al.b[2 * i + 1];
    }
    return MorphPlanItem(
      a: a,
      aC: aC,
      bT: bT,
      bO: bO,
      ca: al.ca,
      cb: al.cb,
      theta: al.theta,
      lnSigma: math.log(al.sigma),
      res: al.res,
      closed: aClosed && bClosed,
    );
  }

  static void _applyGlobal(List<MorphPlanItem> items, int n) {
    final total = items.length * n;
    final ga = Float64List(2 * total);
    final gb = Float64List(2 * total);
    for (var k = 0; k < items.length; k++) {
      ga.setRange(2 * n * k, 2 * n * (k + 1), items[k].a);
      gb.setRange(2 * n * k, 2 * n * (k + 1), items[k].bO);
    }
    final gca = _centroid(ga);
    final g = procrustes(ga, gb, gca, _centroid(gb));
    if (g.res >= _globalEps) return;

    final cos = math.cos(-g.theta);
    final sin = math.sin(-g.theta);
    final rc = math.cos(g.theta);
    final rs = math.sin(g.theta);
    for (final it in items) {
      var e2 = 0.0, nb = 0.0;
      for (var i = 0; i < n; i++) {
        final bx = it.bO[2 * i] - it.cb.$1;
        final by = it.bO[2 * i + 1] - it.cb.$2;
        it.bT[2 * i] = (bx * cos - by * sin) / g.sigma;
        it.bT[2 * i + 1] = (bx * sin + by * cos) / g.sigma;
        final ex = g.sigma * (rc * it.aC[2 * i] - rs * it.aC[2 * i + 1]) - bx;
        final ey = g.sigma * (rs * it.aC[2 * i] + rc * it.aC[2 * i + 1]) - by;
        e2 += ex * ex + ey * ey;
        nb += bx * bx + by * by;
      }
      it.theta = g.theta;
      it.lnSigma = math.log(g.sigma);
      it.res = nb > 1e-12 ? math.sqrt(e2 / nb) : 0.0;

      final s1 = math.exp(it.lnSigma);
      final c1 = math.cos(it.theta) * s1;
      final n1 = math.sin(it.theta) * s1;
      final ox = it.ca.$1 - gca.$1;
      final oy = it.ca.$2 - gca.$2;
      final rx = ox * c1 - oy * n1 - ox;
      final ry = ox * n1 + oy * c1 - oy;
      it.blockOff = (ox, oy);
      it.blockDrift = (it.cb.$1 - it.ca.$1 - rx, it.cb.$2 - it.ca.$2 - ry);
    }
  }

  static double _speed(Float64List p, int k, double t) {
    final i = 6 * k;
    final u = 1.0 - t;
    final c0 = 3 * u * u;
    final c1 = 6 * u * t;
    final c2 = 3 * t * t;
    final dx =
        c0 * (p[i + 2] - p[i]) +
        c1 * (p[i + 4] - p[i + 2]) +
        c2 * (p[i + 6] - p[i + 4]);
    final dy =
        c0 * (p[i + 3] - p[i + 1]) +
        c1 * (p[i + 5] - p[i + 3]) +
        c2 * (p[i + 7] - p[i + 5]);
    return _hypot(dx, dy);
  }

  static double _segLen(Float64List p, int k, [double t1 = 1.0]) {
    final half = t1 / 2;
    var s = 0.0;
    for (var j = 0; j < 4; j++) {
      s +=
          _gw[j] *
          (_speed(p, k, half + half * _gx[j]) + _speed(p, k, half - half * _gx[j]));
    }
    return s * half;
  }

  static void _evalPoint(
    Float64List p,
    int k,
    double t,
    Float64List out,
    int offset,
  ) {
    final i = 6 * k;
    final u = 1.0 - t;
    final b0 = u * u * u;
    final b1 = 3 * u * u * t;
    final b2 = 3 * u * t * t;
    final b3 = t * t * t;
    out[offset] =
        b0 * p[i] + b1 * p[i + 2] + b2 * p[i + 4] + b3 * p[i + 6];
    out[offset + 1] =
        b0 * p[i + 1] + b1 * p[i + 3] + b2 * p[i + 5] + b3 * p[i + 7];
  }

  static (double, double)? _tangent(Float64List p, int k, {required bool atEnd}) {
    final i = 6 * k;
    final b = atEnd ? i + 6 : i;
    final sign = atEnd ? -1.0 : 1.0;
    const indices = [4, 2, 0];
    const startIndices = [2, 4, 6];
    for (final j in (atEnd ? indices : startIndices)) {
      final dx = sign * (p[i + j] - p[b]);
      final dy = sign * (p[i + j + 1] - p[b + 1]);
      if (dx * dx + dy * dy > 1e-18) return (dx, dy);
    }
    return null;
  }

  static List<int> _detectCorners(
    Float64List p,
    int m, {
    required bool closed,
    required double threshold,
  }) {
    final active = <int>[];
    for (var k = 0; k < m; k++) {
      if (_segLen(p, k) > 1e-9) active.add(k);
    }
    if (active.isEmpty) return const [];
    final corners = <int>{};
    void test(int a, int b) {
      final u = _tangent(p, a, atEnd: true);
      final v = _tangent(p, b, atEnd: false);
      if (u == null || v == null) return;
      final ang = math
          .atan2(u.$1 * v.$2 - u.$2 * v.$1, u.$1 * v.$1 + u.$2 * v.$2)
          .abs();
      if (ang > threshold) corners.add(b);
    }

    for (var j = 0; j + 1 < active.length; j++) {
      test(active[j], active[j + 1]);
    }
    if (closed && active.length > 1) {
      test(active.last, active.first);
    }
    return corners.toList()..sort();
  }

  static double _invert(Float64List p, int k, double s, double ls) {
    if (s <= 0) return 0.0;
    if (s >= ls) return 1.0;
    var lo = 0.0, hi = 1.0, t = s / ls;
    for (var it = 0; it < 12; it++) {
      final f = _segLen(p, k, t) - s;
      if (f.abs() < 1e-10 * ls + 1e-14) break;
      if (f > 0) {
        hi = t;
      } else {
        lo = t;
      }
      final sp = _speed(p, k, t);
      var nt = sp > 1e-12 ? t - f / sp : (lo + hi) / 2;
      if (!(nt > lo && nt < hi)) nt = (lo + hi) / 2;
      t = nt;
    }
    return t;
  }

  static List<_RawSubpath> _parsePath(String d) {
    final subs = <_RawSubpath>[];
    final n = d.length;
    var i = 0;
    var cx = 0.0, cy = 0.0, sx = 0.0, sy = 0.0;
    var px = 0.0, py = 0.0;
    _RawSubpath? cur;
    var cmd = '';
    var prev = '';
    var started = false;
    var rel = false;

    const commands = 'MmLlHhVvCcSsQqTtAaZz';
    bool isDigit(int c) => c >= 48 && c <= 57;

    void skip() {
      while (i < n) {
        final c = d.codeUnitAt(i);
        if (c == 32 || c == 9 || c == 10 || c == 13 || c == 12 || c == 44) {
          i++;
        } else {
          break;
        }
      }
    }

    double numVal() {
      skip();
      final start = i;
      if (i < n && (d[i] == '+' || d[i] == '-')) i++;
      var dig = false;
      while (i < n && isDigit(d.codeUnitAt(i))) {
        i++;
        dig = true;
      }
      if (i < n && d[i] == '.') {
        i++;
        while (i < n && isDigit(d.codeUnitAt(i))) {
          i++;
          dig = true;
        }
      }
      if (!dig) {
        throw FormatException('Expected number at d[$i]');
      }
      if (i < n && (d[i] == 'e' || d[i] == 'E')) {
        final save = i;
        i++;
        if (i < n && (d[i] == '+' || d[i] == '-')) i++;
        var ed = false;
        while (i < n && isDigit(d.codeUnitAt(i))) {
          i++;
          ed = true;
        }
        if (!ed) i = save;
      }
      return double.parse(d.substring(start, i));
    }

    int flagVal() {
      skip();
      if (i < n && (d[i] == '0' || d[i] == '1')) {
        return d[i++] == '1' ? 1 : 0;
      }
      throw FormatException('Expected arc flag at d[$i]');
    }

    _RawSubpath open() {
      if (!started) throw const FormatException('Path must start with M/m');
      if (cur == null) {
        final sub = _RawSubpath(cx, cy);
        subs.add(sub);
        cur = sub;
      }
      return cur!;
    }

    double nx() => numVal() + (rel ? cx : 0.0);
    double ny() => numVal() + (rel ? cy : 0.0);

    while (true) {
      skip();
      if (i >= n) break;
      final ch = d[i];
      if (commands.contains(ch)) {
        cmd = ch;
        i++;
      } else if (cmd.isEmpty) {
        throw const FormatException('Path must start with M/m');
      } else if (cmd == 'M') {
        cmd = 'L';
      } else if (cmd == 'm') {
        cmd = 'l';
      } else if (cmd == 'Z' || cmd == 'z') {
        throw const FormatException('Stray path data after Z');
      }
      rel = cmd.codeUnitAt(0) >= 97;

      switch (cmd.toUpperCase()) {
        case 'M':
          started = true;
          final x = nx();
          final y = ny();
          cx = x;
          cy = y;
          sx = x;
          sy = y;
          final sub = _RawSubpath(x, y);
          subs.add(sub);
          cur = sub;
          prev = '';
        case 'L':
          final x = nx();
          final y = ny();
          open().segs.add(_RawLine(x, y));
          cx = x;
          cy = y;
          prev = '';
        case 'H':
          final x = nx();
          open().segs.add(_RawLine(x, cy));
          cx = x;
          prev = '';
        case 'V':
          final y = ny();
          open().segs.add(_RawLine(cx, y));
          cy = y;
          prev = '';
        case 'C':
        case 'S':
          final double x1;
          final double y1;
          if (cmd == 'C' || cmd == 'c') {
            x1 = nx();
            y1 = ny();
          } else {
            x1 = prev == 'C' ? 2 * cx - px : cx;
            y1 = prev == 'C' ? 2 * cy - py : cy;
          }
          final x2 = nx();
          final y2 = ny();
          final x = nx();
          final y = ny();
          open().segs.add(_RawCubic(x1, y1, x2, y2, x, y));
          px = x2;
          py = y2;
          cx = x;
          cy = y;
          prev = 'C';
        case 'Q':
        case 'T':
          final double x1;
          final double y1;
          if (cmd == 'Q' || cmd == 'q') {
            x1 = nx();
            y1 = ny();
          } else {
            x1 = prev == 'Q' ? 2 * cx - px : cx;
            y1 = prev == 'Q' ? 2 * cy - py : cy;
          }
          final x = nx();
          final y = ny();
          open().segs.add(_RawQuad(x1, y1, x, y));
          px = x1;
          py = y1;
          cx = x;
          cy = y;
          prev = 'Q';
        case 'A':
          final rx = numVal();
          final ry = numVal();
          final rot = numVal();
          final large = flagVal();
          final sweep = flagVal();
          final x = nx();
          final y = ny();
          open().segs.add(_RawArc(rx, ry, rot, large, sweep, x, y));
          cx = x;
          cy = y;
          prev = '';
        case 'Z':
          if (cur != null) {
            cur!.closed = true;
            cur = null;
          }
          cx = sx;
          cy = sy;
          prev = '';
        default:
          throw FormatException('Unsupported SVG path command "$cmd"');
      }
    }

    return subs.where((s) => s.segs.isNotEmpty).toList(growable: false);
  }

  static double _hypot(double dx, double dy) => math.sqrt(dx * dx + dy * dy);
}

final class _CubicBuilder {
  _CubicBuilder(double x0, double y0) : _pts = [x0, y0], _cx = x0, _cy = y0;

  final List<double> _pts;
  double _cx;
  double _cy;

  void cubic(
    double x1,
    double y1,
    double x2,
    double y2,
    double x,
    double y,
  ) {
    _pts.addAll([x1, y1, x2, y2, x, y]);
    _cx = x;
    _cy = y;
  }

  void line(double x, double y) {
    if ((x - _cx).abs() < 1e-12 && (y - _cy).abs() < 1e-12) return;
    cubic(
      _cx + (x - _cx) / 3,
      _cy + (y - _cy) / 3,
      _cx + 2 * (x - _cx) / 3,
      _cy + 2 * (y - _cy) / 3,
      x,
      y,
    );
  }

  void quad(double x1, double y1, double x, double y) {
    cubic(
      _cx + (2 / 3) * (x1 - _cx),
      _cy + (2 / 3) * (y1 - _cy),
      x + (2 / 3) * (x1 - x),
      y + (2 / 3) * (y1 - y),
      x,
      y,
    );
  }

  void arc(
    double rx0,
    double ry0,
    double rotDeg,
    int large,
    int sweep,
    double x,
    double y,
  ) {
    final x1 = _cx;
    final y1 = _cy;
    if ((x - x1).abs() < 1e-12 && (y - y1).abs() < 1e-12) return;
    var rx = rx0.abs();
    var ry = ry0.abs();
    if (rx < 1e-12 || ry < 1e-12) {
      line(x, y);
      return;
    }
    const tau = 2 * math.pi;
    final phi = (rotDeg * math.pi) / 180;
    final cosP = math.cos(phi);
    final sinP = math.sin(phi);
    final hx = (x1 - x) / 2;
    final hy = (y1 - y) / 2;
    final x1p = cosP * hx + sinP * hy;
    final y1p = -sinP * hx + cosP * hy;
    final lam = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
    if (lam > 1) {
      final s = math.sqrt(lam);
      rx *= s;
      ry *= s;
    }
    final rx2 = rx * rx;
    final ry2 = ry * ry;
    final xp2 = x1p * x1p;
    final yp2 = y1p * y1p;
    var rad = (rx2 * ry2 - rx2 * yp2 - ry2 * xp2) / (rx2 * yp2 + ry2 * xp2);
    if (rad < 0) rad = 0;
    final co = (large == sweep ? -1 : 1) * math.sqrt(rad);
    final cxp = (co * rx * y1p) / ry;
    final cyp = (-co * ry * x1p) / rx;
    final ccx = cosP * cxp - sinP * cyp + (x1 + x) / 2;
    final ccy = sinP * cxp + cosP * cyp + (y1 + y) / 2;
    final th1 = math.atan2((y1p - cyp) / ry, (x1p - cxp) / rx);
    var dth = math.atan2((-y1p - cyp) / ry, (-x1p - cxp) / rx) - th1;
    if (sweep == 0 && dth > 0) {
      dth -= tau;
    } else if (sweep == 1 && dth < 0) {
      dth += tau;
    }
    final slices = math.max(1, (dth.abs() / (math.pi / 2) - 1e-9).ceil());
    final delta = dth / slices;
    final alpha = (4 / 3) * math.tan(delta / 4);
    double ex(double t) => ccx + rx * math.cos(t) * cosP - ry * math.sin(t) * sinP;
    double ey(double t) => ccy + rx * math.cos(t) * sinP + ry * math.sin(t) * cosP;
    double dx(double t) => -rx * math.sin(t) * cosP - ry * math.cos(t) * sinP;
    double dy(double t) => -rx * math.sin(t) * sinP + ry * math.cos(t) * cosP;

    var t0 = th1;
    var p0x = x1;
    var p0y = y1;
    for (var s = 1; s <= slices; s++) {
      final t1 = th1 + delta * s;
      final p1x = s == slices ? x : ex(t1);
      final p1y = s == slices ? y : ey(t1);
      cubic(
        p0x + alpha * dx(t0),
        p0y + alpha * dy(t0),
        p1x - alpha * dx(t1),
        p1y - alpha * dy(t1),
        p1x,
        p1y,
      );
      t0 = t1;
      p0x = p1x;
      p0y = p1y;
    }
  }

  MorphCubicSubpath? finish(bool closed) {
    if (closed) line(_pts[0], _pts[1]);
    if (_pts.length < 8) return null;
    return MorphCubicSubpath(pts: Float64List.fromList(_pts), closed: closed);
  }
}

final class _RawSubpath {
  _RawSubpath(this.x0, this.y0);
  final double x0;
  final double y0;
  final List<_RawSeg> segs = [];
  bool closed = false;
}

sealed class _RawSeg {
  const _RawSeg();
}

final class _RawLine extends _RawSeg {
  const _RawLine(this.x, this.y);
  final double x, y;
}

final class _RawCubic extends _RawSeg {
  const _RawCubic(this.x1, this.y1, this.x2, this.y2, this.x, this.y);
  final double x1, y1, x2, y2, x, y;
}

final class _RawQuad extends _RawSeg {
  const _RawQuad(this.x1, this.y1, this.x, this.y);
  final double x1, y1, x, y;
}

final class _RawArc extends _RawSeg {
  const _RawArc(
    this.rx,
    this.ry,
    this.rotDeg,
    this.large,
    this.sweep,
    this.x,
    this.y,
  );
  final double rx, ry, rotDeg, x, y;
  final int large, sweep;
}
