import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/symmetry_mode.dart';

const Offset _center = Offset(100, 50);
const double _tolerance = 1e-9;

/// Where each copy of [symmetry] sends [point].
List<Offset> _images(StrokeSymmetry symmetry, Offset point) {
  return <Offset>[for (final Matrix4 copy in symmetry.copies) MatrixUtils.transformPoint(copy, point)];
}

Matcher _near(Offset expected) {
  return predicate<Offset>(
    (Offset actual) => (actual - expected).distance < 1e-6,
    'within 1e-6 of $expected',
  );
}

/// Whether [actual] holds a point near every one of [expected], in any order.
void _expectSamePoints(List<Offset> actual, List<Offset> expected) {
  expect(actual, hasLength(expected.length));
  for (final Offset point in expected) {
    expect(actual.any((Offset candidate) => (candidate - point).distance < 1e-6), isTrue, reason: 'missing $point');
  }
}

void main() {
  group('StrokeSymmetry.around', () {
    test('vertical mirrors left and right across the centre', () {
      final StrokeSymmetry symmetry = StrokeSymmetry.around(mode: SymmetryMode.vertical, center: _center, angle: 0);
      expect(symmetry.copies, hasLength(1));
      expect(_images(symmetry, const Offset(70, 20)).single, _near(const Offset(130, 20)));
    });

    test('horizontal mirrors top and bottom across the centre', () {
      final StrokeSymmetry symmetry = StrokeSymmetry.around(mode: SymmetryMode.horizontal, center: _center, angle: 0);
      expect(_images(symmetry, const Offset(70, 20)).single, _near(const Offset(70, 80)));
    });

    test('both makes the three other quadrants', () {
      final StrokeSymmetry symmetry = StrokeSymmetry.around(mode: SymmetryMode.both, center: _center, angle: 0);
      _expectSamePoints(_images(symmetry, const Offset(70, 20)), const <Offset>[
        Offset(130, 20),
        Offset(70, 80),
        Offset(130, 80),
      ]);
    });

    test('a quarter-turned vertical axis mirrors like a horizontal one', () {
      final StrokeSymmetry turned = StrokeSymmetry.around(
        mode: SymmetryMode.vertical,
        center: _center,
        angle: math.pi / 2,
      );
      expect(_images(turned, const Offset(70, 20)).single, _near(const Offset(70, 80)));
    });

    test('radial rotates into equal segments', () {
      final StrokeSymmetry symmetry = StrokeSymmetry.around(
        mode: SymmetryMode.radial,
        center: _center,
        angle: 0,
        radialSegments: 4,
        radialMirror: false,
      );
      _expectSamePoints(_images(symmetry, _center + const Offset(0, -10)), <Offset>[
        _center + const Offset(10, 0),
        _center + const Offset(0, 10),
        _center + const Offset(-10, 0),
      ]);
    });

    test('a mirrored radial adds a reflection per segment (kaleidoscope)', () {
      final StrokeSymmetry symmetry = StrokeSymmetry.around(
        mode: SymmetryMode.radial,
        center: _center,
        angle: 0,
        radialSegments: 3,
        radialMirror: true,
      );
      // Two rotations plus three reflections.
      expect(symmetry.copies, hasLength(5));
      // The upright axis is one of the mirror lines.
      expect(_images(symmetry, _center + const Offset(-10, -20)), contains(_near(_center + const Offset(10, -20))));
    });

    test('a two-segment mirrored radial is the four-quadrant symmetry', () {
      final StrokeSymmetry radial = StrokeSymmetry.around(
        mode: SymmetryMode.radial,
        center: _center,
        angle: 0,
        radialSegments: 2,
        radialMirror: true,
      );
      final StrokeSymmetry both = StrokeSymmetry.around(mode: SymmetryMode.both, center: _center, angle: 0);
      const Offset point = Offset(70, 20);
      _expectSamePoints(_images(radial, point), _images(both, point));
    });
  });

  group('StrokeSymmetry', () {
    final StrokeSymmetry vertical = StrokeSymmetry.around(mode: SymmetryMode.vertical, center: _center, angle: 0);

    test('paint draws the original then every copy', () {
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      final List<Offset> drawnOrigins = <Offset>[];
      final StrokeSymmetry both = StrokeSymmetry.around(mode: SymmetryMode.both, center: _center, angle: 0);
      both.paint(canvas, (Canvas target) {
        final Matrix4 current = Matrix4.fromFloat64List(target.getTransform());
        drawnOrigins.add(MatrixUtils.transformPoint(current, const Offset(70, 20)));
      });
      recorder.endRecording().dispose();
      expect(drawnOrigins.first, _near(const Offset(70, 20)));
      _expectSamePoints(drawnOrigins, const <Offset>[
        Offset(70, 20),
        Offset(130, 20),
        Offset(70, 80),
        Offset(130, 80),
      ]);
    });

    test('paintWithSymmetry draws once without a symmetry', () {
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      int draws = 0;
      paintWithSymmetry(canvas, null, (Canvas _) => draws++);
      paintWithSymmetry(canvas, vertical, (Canvas _) => draws++);
      recorder.endRecording().dispose();
      expect(draws, 3);
    });

    test('expandBounds covers every copy', () {
      final Rect bounds = vertical.expandBounds(const Rect.fromLTWH(10, 10, 20, 20));
      expect(bounds.left, closeTo(10, _tolerance));
      expect(bounds.right, closeTo(190, _tolerance));
      expect(bounds.top, closeTo(10, _tolerance));
      expect(bounds.bottom, closeTo(30, _tolerance));
    });

    test('pointsForEachCopy lists the original first', () {
      final List<List<Offset>> strokes = vertical.pointsForEachCopy(const <Offset>[Offset(70, 20), Offset(80, 30)]);
      expect(strokes, hasLength(2));
      expect(strokes.first, const <Offset>[Offset(70, 20), Offset(80, 30)]);
      expect(strokes.last.first, _near(const Offset(130, 20)));
      expect(strokes.last.last, _near(const Offset(120, 30)));
    });

    test('conjugatedBy keeps the copies with points moved by the same map', () {
      final Matrix4 shift = Matrix4.translationValues(25, -5, 0);
      final StrokeSymmetry moved = vertical.conjugatedBy(shift);
      const Offset point = Offset(70, 20);
      final Offset expected = MatrixUtils.transformPoint(shift, _images(vertical, point).single);
      final Offset actual = _images(moved, MatrixUtils.transformPoint(shift, point)).single;
      expect(actual, _near(expected));
    });

    test('copies cannot be changed after construction', () {
      expect(() => vertical.copies.add(Matrix4.identity()), throwsUnsupportedError);
    });
  });

  group('guide geometry', () {
    test('mirror modes draw full lines through the centre', () {
      final ({List<Offset> directions, bool isFullLine}) vertical = symmetryGuideDirections(
        mode: SymmetryMode.vertical,
        angle: 0,
      );
      expect(vertical.isFullLine, isTrue);
      expect(vertical.directions.single, _near(const Offset(0, 1)));
      expect(
        symmetryGuideDirections(mode: SymmetryMode.horizontal, angle: 0).directions.single,
        _near(const Offset(1, 0)),
      );
      expect(symmetryGuideDirections(mode: SymmetryMode.both, angle: 0).directions, hasLength(2));
    });

    test('radial draws one spoke per segment, the first straight up', () {
      final ({List<Offset> directions, bool isFullLine}) radial = symmetryGuideDirections(
        mode: SymmetryMode.radial,
        angle: 0,
        radialSegments: 5,
      );
      expect(radial.isFullLine, isFalse);
      expect(radial.directions, hasLength(5));
      expect(radial.directions.first, _near(const Offset(0, -1)));
    });

    test('the rotate handle sits right of a horizontal axis and above the others', () {
      expect(symmetryHandleDirection(SymmetryMode.horizontal, 0), _near(const Offset(1, 0)));
      expect(symmetryHandleDirection(SymmetryMode.vertical, 0), _near(const Offset(0, -1)));
      expect(symmetryHandleDirection(SymmetryMode.radial, math.pi / 2), _near(const Offset(1, 0)));
      expect(symmetryHandleBaseAngle(SymmetryMode.horizontal), 0);
      expect(symmetryHandleBaseAngle(SymmetryMode.both), closeTo(-math.pi / 2, _tolerance));
    });
  });
}
