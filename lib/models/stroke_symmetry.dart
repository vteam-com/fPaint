import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/symmetry_mode.dart';

/// The copies a symmetric stroke is drawn with: one canvas-space transform per
/// copy, the original stroke excluded.
///
/// A stroke records this once, when it starts, and every renderer draws the
/// stroke again under each transform. Because the copies are whole-canvas
/// transforms rather than rewritten points, a mirrored copy is an exact mirror
/// image (texture, hatching and pressure taper included), and whole-layer
/// geometry edits keep the copies in place by conjugating them
/// ([conjugatedBy]).
@immutable
class StrokeSymmetry {
  /// Creates a symmetry drawing the stroke again under each of [copies].
  StrokeSymmetry(List<Matrix4> copies) : copies = List<Matrix4>.unmodifiable(copies);

  /// Builds the copies [mode] makes around [center], with the primary axis
  /// turned by [angle] radians (clockwise) from upright.
  ///
  /// [radialSegments] and [radialMirror] only apply to [SymmetryMode.radial].
  factory StrokeSymmetry.around({
    required SymmetryMode mode,
    required Offset center,
    required double angle,
    int radialSegments = AppDrawingAssist.symmetryRadialSegmentsDefault,
    bool radialMirror = AppDrawingAssist.symmetryRadialMirrorDefault,
  }) {
    final Offset verticalAxis = _verticalAxisDirection(angle);
    final Offset horizontalAxis = Offset(math.cos(angle), math.sin(angle));
    return StrokeSymmetry(switch (mode) {
      SymmetryMode.vertical => <Matrix4>[_reflection(center, verticalAxis)],
      SymmetryMode.horizontal => <Matrix4>[_reflection(center, horizontalAxis)],
      SymmetryMode.both => <Matrix4>[
        _reflection(center, verticalAxis),
        _reflection(center, horizontalAxis),
        _rotation(center, math.pi),
      ],
      SymmetryMode.radial => _radialCopies(center, angle, radialSegments, radialMirror),
    });
  }

  /// The transforms each copy is drawn under, in canvas coordinates.
  final List<Matrix4> copies;

  /// Runs [draw] for the original stroke and again under every copy.
  void paint(Canvas canvas, void Function(Canvas canvas) draw) {
    draw(canvas);
    for (final Matrix4 copy in copies) {
      canvas.save();
      canvas.transform(copy.storage);
      draw(canvas);
      canvas.restore();
    }
  }

  /// Grows [bounds], the area the original stroke covers, to also cover every
  /// copy.
  Rect expandBounds(Rect bounds) {
    Rect expanded = bounds;
    for (final Matrix4 copy in copies) {
      expanded = expanded.expandToInclude(MatrixUtils.transformRect(copy, bounds));
    }
    return expanded;
  }

  /// The stroke's [points] for the original and then for each copy.
  List<List<Offset>> pointsForEachCopy(List<Offset> points) {
    return <List<Offset>>[
      points,
      for (final Matrix4 copy in copies)
        <Offset>[for (final Offset point in points) MatrixUtils.transformPoint(copy, point)],
    ];
  }

  /// This symmetry after the whole canvas is mapped through [transform]: a
  /// stroke whose points moved by [transform] keeps its copies where the
  /// canvas moved them, because each copy becomes `transform · copy ·
  /// transform⁻¹`.
  StrokeSymmetry conjugatedBy(Matrix4 transform) {
    final Matrix4 inverse = Matrix4.inverted(transform);
    return StrokeSymmetry(<Matrix4>[
      for (final Matrix4 copy in copies) transform.multiplied(copy)..multiply(inverse),
    ]);
  }
}

/// Runs [draw] once, or once per copy of [symmetry] when there is one.
void paintWithSymmetry(Canvas canvas, StrokeSymmetry? symmetry, void Function(Canvas canvas) draw) {
  if (symmetry == null) {
    draw(canvas);
    return;
  }
  symmetry.paint(canvas, draw);
}

/// The unit direction the symmetry guide's rotate handle sits in from the
/// centre, for [mode] with the axis turned by [angle] radians: right along a
/// horizontal axis, otherwise straight up along the primary axis.
Offset symmetryHandleDirection(SymmetryMode mode, double angle) {
  final double handleAngle = angle + symmetryHandleBaseAngle(mode);
  return Offset(math.cos(handleAngle), math.sin(handleAngle));
}

/// The screen-convention angle (radians, clockwise from +x) of the rotate
/// handle's direction when the axis is upright: 0 for a horizontal axis,
/// straight up otherwise.
double symmetryHandleBaseAngle(SymmetryMode mode) {
  return mode == SymmetryMode.horizontal ? AppMath.zero.toDouble() : -math.pi / AppMath.pair;
}

/// The directions the symmetry guide draws from the centre, as unit vectors.
///
/// Mirror modes draw full lines through the centre, so each of their axes is
/// returned once with [isFullLine] set; radial draws one spoke per segment.
({List<Offset> directions, bool isFullLine}) symmetryGuideDirections({
  required SymmetryMode mode,
  required double angle,
  int radialSegments = AppDrawingAssist.symmetryRadialSegmentsDefault,
}) {
  final Offset verticalAxis = _verticalAxisDirection(angle);
  final Offset horizontalAxis = Offset(math.cos(angle), math.sin(angle));
  return switch (mode) {
    SymmetryMode.vertical => (directions: <Offset>[verticalAxis], isFullLine: true),
    SymmetryMode.horizontal => (directions: <Offset>[horizontalAxis], isFullLine: true),
    SymmetryMode.both => (directions: <Offset>[verticalAxis, horizontalAxis], isFullLine: true),
    SymmetryMode.radial => (
      directions: <Offset>[
        for (int segment = AppMath.zero; segment < radialSegments; segment++)
          symmetryHandleDirection(mode, angle + segment * AppMath.radiansPerFullTurn / radialSegments),
      ],
      isFullLine: false,
    ),
  };
}

/// The primary (vertical) axis direction, turned by [angle] radians.
Offset _verticalAxisDirection(double angle) => Offset(-math.sin(angle), math.cos(angle));

/// The copies of a radial symmetry: a rotation per extra segment and, with
/// [mirror], a reflection across every segment's centre and edge line
/// (kaleidoscope).
List<Matrix4> _radialCopies(Offset center, double angle, int segments, bool mirror) {
  final double segmentAngle = AppMath.radiansPerFullTurn / segments;
  return <Matrix4>[
    for (int segment = AppMath.one; segment < segments; segment++) _rotation(center, segment * segmentAngle),
    if (mirror)
      for (int axis = AppMath.zero; axis < segments; axis++)
        _reflection(center, _verticalAxisDirection(angle + axis * segmentAngle / AppMath.pair)),
  ];
}

/// Reflection across the line through [center] with unit direction [axis].
Matrix4 _reflection(Offset center, Offset axis) {
  final double xx = AppMath.pair * axis.dx * axis.dx - AppMath.one;
  final double xy = AppMath.pair * axis.dx * axis.dy;
  final double yy = AppMath.pair * axis.dy * axis.dy - AppMath.one;
  return _linearAbout(center, xx, xy, xy, yy);
}

/// Rotation by [radians] (clockwise on screen) about [center].
Matrix4 _rotation(Offset center, double radians) {
  final double cosine = math.cos(radians);
  final double sine = math.sin(radians);
  return _linearAbout(center, cosine, -sine, sine, cosine);
}

/// The 2D linear map `[[a, b], [c, d]]` applied about [center] rather than
/// the origin.
Matrix4 _linearAbout(Offset center, double a, double b, double c, double d) {
  return Matrix4.identity()
    ..setEntry(AppMath.zero, AppMath.zero, a)
    ..setEntry(AppMath.zero, AppMath.one, b)
    ..setEntry(AppMath.one, AppMath.zero, c)
    ..setEntry(AppMath.one, AppMath.one, d)
    ..setEntry(AppMath.zero, AppMath.triple, center.dx - (a * center.dx + b * center.dy))
    ..setEntry(AppMath.one, AppMath.triple, center.dy - (c * center.dx + d * center.dy));
}
