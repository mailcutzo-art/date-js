import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// The eight signature Melt silhouettes. Every shape in the app comes from here: screens pick a
/// variant, they never draw their own path.
enum MeltShape {
  /// Wide capsule with softly uneven ends: primary CTAs, onboarding actions, selected controls.
  meltedCapsule,

  /// Asymmetrical circle: profile actions, floating buttons, compact icon buttons.
  organicPebble,

  /// Fluid rounded silhouette: likes, matches, decorative highlights.
  softBlob,

  /// Scalloped, flower-like edge: premium and celebratory actions.
  scallopedBloom,

  /// Soft four-point star: discovery, special likes.
  abstractSpark,

  /// Rectangle with gently waving edges: promo cards, onboarding content, announcements.
  wavyRectangle,

  /// Softened square with four different corners: secondary controls, nav items, compact cards.
  asymmetricSquircle,

  /// Small slightly irregular capsule: interests, tags, filters, chips.
  organicPill,
}

/// Number of outline points every shape is resampled to. A shared count lets any two shapes
/// (or two phases of one shape) morph point-for-point.
const int _kPoints = 96;

/// Builds the outline of [shape] inside [rect]. [phase] in 0..1 nudges the wobble so a control
/// can morph subtly between states (rest -> pressed / selected) without changing silhouette.
///
/// Outlines are deterministic: the same shape, size and phase always give the same path.
List<Offset> meltOutline(MeltShape shape, Size size, {double phase = 0}) {
  final key = (shape, size.width, size.height, phase);
  final cached = _cache[key];
  if (cached != null) return cached;
  final points = _build(shape, size, phase);
  if (_cache.length > 256) _cache.remove(_cache.keys.first);
  return _cache[key] = points;
}

// shortcut: a bounded insertion-ordered map, not a true LRU; fine for the handful of sizes a
// screen uses, revisit if profiling shows churn.
final Map<(MeltShape, double, double, double), List<Offset>> _cache = {};

/// Closed, smooth path through [points] (Catmull-Rom converted to cubic Béziers), offset by
/// [origin].
Path meltSmoothPath(List<Offset> points, [Offset origin = Offset.zero]) {
  final n = points.length;
  final path = Path()
    ..moveTo(points[0].dx + origin.dx, points[0].dy + origin.dy);
  for (var i = 0; i < n; i++) {
    final p0 = points[(i - 1 + n) % n];
    final p1 = points[i];
    final p2 = points[(i + 1) % n];
    final p3 = points[(i + 2) % n];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(
      c1.dx + origin.dx,
      c1.dy + origin.dy,
      c2.dx + origin.dx,
      c2.dy + origin.dy,
      p2.dx + origin.dx,
      p2.dy + origin.dy,
    );
  }
  return path..close();
}

List<Offset> _build(MeltShape shape, Size size, double phase) {
  final w = size.width;
  final h = size.height;
  final m = math.min(w, h);
  if (m <= 0) return List.filled(_kPoints, Offset.zero);
  final p = phase * math.pi;

  switch (shape) {
    case MeltShape.meltedCapsule:
      // A stadium whose ends sag differently and whose long edges breathe once.
      return _wobble(
        _resample(
          Path()..addRRect(RRect.fromLTRBR(0, 0, w, h, Radius.circular(h / 2))),
        ),
        (t) =>
            m *
            (0.030 * math.sin(2 * math.pi * t * 2 + 0.6 + p) +
                0.018 * math.sin(2 * math.pi * t * 3 + 2.1 - p)),
        size,
      );
    case MeltShape.organicPill:
      return _wobble(
        _resample(
          Path()..addRRect(RRect.fromLTRBR(0, 0, w, h, Radius.circular(h / 2))),
        ),
        (t) =>
            m *
            (0.035 * math.sin(2 * math.pi * t * 2 + 1.7 + p) +
                0.015 * math.sin(2 * math.pi * t * 5 + 0.3)),
        size,
      );
    case MeltShape.organicPebble:
      return _polar(size, (a) {
        return 1 +
            0.045 * math.sin(2 * a + 0.9 + p) +
            0.03 * math.sin(3 * a + 2.4 - p * 0.5);
      });
    case MeltShape.softBlob:
      return _polar(size, (a) {
        return 1 +
            0.07 * math.sin(3 * a + 0.4 + p) +
            0.04 * math.sin(2 * a + 1.9 - p) +
            0.02 * math.sin(5 * a + 0.8);
      });
    case MeltShape.scallopedBloom:
      return _polar(size, (a) {
        // Eight round scallops; |cos| gives soft valleys rather than sharp notches.
        final scallop = math.pow(math.cos(4 * (a + p * 0.12)).abs(), 0.7);
        return 0.86 + 0.14 * scallop;
      });
    case MeltShape.abstractSpark:
      return _polar(size, (a) {
        // Four soft points, slightly uneven arms so it never reads as a clip-art star.
        final arm = math.pow(math.cos(2 * a).abs(), 2.4);
        final uneven = 1 + 0.06 * math.sin(a + 0.7 + p);
        return (0.56 + 0.44 * arm) * uneven;
      });
    case MeltShape.wavyRectangle:
      final r = math.min(m * 0.16, 28.0);
      final waves = math.max(6, ((w + h) * 2 / 70).round());
      final amp = math.min(m * 0.018, 3.0);
      return _wobble(
        _resample(
          Path()..addRRect(RRect.fromLTRBR(0, 0, w, h, Radius.circular(r))),
        ),
        (t) => amp * math.sin(2 * math.pi * t * waves + p) - amp,
        size,
      );
    case MeltShape.asymmetricSquircle:
      return _resample(
        Path()..addRRect(
          RRect.fromLTRBAndCorners(
            0,
            0,
            w,
            h,
            topLeft: Radius.circular(m * 0.44),
            topRight: Radius.circular(m * (0.30 + 0.04 * phase)),
            bottomRight: Radius.circular(m * 0.46),
            bottomLeft: Radius.circular(m * (0.32 - 0.04 * phase)),
          ),
        ),
      );
  }
}

/// Samples a radius function around an ellipse inscribed in [size], clockwise from the top.
/// The result is fitted to the box, so it never clips and always fills it.
List<Offset> _polar(Size size, double Function(double angle) radius) {
  return _fit([
    for (var i = 0; i < _kPoints; i++)
      () {
        final a = -math.pi / 2 + 2 * math.pi * i / _kPoints;
        final r = radius(a);
        return Offset(r * math.cos(a), r * math.sin(a));
      }(),
  ], size);
}

/// Resamples [path] to [_kPoints] points evenly spaced by arc length, starting from the point
/// nearest the top centre and running clockwise.
List<Offset> _resample(Path path) {
  final metric = path.computeMetrics().first;
  final len = metric.length;
  final pts = List<Offset>.generate(
    _kPoints,
    (i) => metric.getTangentForOffset(len * i / _kPoints)!.position,
  );
  final bounds = path.getBounds();
  final topCentre = Offset(bounds.center.dx, bounds.top);
  var start = 0;
  var best = double.infinity;
  for (var i = 0; i < pts.length; i++) {
    final d = (pts[i] - topCentre).distanceSquared;
    if (d < best) {
      best = d;
      start = i;
    }
  }
  return [...pts.sublist(start), ...pts.sublist(0, start)];
}

/// Pushes each point along its inward normal by `offset(t)` (t = 0..1 around the outline), then
/// fits the result back into [size] so nothing is clipped.
List<Offset> _wobble(
  List<Offset> pts,
  double Function(double t) offset,
  Size size,
) {
  final n = pts.length;
  final centre = size.center(Offset.zero);
  final moved = List<Offset>.generate(n, (i) {
    final tangent = pts[(i + 1) % n] - pts[(i - 1 + n) % n];
    var normal = Offset(-tangent.dy, tangent.dx);
    final len = normal.distance;
    if (len == 0) return pts[i];
    normal = normal / len;
    // Point the normal inwards.
    if ((centre - pts[i]).dx * normal.dx + (centre - pts[i]).dy * normal.dy <
        0) {
      normal = -normal;
    }
    return pts[i] + normal * offset(i / n);
  });
  return _fit(moved, size);
}

/// Scales and shifts [pts] so their bounding box is exactly [size].
List<Offset> _fit(List<Offset> pts, Size size) {
  var minX = double.infinity, minY = double.infinity;
  var maxX = -double.infinity, maxY = -double.infinity;
  for (final o in pts) {
    minX = math.min(minX, o.dx);
    minY = math.min(minY, o.dy);
    maxX = math.max(maxX, o.dx);
    maxY = math.max(maxY, o.dy);
  }
  final sx = size.width / (maxX - minX);
  final sy = size.height / (maxY - minY);
  return [for (final o in pts) Offset((o.dx - minX) * sx, (o.dy - minY) * sy)];
}

/// A [ShapeBorder] for any [MeltShape]. Works anywhere Flutter takes a shape: `Material`,
/// `InkWell.customBorder`, `ShapeDecoration`, `ClipPath(clipper: ShapeBorderClipper(...))`.
///
/// Two Melt borders lerp point-for-point, so `Material`/`AnimatedContainer` morph between
/// variants or phases on their own.
class MeltShapeBorder extends OutlinedBorder {
  const MeltShapeBorder(
    this.shape, {
    this.phase = 0,
    super.side,
    this.morphTo,
    this.morphT = 0,
  });

  final MeltShape shape;

  /// Wobble phase, 0..1 (see [meltOutline]).
  final double phase;

  /// Mid-morph target (set by [lerpTo]); `null` when not morphing.
  final MeltShapeBorder? morphTo;
  final double morphT;

  List<Offset> _outline(Size size) {
    final a = meltOutline(shape, size, phase: phase);
    final b = morphTo;
    if (b == null || morphT == 0) return a;
    final other = b._outline(size);
    return [
      for (var i = 0; i < a.length; i++) Offset.lerp(a[i], other[i], morphT)!,
    ];
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      meltSmoothPath(_outline(rect.size), rect.topLeft);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    final inset = side.strokeInset;
    if (inset <= 0) return getOuterPath(rect, textDirection: textDirection);
    return getOuterPath(rect.deflate(inset), textDirection: textDirection);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    final r = rect.deflate(side.width / 2);
    canvas.drawPath(
      meltSmoothPath(_outline(r.size), r.topLeft),
      side.toPaint(),
    );
  }

  @override
  bool get preferPaintInterior => true;

  @override
  void paintInterior(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    TextDirection? textDirection,
  }) => canvas.drawPath(getOuterPath(rect), paint);

  @override
  MeltShapeBorder copyWith({BorderSide? side}) => MeltShapeBorder(
    shape,
    phase: phase,
    side: side ?? this.side,
    morphTo: morphTo,
    morphT: morphT,
  );

  @override
  ShapeBorder scale(double t) => copyWith(side: side.scale(t));

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is MeltShapeBorder) {
      if (t <= 0) return this;
      if (t >= 1) return b;
      return MeltShapeBorder(
        shape,
        phase: phase,
        side: BorderSide.lerp(side, b.side, t),
        morphTo: b,
        morphT: t,
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is MeltShapeBorder) return a.lerpTo(this, t);
    return super.lerpFrom(a, t);
  }

  @override
  bool operator ==(Object other) =>
      other is MeltShapeBorder &&
      other.shape == shape &&
      other.phase == phase &&
      other.side == side &&
      other.morphTo == morphTo &&
      other.morphT == morphT;

  @override
  int get hashCode => Object.hash(shape, phase, side, morphTo, morphT);

  @override
  String toString() => 'MeltShapeBorder($shape, phase: $phase)';
}
