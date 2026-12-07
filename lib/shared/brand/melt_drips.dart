import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

/// The brand's "melting" motif: a band hanging from the top of its box whose lower edge melts
/// into drips with round, heavy tips, like warm wax or paint.
///
/// [baseline] is where the band's lower edge sits, as a share of the height; the drips hang
/// below it, the longest reaching the bottom of the box when [stretch] is 1. The same [seed]
/// always draws the same drips.
Path meltDripPath(
  Size size, {
  int seed = 0,
  int drips = 5,
  double baseline = 0.4,
  double stretch = 1,
}) {
  final w = size.width;
  final h = size.height;
  final b = h * baseline;
  final room = math.max(0.0, h - b);
  final random = math.Random(seed);
  final slot = w / drips;

  final path = Path()
    ..moveTo(0, 0)
    ..lineTo(0, b);
  var x = 0.0;
  for (var i = 0; i < drips; i++) {
    final width = slot * (0.3 + random.nextDouble() * 0.16);
    final cx = slot * (i + 0.5) + (random.nextDouble() - 0.5) * slot * 0.3;
    // Some drips are long and heavy, some are only a soft bulge.
    final long = random.nextDouble();
    final length = room * stretch * (long < 0.3 ? 0.28 : 0.55 + long * 0.45);
    final left = cx - width / 2;
    // A gentle sag in the band between two drips.
    final sag = (random.nextDouble() - 0.3) * room * 0.12;
    path.quadraticBezierTo((x + left) / 2, b + sag, left, b);
    _drip(path, cx: cx, width: width, top: b, length: length);
    x = cx + width / 2;
  }
  path
    ..quadraticBezierTo((x + w) / 2, b + room * 0.05, w, b)
    ..lineTo(w, 0)
    ..close();
  return path;
}

/// One drip from (cx - width / 2, top) to (cx + width / 2, top): a smooth fillet out of the
/// band, a thin neck and a heavy round tip at top + length, wider than the neck.
void _drip(
  Path path, {
  required double cx,
  required double width,
  required double top,
  required double length,
}) {
  final neck = width * 0.2;
  final r = _tipRadius(width, length);
  if (r <= 1.5 || length < 6) {
    // Too short to drip: a soft bulge in the band.
    path.quadraticBezierTo(cx, top + length * 1.6, cx + width / 2, top);
    return;
  }
  final tip = top + length;
  final shoulder = tip - r * 1.55;
  final mid = top + (shoulder - top) * 0.45;
  path
    // Fillet from the band into the neck.
    ..cubicTo(
      cx - neck * 1.4,
      top,
      cx - neck,
      top + (mid - top) * 0.35,
      cx - neck,
      mid,
    )
    // The neck thins a touch, then swells into the tip.
    ..cubicTo(
      cx - neck * 0.92,
      shoulder - r * 0.2,
      cx - r * 1.12,
      shoulder + r * 0.1,
      cx - r * 1.04,
      tip - r * 0.62,
    )
    ..cubicTo(cx - r * 0.98, tip - r * 0.08, cx - r * 0.5, tip, cx, tip)
    ..cubicTo(
      cx + r * 0.5,
      tip,
      cx + r * 0.98,
      tip - r * 0.08,
      cx + r * 1.04,
      tip - r * 0.62,
    )
    ..cubicTo(
      cx + r * 1.12,
      shoulder + r * 0.1,
      cx + neck * 0.92,
      shoulder - r * 0.2,
      cx + neck,
      mid,
    )
    ..cubicTo(
      cx + neck,
      top + (mid - top) * 0.35,
      cx + neck * 1.4,
      top,
      cx + width / 2,
      top,
    );
}

double _tipRadius(double width, double length) =>
    math.min(width * 0.36, length / 2.6);

/// A painted dripping band: [MeltDripPainter] in a widget. Decorative, so it is hidden from
/// screen readers.
class MeltDrips extends StatelessWidget {
  const MeltDrips({
    required this.color,
    this.seed = 0,
    this.drips = 5,
    this.baseline = 0.4,
    this.stretch = 1,
    this.gloss,
    super.key,
  });

  final Color color;
  final int seed;
  final int drips;
  final double baseline;
  final double stretch;

  /// Paints a soft highlight down the heavier drips, as on wet paint.
  final Color? gloss;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: MeltDripPainter(
              color: color,
              seed: seed,
              drips: drips,
              baseline: baseline,
              stretch: stretch,
              gloss: gloss,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class MeltDripPainter extends CustomPainter {
  const MeltDripPainter({
    required this.color,
    this.seed = 0,
    this.drips = 5,
    this.baseline = 0.4,
    this.stretch = 1,
    this.gloss,
  });

  final Color color;
  final int seed;
  final int drips;
  final double baseline;
  final double stretch;
  final Color? gloss;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final path = meltDripPath(
      size,
      seed: seed,
      drips: drips,
      baseline: baseline,
      stretch: stretch,
    );
    canvas.drawPath(path, Paint()..color = color);
    final shine = gloss;
    if (shine == null) return;
    // The same drips again, as thin highlights on their left side.
    final random = math.Random(seed);
    final slot = size.width / drips;
    final b = size.height * baseline;
    final room = size.height - b;
    final paint = Paint()
      ..color = shine
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(2, slot * 0.04);
    for (var i = 0; i < drips; i++) {
      final width = slot * (0.3 + random.nextDouble() * 0.16);
      final cx = slot * (i + 0.5) + (random.nextDouble() - 0.5) * slot * 0.3;
      final long = random.nextDouble();
      final length = room * stretch * (long < 0.3 ? 0.28 : 0.55 + long * 0.45);
      random.nextDouble(); // the sag, kept in step with meltDripPath
      if (long < 0.3 || length < 24) continue;
      // A short shine on the left of the round tip.
      final r = _tipRadius(width, length);
      final tip = b + length;
      final x = cx - r * 0.45;
      canvas.drawLine(
        Offset(x, tip - r * 1.1),
        Offset(x, tip - r * 0.6),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(MeltDripPainter old) =>
      old.color != color ||
      old.seed != seed ||
      old.drips != drips ||
      old.baseline != baseline ||
      old.stretch != stretch ||
      old.gloss != gloss;
}

/// Clips its child to a dripping lower edge, so artwork looks like it is melting.
class MeltDripClipper extends CustomClipper<Path> {
  const MeltDripClipper({
    this.seed = 0,
    this.drips = 5,
    this.baseline = 0.8,
    this.stretch = 1,
    this.extent,
  });

  final int seed;
  final int drips;
  final double baseline;
  final double stretch;

  /// When set, the drips hang this many pixels below the solid part, whatever the height
  /// (overrides [baseline]).
  final double? extent;

  @override
  Path getClip(Size size) => meltDripPath(
    size,
    seed: seed,
    drips: drips,
    baseline: extent == null || size.height <= 0
        ? baseline
        : ((size.height - extent!) / size.height).clamp(0.0, 1.0),
    stretch: stretch,
  );

  @override
  bool shouldReclip(MeltDripClipper old) =>
      old.seed != seed ||
      old.drips != drips ||
      old.baseline != baseline ||
      old.stretch != stretch ||
      old.extent != extent;
}

/// A header whose background is a melting band: the band fills the header and the status
/// bar above it, and drips hang just below its bottom edge, over the top of the content. The
/// drips run down once when the screen opens (not under reduced motion).
class MeltedHeader extends StatelessWidget {
  const MeltedHeader({
    required this.child,
    this.seed = 0,
    this.strength = 1,
    super.key,
  });

  final Widget child;

  /// Varies the drips from screen to screen.
  final int seed;

  /// Multiplies the band's opacity: above 1 for showcase screens such as the paywall.
  final double strength;

  /// How far the longest drips hang below the header.
  static const double dripLength = 34;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = colors.primary.withValues(
      alpha: ((dark ? 0.34 : 0.16) * strength).clamp(0.0, 1.0),
    );
    final above = MediaQuery.paddingOf(context).top;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.3, end: 1),
      duration: MeltMotion.of(context, const Duration(milliseconds: 1400)),
      curve: Curves.easeOutCubic,
      // Full width, so the band spans the screen whatever the header's own width.
      child: SizedBox(width: double.infinity, child: child),
      builder: (context, stretch, child) => CustomPaint(
        painter: _HeaderBandPainter(
          color: color,
          seed: seed,
          stretch: stretch,
          above: above,
        ),
        child: child,
      ),
    );
  }
}

/// Paints outside its box on purpose: up under the status bar and down into the drips.
class _HeaderBandPainter extends CustomPainter {
  const _HeaderBandPainter({
    required this.color,
    required this.seed,
    required this.stretch,
    required this.above,
  });

  final Color color;
  final int seed;
  final double stretch;
  final double above;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final solid = above + size.height;
    final box = Size(size.width, solid + MeltedHeader.dripLength);
    canvas.save();
    canvas.translate(0, -above);
    MeltDripPainter(
      color: color,
      seed: seed,
      drips: (size.width / 80).round().clamp(4, 12),
      baseline: solid / box.height,
      stretch: stretch,
    ).paint(canvas, box);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeaderBandPainter old) =>
      old.color != color ||
      old.seed != seed ||
      old.stretch != stretch ||
      old.above != above;
}

/// Bands of colour stacked from the top, each melting into the one below like layered paint:
/// the "melted" poster background. [colors] run top to bottom; the last one fills the rest.
class MeltedLayers extends StatelessWidget {
  const MeltedLayers({
    this.colors = const [
      MeltPalette.wine,
      MeltPalette.royalPurple,
      MeltPalette.deepPurple,
      MeltPalette.wine,
      MeltPalette.royalPurple,
    ],
    this.seed = 0,
    this.stretch = 1,
    this.gloss = true,
    super.key,
  });

  final List<Color> colors;
  final int seed;

  /// 0..1: how far the drips have run.
  final double stretch;

  /// A thin wet shine on the heavier drips.
  final bool gloss;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _LayersPainter(
            colors: colors,
            seed: seed,
            stretch: stretch,
            gloss: gloss,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _LayersPainter extends CustomPainter {
  const _LayersPainter({
    required this.colors,
    required this.seed,
    required this.stretch,
    required this.gloss,
  });

  final List<Color> colors;
  final int seed;
  final double stretch;
  final bool gloss;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || colors.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.last);
    final bands = colors.length - 1;
    // Deepest band first, so each shallower one melts over it.
    for (var i = bands - 1; i >= 0; i--) {
      final bottom = size.height * (i + 1) / (bands + 0.6);
      // Each band's box: its solid part, then room for its drips.
      final box = Size(size.width, bottom + size.height * 0.22);
      final baseline = bottom / box.height;
      final painter = MeltDripPainter(
        color: colors[i],
        seed: seed * 31 + i * 7,
        drips: 4 + (i % 2),
        baseline: baseline,
        stretch: stretch,
        gloss: gloss ? Colors.white.withValues(alpha: 0.2) : null,
      );
      painter.paint(canvas, box);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LayersPainter old) =>
      old.seed != seed ||
      old.stretch != stretch ||
      old.gloss != gloss ||
      !listEquals(old.colors, colors);
}
