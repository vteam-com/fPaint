import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/quick_shape.dart';

/// A deterministic wobble, like a steady hand: [amplitude] pixels of jitter.
Offset _wobble(int i, double amplitude) => Offset(math.sin(i * 1.7) * amplitude, math.cos(i * 2.3) * amplitude);

/// Points along the polyline through [corners], every [step] pixels, wobbled.
List<Offset> _handDrawn(List<Offset> corners, {double step = 4, double amplitude = 1.5}) {
  final List<Offset> points = <Offset>[];
  int n = 0;
  for (int c = 1; c < corners.length; c++) {
    final Offset from = corners[c - 1];
    final Offset to = corners[c];
    final int steps = math.max(1, ((to - from).distance / step).round());
    for (int s = 0; s < steps; s++) {
      points.add(Offset.lerp(from, to, s / steps)! + _wobble(n++, amplitude));
    }
  }
  points.add(corners.last);
  return points;
}

/// A hand-drawn ellipse, starting at [startAngle] and overshooting slightly.
List<Offset> _handEllipse(Offset center, double rx, double ry, {double rotation = 0, double startAngle = 0.3}) {
  const int count = 120;
  return <Offset>[
    for (int i = 0; i <= count; i++)
      () {
        final double t = startAngle + 2 * math.pi * 1.02 * i / count;
        final Offset local = Offset(rx * math.cos(t), ry * math.sin(t));
        final Offset rotated = Offset(
          local.dx * math.cos(rotation) - local.dy * math.sin(rotation),
          local.dx * math.sin(rotation) + local.dy * math.cos(rotation),
        );
        return center + rotated + _wobble(i, 1.5);
      }(),
  ];
}

void main() {
  const double minLength = 40;

  test('a nearly straight stroke snaps to a line between its ends', () {
    final List<Offset> stroke = _handDrawn(<Offset>[const Offset(10, 10), const Offset(210, 60)]);
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.line);
    expect(fit.points, hasLength(2));
    expect((fit.points.first - stroke.first).distance, lessThan(0.001));
    expect((fit.points.last - stroke.last).distance, lessThan(0.001));
  });

  test('a short stroke or a dot is left alone', () {
    expect(fitQuickShape(<Offset>[const Offset(1, 1), const Offset(20, 1)], minLength: minLength), isNull);
    expect(fitQuickShape(<Offset>[const Offset(1, 1)], minLength: minLength), isNull);
    expect(fitQuickShape(<Offset>[const Offset(1, 1), const Offset(1, 1)], minLength: 0), isNull);
  });

  test('a curved open stroke snaps to an arc through its ends', () {
    final List<Offset> stroke = <Offset>[
      for (int i = 0; i <= 60; i++)
        const Offset(200, 200) + Offset.fromDirection(math.pi + math.pi * 0.6 * i / 60, 120) + _wobble(i, 1.2),
    ];
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.arc);
    expect((fit.points.first - stroke.first).distance, lessThan(4));
    expect((fit.points.last - stroke.last).distance, lessThan(4));
    for (final Offset point in fit.points) {
      expect(((point - const Offset(200, 200)).distance - 120).abs(), lessThan(6));
    }
  });

  test('an arc sweeping clockwise is drawn through its middle', () {
    final List<Offset> stroke = <Offset>[
      for (int i = 0; i <= 60; i++) const Offset(200, 200) + Offset.fromDirection(-math.pi * 0.7 * i / 60, 100),
    ];
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.arc);
    final Offset middle = fit.points[fit.points.length ~/ 2];
    expect((middle - stroke[30]).distance, lessThan(3));
  });

  test('a zig-zag snaps to a polyline through its corners', () {
    final List<Offset> stroke = _handDrawn(<Offset>[
      const Offset(0, 0),
      const Offset(100, 100),
      const Offset(200, 0),
      const Offset(300, 100),
    ]);
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.polyline);
    expect(fit.points, hasLength(4));
    expect((fit.points[1] - const Offset(100, 100)).distance, lessThan(6));
  });

  test('a freeform scribble is left as drawn', () {
    final List<Offset> stroke = <Offset>[
      for (int i = 0; i < 400; i++) Offset(i * 1.0, math.sin(i / 6) * 40 + math.sin(i / 2.1) * 25),
    ];
    expect(fitQuickShape(stroke, minLength: minLength), isNull);
  });

  test('a smooth S-curve is not flattened into a polyline', () {
    final List<Offset> stroke = <Offset>[
      for (int i = 0; i <= 100; i++) Offset(i * 3.0, math.sin(i / 100 * 2 * math.pi) * 60),
    ];
    expect(fitQuickShape(stroke, minLength: minLength), isNull);
  });

  test('a gentle wave is left as drawn', () {
    final List<Offset> stroke = <Offset>[
      for (int i = 1; i <= 80; i++) Offset(i * 3.0, math.sin(i / 2) * 30 + math.sin(i / 7) * 40),
    ];
    expect(fitQuickShape(stroke, minLength: minLength), isNull);
  });

  test('a closed round stroke snaps to an ellipse', () {
    final List<Offset> stroke = _handEllipse(const Offset(300, 200), 150, 80);
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.ellipse);
    expect((fit.points.first - fit.points.last).distance, lessThan(0.001));
    final Rect bounds = _boundsOf(fit.points);
    expect(bounds.center.dx, closeTo(300, 4));
    expect(bounds.width, closeTo(300, 8));
    expect(bounds.height, closeTo(160, 8));
  });

  test('a tilted ellipse keeps its tilt', () {
    final List<Offset> stroke = _handEllipse(const Offset(300, 300), 160, 60, rotation: math.pi / 4);
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.ellipse);
    // The far end of the major axis lies on the 45° diagonal.
    final Offset farthest = fit.points.reduce(
      (Offset a, Offset b) => (a - const Offset(300, 300)).distance >= (b - const Offset(300, 300)).distance ? a : b,
    );
    final Offset d = farthest - const Offset(300, 300);
    expect((d.dx.abs() - d.dy.abs()).abs(), lessThan(12));
  });

  test('a closed boxy stroke squares up to an axis-aligned rectangle', () {
    final List<Offset> stroke = _handDrawn(<Offset>[
      const Offset(60, 50),
      const Offset(300, 52),
      const Offset(302, 200),
      const Offset(58, 198),
      const Offset(60, 60),
    ]);
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.rectangle);
    expect(fit.points, hasLength(5));
    final Rect bounds = _boundsOf(fit.points);
    expect(bounds.left, closeTo(59, 4));
    expect(bounds.right, closeTo(301, 4));
  });

  test('a closed stroke starting mid-edge does not gain a spurious corner', () {
    final List<Offset> stroke = _handDrawn(<Offset>[
      const Offset(180, 50),
      const Offset(300, 50),
      const Offset(300, 200),
      const Offset(60, 200),
      const Offset(60, 50),
      const Offset(175, 50),
    ]);
    expect(fitQuickShape(stroke, minLength: minLength)!.kind, QuickShapeKind.rectangle);
  });

  test('a tilted quadrilateral stays a polygon', () {
    final List<Offset> stroke = _handDrawn(<Offset>[
      const Offset(200, 20),
      const Offset(380, 200),
      const Offset(200, 380),
      const Offset(20, 200),
      const Offset(195, 25),
    ]);
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.polygon);
    expect(fit.points, hasLength(5));
  });

  test('a triangle snaps to a closed polygon', () {
    final List<Offset> stroke = _handDrawn(<Offset>[
      const Offset(200, 20),
      const Offset(380, 320),
      const Offset(20, 320),
      const Offset(196, 26),
    ]);
    final QuickShapeFit fit = fitQuickShape(stroke, minLength: minLength)!;
    expect(fit.kind, QuickShapeKind.polygon);
    expect(fit.points, hasLength(4));
    expect(fit.points.first, fit.points.last);
  });

  test('a closed scribble with many corners is left as drawn', () {
    final List<Offset> stroke = <Offset>[
      for (int i = 0; i <= 200; i++)
        const Offset(200, 200) + Offset.fromDirection(2 * math.pi * i / 200, 100 + 40 * math.sin(i * 2 * math.pi / 20)),
    ];
    expect(fitQuickShape(stroke, minLength: minLength), isNull);
  });
}

Rect _boundsOf(List<Offset> points) {
  double left = double.infinity;
  double top = double.infinity;
  double right = -double.infinity;
  double bottom = -double.infinity;
  for (final Offset p in points) {
    left = math.min(left, p.dx);
    top = math.min(top, p.dy);
    right = math.max(right, p.dx);
    bottom = math.max(bottom, p.dy);
  }
  return Rect.fromLTRB(left, top, right, bottom);
}
