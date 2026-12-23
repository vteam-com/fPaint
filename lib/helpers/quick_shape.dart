import 'dart:math' as math;
import 'dart:ui';

import 'package:fpaint/constants/constants.dart';

/// The clean shape a QuickShape snap turned a freehand stroke into.
enum QuickShapeKind {
  /// A straight line between the stroke's ends.
  line,

  /// A circular arc through the stroke's ends and middle.
  arc,

  /// Straight segments between the stroke's corners.
  polyline,

  /// A (possibly rotated) ellipse fitted to a closed stroke.
  ellipse,

  /// A closed polygon through the stroke's corners.
  polygon,

  /// An axis-aligned rectangle: a four-cornered polygon squared up.
  rectangle,
}

/// The result of [fitQuickShape]: what the stroke became and the points that
/// draw it (closed shapes repeat their first point at the end).
class QuickShapeFit {
  /// Creates a fit of [kind] drawn through [points].
  const QuickShapeFit(this.kind, this.points);

  /// The recognized shape.
  final QuickShapeKind kind;

  /// The polyline that draws the shape, in the stroke's coordinate space.
  final List<Offset> points;
}

/// Recognizes the shape an artist meant by a freehand [stroke], or returns
/// null when it is too short ([minLength], in the stroke's units) or too
/// freeform to snap.
///
/// Open strokes become a line, an arc or a polyline; closed strokes (ends
/// meeting) become an ellipse, a rectangle or a polygon. Classification runs
/// on an arc-length resampling, so it does not depend on how fast the stroke
/// was drawn or how densely the pointer was sampled.
QuickShapeFit? fitQuickShape(List<Offset> stroke, {required double minLength}) {
  final double length = _pathLength(stroke);
  if (stroke.length < AppMath.pair || length < minLength || length <= 0) {
    return null;
  }
  final List<Offset> samples = _resample(stroke, length, AppDrawingAssist.quickShapeResampleCount);
  final bool isClosed = (samples.first - samples.last).distance <= length * AppDrawingAssist.quickShapeClosedGapRatio;
  return isClosed ? _fitClosed(samples) : _fitOpen(samples);
}

/// Line, then arc, then polyline.
QuickShapeFit? _fitOpen(List<Offset> samples) {
  final Offset first = samples.first;
  final Offset last = samples.last;
  final double chord = (last - first).distance;
  if (chord <= 0) {
    return null;
  }
  double maxDeviation = 0;
  for (final Offset point in samples) {
    maxDeviation = math.max(maxDeviation, _distanceToLine(point, first, last));
  }
  if (maxDeviation / chord <= AppDrawingAssist.quickShapeLineTolerance) {
    return QuickShapeFit(QuickShapeKind.line, <Offset>[first, last]);
  }

  final List<Offset>? arc = _fitArc(samples);
  if (arc != null) {
    return QuickShapeFit(QuickShapeKind.arc, arc);
  }

  final List<Offset> corners = _simplify(samples, _cornerTolerance(samples));
  if (corners.length >= AppDrawingAssist.quickShapeMinPolylineVertices &&
      corners.length <= AppDrawingAssist.quickShapeMaxVertices &&
      _hugsCorners(samples, corners)) {
    return QuickShapeFit(QuickShapeKind.polyline, corners);
  }
  return null;
}

/// Ellipse, then rectangle/polygon.
QuickShapeFit? _fitClosed(List<Offset> samples) {
  final List<Offset>? ellipse = _fitEllipse(samples);
  if (ellipse != null) {
    return QuickShapeFit(QuickShapeKind.ellipse, ellipse);
  }

  final List<Offset> corners = _closedCorners(samples);
  if (corners.length < AppDrawingAssist.quickShapeMinPolygonVertices ||
      corners.length > AppDrawingAssist.quickShapeMaxVertices ||
      !_hugsCorners(samples, <Offset>[...corners, corners.first])) {
    return null;
  }
  if (corners.length == AppDrawingAssist.quickShapeRectangleVertices && _isAxisAligned(corners)) {
    final Rect bounds = _bounds(corners);
    return QuickShapeFit(QuickShapeKind.rectangle, <Offset>[
      bounds.topLeft,
      bounds.topRight,
      bounds.bottomRight,
      bounds.bottomLeft,
      bounds.topLeft,
    ]);
  }
  return QuickShapeFit(QuickShapeKind.polygon, <Offset>[...corners, corners.first]);
}

/// The circle through the stroke's ends and middle, drawn from end to end
/// through the middle, or null when the stroke does not hug that circle.
List<Offset>? _fitArc(List<Offset> samples) {
  final Offset a = samples.first;
  final Offset m = samples[samples.length ~/ AppMath.pair];
  final Offset b = samples.last;
  final Offset? center = _circumcenter(a, m, b);
  if (center == null) {
    return null;
  }
  final double radius = (a - center).distance;
  double totalDeviation = 0;
  for (final Offset point in samples) {
    totalDeviation += ((point - center).distance - radius).abs();
  }
  // Judged against the smaller of radius and chord: a near-collinear stroke
  // fits a huge circle whose radius would otherwise hide a large error.
  final double scale = math.min(radius, (b - a).distance);
  if (totalDeviation / samples.length / scale > AppDrawingAssist.quickShapeArcTolerance) {
    return null;
  }

  final double start = _angleOf(a - center);
  final double toEnd = _normalizeAngle(_angleOf(b - center) - start);
  final double toMiddle = _normalizeAngle(_angleOf(m - center) - start);
  // Sweep the way that passes through the middle of the stroke.
  final double sweep = toMiddle < toEnd ? toEnd : toEnd - _fullTurn;
  const int segments = AppDrawingAssist.quickShapeCurveSegments;
  return <Offset>[
    for (int i = AppMath.zero; i <= segments; i++) center + Offset.fromDirection(start + sweep * i / segments, radius),
  ];
}

/// A (rotated) ellipse fitted by principal axes, or null when the stroke
/// strays too far from it (a rectangle's corners, a triangle).
List<Offset>? _fitEllipse(List<Offset> samples) {
  Offset centroid = Offset.zero;
  for (final Offset point in samples) {
    centroid += point;
  }
  centroid /= samples.length.toDouble();

  double sxx = 0;
  double syy = 0;
  double sxy = 0;
  for (final Offset point in samples) {
    final Offset d = point - centroid;
    sxx += d.dx * d.dx;
    syy += d.dy * d.dy;
    sxy += d.dx * d.dy;
  }
  final double angle = math.atan2(sxy * AppMath.pair, sxx - syy) / AppMath.pair;
  final Offset u = Offset.fromDirection(angle);
  final Offset v = Offset.fromDirection(angle + math.pi / AppMath.pair);

  final List<double> us = <double>[for (final Offset p in samples) _dot(p - centroid, u)];
  final List<double> vs = <double>[for (final Offset p in samples) _dot(p - centroid, v)];
  final double minU = us.reduce(math.min);
  final double maxU = us.reduce(math.max);
  final double minV = vs.reduce(math.min);
  final double maxV = vs.reduce(math.max);
  final double radiusU = (maxU - minU) / AppMath.pair;
  final double radiusV = (maxV - minV) / AppMath.pair;
  if (radiusU <= 0 || radiusV <= 0) {
    return null;
  }
  final double midU = (maxU + minU) / AppMath.pair;
  final double midV = (maxV + minV) / AppMath.pair;
  final Offset center = centroid + u * midU + v * midV;

  double totalDeviation = 0;
  for (int i = AppMath.zero; i < samples.length; i++) {
    final double nu = (us[i] - midU) / radiusU;
    final double nv = (vs[i] - midV) / radiusV;
    totalDeviation += (math.sqrt(nu * nu + nv * nv) - AppMath.one).abs();
  }
  if (totalDeviation / samples.length > AppDrawingAssist.quickShapeEllipseTolerance) {
    return null;
  }

  const int segments = AppDrawingAssist.quickShapeCurveSegments;
  return <Offset>[
    for (int i = AppMath.zero; i <= segments; i++)
      center + u * (radiusU * math.cos(_fullTurn * i / segments)) + v * (radiusV * math.sin(_fullTurn * i / segments)),
  ];
}

/// Corners of a closed stroke, without the closing repeat.
///
/// The loop is first rotated to start at the point farthest from its centroid
/// (always a corner), so the arbitrary pen-down point never becomes a
/// spurious vertex in the middle of an edge.
List<Offset> _closedCorners(List<Offset> samples) {
  final List<Offset> loop = samples.sublist(AppMath.zero, samples.length - AppMath.one);
  Offset centroid = Offset.zero;
  for (final Offset point in loop) {
    centroid += point;
  }
  centroid /= loop.length.toDouble();
  int farthest = AppMath.zero;
  for (int i = AppMath.one; i < loop.length; i++) {
    if ((loop[i] - centroid).distance > (loop[farthest] - centroid).distance) {
      farthest = i;
    }
  }
  final List<Offset> rotated = <Offset>[
    ...loop.sublist(farthest),
    ...loop.sublist(AppMath.zero, farthest),
    loop[farthest],
  ];
  final List<Offset> corners = _simplify(rotated, _cornerTolerance(samples));
  return corners.sublist(AppMath.zero, corners.length - AppMath.one);
}

/// Whether every edge of the closed [corners] runs near an axis.
bool _isAxisAligned(List<Offset> corners) {
  const double tolerance = AppDrawingAssist.quickShapeAxisSnapDegrees * math.pi / AppMath.degreesPerHalfTurn;
  for (int i = AppMath.zero; i < corners.length; i++) {
    final Offset edge = corners[(i + AppMath.one) % corners.length] - corners[i];
    final double angle = math.atan2(edge.dy.abs(), edge.dx.abs());
    final double offAxis = math.min(angle, math.pi / AppMath.pair - angle);
    if (offAxis > tolerance) {
      return false;
    }
  }
  return true;
}

/// Whether [samples] stay close to the polyline through [corners]: true for
/// an angular stroke, false for a smooth curve the corners only approximate.
bool _hugsCorners(List<Offset> samples, List<Offset> corners) {
  double total = 0;
  for (final Offset point in samples) {
    double nearest = double.infinity;
    for (int i = AppMath.one; i < corners.length; i++) {
      nearest = math.min(nearest, _distanceToSegment(point, corners[i - AppMath.one], corners[i]));
    }
    total += nearest;
  }
  return total / samples.length <= _diagonal(samples) * AppDrawingAssist.quickShapeCornerFitTolerance;
}

/// Douglas–Peucker simplification of an open polyline, keeping both ends.
List<Offset> _simplify(List<Offset> points, double tolerance) {
  final List<bool> keep = List<bool>.filled(points.length, false);
  keep[AppMath.zero] = true;
  keep[points.length - AppMath.one] = true;
  final List<(int, int)> spans = <(int, int)>[(AppMath.zero, points.length - AppMath.one)];
  while (spans.isNotEmpty) {
    final (int start, int end) = spans.removeLast();
    double farthestDistance = 0;
    int farthest = -AppMath.one;
    for (int i = start + AppMath.one; i < end; i++) {
      final double distance = _distanceToSegment(points[i], points[start], points[end]);
      if (distance > farthestDistance) {
        farthestDistance = distance;
        farthest = i;
      }
    }
    if (farthest >= AppMath.zero && farthestDistance > tolerance) {
      keep[farthest] = true;
      spans
        ..add((start, farthest))
        ..add((farthest, end));
    }
  }
  return <Offset>[
    for (int i = AppMath.zero; i < points.length; i++)
      if (keep[i]) points[i],
  ];
}

/// The corner-detection tolerance for a stroke: a fraction of its size.
double _cornerTolerance(List<Offset> samples) => _diagonal(samples) * AppDrawingAssist.quickShapeCornerTolerance;

/// The length of the bounding-box diagonal of [points].
double _diagonal(List<Offset> points) {
  final Rect bounds = _bounds(points);
  return math.sqrt(bounds.width * bounds.width + bounds.height * bounds.height);
}

/// Re-samples [stroke] (of total [length]) to [count] evenly spaced points.
List<Offset> _resample(List<Offset> stroke, double length, int count) {
  final double step = length / (count - AppMath.one);
  final List<Offset> result = <Offset>[stroke.first];
  double carried = 0;
  for (int i = AppMath.one; i < stroke.length && result.length < count; i++) {
    Offset from = stroke[i - AppMath.one];
    final Offset to = stroke[i];
    double segment = (to - from).distance;
    while (carried + segment >= step && result.length < count) {
      final double t = (step - carried) / segment;
      from = Offset.lerp(from, to, t)!;
      result.add(from);
      segment = (to - from).distance;
      carried = 0;
    }
    carried += segment;
  }
  while (result.length < count) {
    result.add(stroke.last);
  }
  return result;
}

/// The total length of the polyline through [points].
double _pathLength(List<Offset> points) {
  double length = 0;
  for (int i = AppMath.one; i < points.length; i++) {
    length += (points[i] - points[i - AppMath.one]).distance;
  }
  return length;
}

/// The bounding box of [points].
Rect _bounds(List<Offset> points) {
  double left = points.first.dx;
  double right = left;
  double top = points.first.dy;
  double bottom = top;
  for (final Offset point in points) {
    left = math.min(left, point.dx);
    right = math.max(right, point.dx);
    top = math.min(top, point.dy);
    bottom = math.max(bottom, point.dy);
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// The center of the circle through [a], [b] and [c], or null when they are
/// (nearly) collinear.
Offset? _circumcenter(Offset a, Offset b, Offset c) {
  final double d = AppMath.pair * (a.dx * (b.dy - c.dy) + b.dx * (c.dy - a.dy) + c.dx * (a.dy - b.dy));
  if (d.abs() < _epsilon) {
    return null;
  }
  final double a2 = a.distanceSquared;
  final double b2 = b.distanceSquared;
  final double c2 = c.distanceSquared;
  return Offset(
    (a2 * (b.dy - c.dy) + b2 * (c.dy - a.dy) + c2 * (a.dy - b.dy)) / d,
    (a2 * (c.dx - b.dx) + b2 * (a.dx - c.dx) + c2 * (b.dx - a.dx)) / d,
  );
}

/// Perpendicular distance from [point] to the infinite line through [a]–[b].
double _distanceToLine(Offset point, Offset a, Offset b) {
  final Offset direction = b - a;
  final double length = direction.distance;
  if (length == 0) {
    return (point - a).distance;
  }
  return _cross(direction, point - a).abs() / length;
}

/// Distance from [point] to the segment [a]–[b].
double _distanceToSegment(Offset point, Offset a, Offset b) {
  final Offset direction = b - a;
  final double lengthSquared = direction.distanceSquared;
  if (lengthSquared == 0) {
    return (point - a).distance;
  }
  final double t = (_dot(point - a, direction) / lengthSquared).clamp(0.0, AppMath.one.toDouble());
  return (point - (a + direction * t)).distance;
}

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

double _cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;

double _angleOf(Offset vector) => math.atan2(vector.dy, vector.dx);

/// [angle] wrapped into [0, 2π).
double _normalizeAngle(double angle) {
  final double wrapped = angle % _fullTurn;
  return wrapped < 0 ? wrapped + _fullTurn : wrapped;
}

const double _fullTurn = math.pi * AppMath.pair;

/// Below this a circumcenter determinant means collinear points.
const double _epsilon = 1e-9;
