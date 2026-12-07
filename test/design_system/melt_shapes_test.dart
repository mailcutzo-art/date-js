import 'package:date_js/design_system/shapes/melt_shapes.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sizes = [Size(48, 48), Size(300, 56), Size(120, 36), Size(350, 200)];

  group('meltOutline', () {
    test('every shape stays inside its box and fills it', () {
      for (final shape in MeltShape.values) {
        for (final size in sizes) {
          final pts = meltOutline(shape, size);
          expect(pts, hasLength(96), reason: '$shape $size');
          final bounds = Rect.fromPoints(pts.first, pts.first);
          var r = bounds;
          for (final p in pts) {
            r = r.expandToInclude(Rect.fromLTWH(p.dx, p.dy, 0, 0));
          }
          expect(r.left, greaterThanOrEqualTo(-0.01), reason: '$shape $size');
          expect(r.top, greaterThanOrEqualTo(-0.01), reason: '$shape $size');
          expect(r.right, lessThanOrEqualTo(size.width + 0.01));
          expect(r.bottom, lessThanOrEqualTo(size.height + 0.01));
          // Uses most of the box: no tiny shapes inside big buttons.
          expect(
            r.width,
            greaterThan(size.width * 0.9),
            reason: '$shape $size',
          );
          expect(
            r.height,
            greaterThan(size.height * 0.9),
            reason: '$shape $size',
          );
        }
      }
    });

    test('is deterministic', () {
      for (final shape in MeltShape.values) {
        expect(
          meltOutline(shape, const Size(77, 41)),
          meltOutline(shape, const Size(77, 41)),
        );
      }
    });

    test('phase changes the outline subtly', () {
      final a = meltOutline(MeltShape.meltedCapsule, const Size(200, 56));
      final b = meltOutline(
        MeltShape.meltedCapsule,
        const Size(200, 56),
        phase: 1,
      );
      var maxMove = 0.0;
      for (var i = 0; i < a.length; i++) {
        final d = (a[i] - b[i]).distance;
        if (d > maxMove) maxMove = d;
      }
      expect(maxMove, greaterThan(0.5));
      expect(maxMove, lessThan(12));
    });
  });

  group('MeltShapeBorder', () {
    test('lerps point-for-point between shapes', () {
      const a = MeltShapeBorder(MeltShape.organicPebble);
      const b = MeltShapeBorder(MeltShape.softBlob);
      const rect = Rect.fromLTWH(0, 0, 80, 80);
      final mid = ShapeBorder.lerp(a, b, 0.5)!;
      expect(mid, isA<MeltShapeBorder>());
      expect(ShapeBorder.lerp(a, b, 0), a);
      expect(ShapeBorder.lerp(a, b, 1), b);
      final p = mid.getOuterPath(rect);
      expect(p.getBounds().width, closeTo(80, 2));
    });

    test('a border insets the inner path', () {
      const border = MeltShapeBorder(
        MeltShape.wavyRectangle,
        side: BorderSide(width: 2),
      );
      const rect = Rect.fromLTWH(0, 0, 200, 100);
      expect(
        border.getInnerPath(rect).getBounds().width,
        lessThan(border.getOuterPath(rect).getBounds().width),
      );
    });
  });
}
