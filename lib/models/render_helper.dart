import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/stylus_pressure.dart';
import 'package:fpaint/models/brush_grain.dart';
import 'package:fpaint/models/brush_hatch.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/halftone_fill.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/models/hatch_marks_renderer.dart';
import 'package:fpaint/models/hatch_pattern.dart';
import 'package:fpaint/models/text_object.dart';

/// Renders a pencil stroke on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [positions] parameter is the ordered list of stroke points.
/// The [brush] parameter is the brush to use for the stroke.
void renderPencilStroke(
  Canvas canvas,
  List<Offset> positions,
  MyBrush brush,
) {
  final Paint paint = _roundStrokePaint(brush.size)
    ..color = brush.color
    ..blendMode = BlendMode.src;
  _renderFreehandStroke(canvas, positions, paint);
}

/// Renders a pencil eraser stroke on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [positions] parameter is the ordered list of stroke points.
/// The [brush] parameter is the brush to use for the stroke.
void renderPencilEraserStroke(
  Canvas canvas,
  List<Offset> positions,
  MyBrush brush,
) {
  final Paint paint = _roundStrokePaint(brush.size)..blendMode = BlendMode.clear;
  _renderFreehandStroke(canvas, positions, paint);
}

/// Draws a freehand stroke as a sequence of independent round-capped segments.
///
/// Each consecutive pair of [positions] is stroked as its own line; the round
/// caps overlap at shared vertices to form continuous round joins, so the result
/// is visually equivalent to one connected path. Crucially, the segments
/// partition the polyline and never overlap-redraw, so drawing them in batches —
/// as the live-preview accumulator does, folding each new segment into a cached
/// image — is byte-identical to drawing the whole stroke at once. That identity
/// is what keeps the in-progress preview matching the committed render.
void _renderFreehandStroke(
  Canvas canvas,
  List<Offset> positions,
  Paint paint,
) {
  if (positions.isEmpty) {
    return;
  }

  if (positions.length == AppMath.one) {
    // A single tap is a dot: a degenerate round-capped segment.
    canvas.drawPath(
      Path()
        ..moveTo(positions.first.dx, positions.first.dy)
        ..lineTo(positions.first.dx, positions.first.dy),
      paint,
    );
    return;
  }

  for (int i = AppMath.one; i < positions.length; i++) {
    canvas.drawLine(positions[i - AppMath.one], positions[i], paint);
  }
}

/// Renders a rectangle on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [p1] parameter is the top-left point of the rectangle.
/// The [p2] parameter is the bottom-right point of the rectangle.
/// The [brush] parameter is the brush to use for the stroke.
/// The [fillColor] parameter is the fill color of the rectangle.
void renderRectangle(
  Canvas canvas,
  Offset p1,
  Offset p2,
  MyBrush brush,
  Color fillColor,
) {
  // Draw the base rectangle, then the outline around it.
  final Rect rect = Rect.fromPoints(p1, p2);
  canvas.drawRect(rect, Paint()..color = fillColor);
  _strokeOutlineWithBrush(canvas, Path()..addRect(rect), brush);
}

/// Renders a circle on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [p1] parameter is one point on the circle.
/// The [p2] parameter is another point on the circle.
/// The [brush] parameter is the brush to use for the stroke.
/// The [fillColor] parameter is the fill color of the circle.
void renderCircle(
  Canvas canvas,
  Offset p1,
  Offset p2,
  MyBrush brush,
  Color fillColor,
) {
  final double radius = (p1 - p2).distance / AppMath.pair;
  final Offset center = Offset(
    (p1.dx + p2.dx) / AppMath.pair,
    (p1.dy + p2.dy) / AppMath.pair,
  );
  canvas.drawCircle(center, radius, Paint()..color = fillColor);
  _strokeOutlineWithBrush(canvas, Path()..addOval(Rect.fromCircle(center: center, radius: radius)), brush);
}

/// Renders a path on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [positions] parameter is the list of points that make up the path.
/// The [brush] parameter is the brush to use for the stroke.
/// The optional [pressures] (normalized pen pressure per point, parallel to
/// [positions]) makes a solid or soft stroke vary its width along its length;
/// patterned styles keep a constant width.
void renderPath(
  Canvas canvas,
  List<Offset> positions,
  MyBrush brush, {
  List<double>? pressures,
}) {
  if (pressures != null &&
      pressures.length == positions.length &&
      positions.isNotEmpty &&
      (brush.style == BrushStyle.solid || brush.style == BrushStyle.soft)) {
    _renderPressurePath(canvas, positions, pressures, brush);
    return;
  }

  final Path path = Path()
    ..moveTo(
      positions.first.dx,
      positions.first.dy,
    );
  for (final Offset position in positions) {
    path.lineTo(position.dx, position.dy);
  }
  // Round the joins between segments. The default StrokeJoin.miter extends the
  // outer edge to a point at every vertex, so a curved gesture (a polyline of
  // many short segments) sprouts sharp triangles wherever the direction turns.
  _strokeOutlineWithBrush(canvas, path, brush, strokeJoin: StrokeJoin.round);
}

/// Draws a pressure-sensitive solid or soft brush stroke whose width follows
/// the pen pressure at each point, scaled by [pressureWidthFactor] around the
/// set brush size, as one filled [pressureStrokeOutline].
void _renderPressurePath(
  Canvas canvas,
  List<Offset> positions,
  List<double> pressures,
  MyBrush brush,
) {
  final Paint paint = Paint()
    ..color = brush.color
    ..style = PaintingStyle.fill;
  if (brush.style == BrushStyle.soft) {
    paint.maskFilter = MaskFilter.blur(BlurStyle.normal, softStrokeBlurSigma(brush.size));
  }
  canvas.drawPath(pressureStrokeOutline(positions, pressures, brush.size), paint);
}

/// Builds the filled outline of a variable-width stroke through [positions]:
/// a disc at every point (radius from its [pressures] sample) joined by a
/// trapezoid per segment, so the width tapers smoothly between samples.
///
/// Everything is wound the same way (screen-clockwise) under
/// [PathFillType.nonZero], so the overlapping pieces union into one shape.
/// Drawn with a single [Canvas.drawPath], a translucent colour covers the
/// stroke evenly and the per-frame cost stays one draw call however long the
/// stroke grows.
Path pressureStrokeOutline(List<Offset> positions, List<double> pressures, double brushSize) {
  final Path outline = Path()..fillType = PathFillType.nonZero;
  final List<double> radii = <double>[
    for (final double pressure in pressures) pressureStrokeWidth(brushSize, pressure) / AppMath.pair,
  ];

  for (int i = AppMath.zero; i < positions.length; i++) {
    _addClockwiseDisc(outline, positions[i], radii[i]);
    if (i == AppMath.zero) {
      continue;
    }
    final Offset from = positions[i - AppMath.one];
    final Offset to = positions[i];
    final Offset delta = to - from;
    final double length = delta.distance;
    if (length <= Tolerance.defaultTolerance.distance) {
      continue;
    }
    final Offset normal = Offset(-delta.dy / length, delta.dx / length);
    _addClockwisePolygon(outline, <Offset>[
      from + normal * radii[i - AppMath.one],
      to + normal * radii[i],
      to - normal * radii[i],
      from - normal * radii[i - AppMath.one],
    ]);
  }
  return outline;
}

/// Adds a disc of [radius] at [center] wound screen-clockwise (two positive
/// half-turn arcs; positive sweeps run clockwise in y-down canvas space).
void _addClockwiseDisc(Path path, Offset center, double radius) {
  final Rect rect = Rect.fromCircle(center: center, radius: radius);
  path.arcTo(rect, AppMath.zero.toDouble(), math.pi, true);
  path.arcTo(rect, math.pi, math.pi, false);
  path.close();
}

/// Adds the convex polygon [points] wound screen-clockwise, reversing them when
/// their signed (shoelace) area says they run the other way.
void _addClockwisePolygon(Path path, List<Offset> points) {
  double doubledArea = AppMath.zero.toDouble();
  for (int i = AppMath.zero; i < points.length; i++) {
    final Offset a = points[i];
    final Offset b = points[(i + AppMath.one) % points.length];
    doubledArea += a.dx * b.dy - b.dx * a.dy;
  }
  // In y-down canvas space a positive shoelace area is screen-clockwise.
  final List<Offset> ordered = doubledArea >= AppMath.zero ? points : points.reversed.toList();
  path.addPolygon(ordered, true);
}

/// Renders a line on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [p1] parameter is the starting point of the line.
/// The [p2] parameter is the ending point of the line.
/// The [brush] parameter is the brush to use for the stroke.
void renderLine(
  Canvas canvas,
  Offset p1,
  Offset p2,
  MyBrush brush,
) {
  _strokeOutlineWithBrush(
    canvas,
    Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy),
    brush,
  );
}

/// Builds a fresh round-capped stroke [Paint] of [strokeWidth].
Paint _roundStrokePaint(double strokeWidth) {
  return Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = strokeWidth;
}

/// Strokes [path] in [brush]'s colour, size and style (dash, hatch, soft, …)
/// with a fresh round-capped paint joined by [strokeJoin].
void _strokeOutlineWithBrush(
  Canvas canvas,
  Path path,
  MyBrush brush, {
  StrokeJoin strokeJoin = StrokeJoin.miter,
}) {
  final Paint paint = _roundStrokePaint(brush.size)
    ..color = brush.color
    ..strokeJoin = strokeJoin;
  drawPathWithBrushStyle(canvas, paint, path, brush.style, brush.size, hatch: brush.hatch, marks: brush.marks);
}

/// Renders a region on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [path] parameter is the path to render.
/// The [fillColor] parameter is the fill color of the region.
/// The [gradient] parameter is the gradient to use for the fill.
/// The [hatchPattern] parameter, when set on a solid fill, draws the region as
/// canvas-locked hatch lines in [fillColor] instead of a flat fill. It is
/// ignored for gradient fills and falls back to a flat fill until the hatch
/// tile is ready (see [BrushHatch.prewarm]).
void renderRegion(
  Canvas canvas,
  Path path,
  Color? fillColor,
  Gradient? gradient,
  HalftoneFill? halftoneFill, {
  HatchPattern? hatchPattern,
}) {
  final bool shouldRenderHalftone =
      halftoneFill != null &&
      halftoneFill.maxDotSizeFactor.clamp(AppMath.zero.toDouble(), AppVisual.full) > AppMath.zero;

  if (shouldRenderHalftone) {
    _renderHalftoneRegion(canvas, path, gradient, halftoneFill);
    return;
  }

  final Paint paint = Paint();
  if (gradient != null) {
    paint.shader = gradient.createShader(path.getBounds());
  } else {
    paint.color = fillColor!;
    if (hatchPattern != null) {
      applyHatchPaint(paint, hatchPattern);
    }
  }
  paint.style = PaintingStyle.fill;
  canvas.drawPath(path, paint);
}

/// Turns [paint] into a canvas-locked hatch mask tinted with its current colour.
///
/// The hatch tile is sampled in canvas space (repeating, rotated to the pattern
/// angle) and `srcIn` tints its white line texels with the paint colour, so the
/// result alpha is `color.alpha × lineCoverage`. Returns false — leaving the
/// paint untouched, i.e. a solid fallback — until the tile has been generated.
bool applyHatchPaint(Paint paint, HatchPattern pattern) {
  final ui.ImageShader? shader = BrushHatch.instance.shaderFor(pattern);
  if (shader == null) {
    return false;
  }
  paint.shader = shader;
  paint.colorFilter = ColorFilter.mode(paint.color, BlendMode.srcIn);
  return true;
}

/// Renders a two-color halftone fill clipped to [path].
void _renderHalftoneRegion(
  Canvas canvas,
  Path path,
  Gradient? gradient,
  HalftoneFill halftoneFill,
) {
  final Rect bounds = path.getBounds();
  if (bounds.isEmpty) {
    return;
  }

  final Paint backgroundPaint = Paint()
    ..color = halftoneFill.backgroundColor
    ..style = PaintingStyle.fill;
  canvas.drawPath(path, backgroundPaint);

  final Paint dotPaint = Paint()
    ..color = halftoneFill.dotColor
    ..style = PaintingStyle.fill;

  final double spacing = resolveHalftoneSpacing(bounds);
  final double halfSpacing = spacing * AppVisual.half;
  final double maxDotRadius =
      spacing *
      AppHalftone.maxDotRadiusFactor *
      halftoneFill.maxDotSizeFactor.clamp(AppMath.zero.toDouble(), AppVisual.full);

  if (maxDotRadius <= AppMath.zero) {
    return;
  }

  canvas.save();
  canvas.clipPath(path, doAntiAlias: true);

  int rowIndex = AppMath.zero;
  for (double y = bounds.top + halfSpacing; y < bounds.bottom; y += spacing) {
    final double rowOffset = rowIndex.isOdd ? halfSpacing : AppMath.zero.toDouble();
    for (double x = bounds.left + halfSpacing + rowOffset; x < bounds.right; x += spacing) {
      final Offset point = Offset(x, y);
      final double intensity = _halftoneIntensityAt(
        point: point,
        bounds: bounds,
        gradient: gradient,
      );
      if (intensity < AppHalftone.minDotIntensity) {
        continue;
      }

      canvas.drawCircle(point, maxDotRadius * intensity, dotPaint);
    }
    rowIndex += AppMath.one;
  }

  canvas.restore();
}

/// Resolves halftone spacing while capping total dot work for large regions.
double resolveHalftoneSpacing(Rect bounds) {
  final double boundsArea = bounds.width * bounds.height;
  if (boundsArea <= AppMath.zero) {
    return AppHalftone.dotSpacing;
  }

  final double minimumSpacing = math.sqrt(boundsArea / AppHalftone.maxRenderDotCount);
  return math.max(AppHalftone.dotSpacing, minimumSpacing);
}

/// Samples the halftone intensity at [point] from the region's fill geometry.
double _halftoneIntensityAt({
  required Offset point,
  required Rect bounds,
  required Gradient? gradient,
}) {
  if (gradient == null) {
    return AppVisual.full;
  }

  if (gradient case final LinearGradient linearGradient) {
    final Offset beginPoint = _alignmentToPoint(
      bounds,
      linearGradient.begin.resolve(TextDirection.ltr),
    );
    final Offset endPoint = _alignmentToPoint(
      bounds,
      linearGradient.end.resolve(TextDirection.ltr),
    );
    final Offset axis = endPoint - beginPoint;
    final double axisLengthSquared = (axis.dx * axis.dx) + (axis.dy * axis.dy);
    if (axisLengthSquared <= AppMath.zero) {
      return AppVisual.full;
    }

    final Offset delta = point - beginPoint;
    final double projection = ((delta.dx * axis.dx) + (delta.dy * axis.dy)) / axisLengthSquared;
    return projection.clamp(AppMath.zero.toDouble(), AppVisual.full);
  }

  if (gradient case final RadialGradient radialGradient) {
    final Offset centerPoint = _alignmentToPoint(
      bounds,
      radialGradient.center.resolve(TextDirection.ltr),
    );
    final double radius = radialGradient.radius.abs() * bounds.width;
    if (radius <= AppMath.zero) {
      return AppVisual.full;
    }

    return ((point - centerPoint).distance / radius).clamp(AppMath.zero.toDouble(), AppVisual.full);
  }

  return AppVisual.full;
}

/// Converts a gradient [alignment] into an absolute point inside [bounds].
Offset _alignmentToPoint(Rect bounds, Alignment alignment) {
  final double halfWidth = bounds.width * AppVisual.half;
  final double halfHeight = bounds.height * AppVisual.half;
  return Offset(
    bounds.left + ((alignment.x + AppVisual.full) * halfWidth),
    bounds.top + ((alignment.y + AppVisual.full) * halfHeight),
  );
}

/// Renders a region erase on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [path] parameter is the path to render.
void renderRegionErase(Canvas canvas, Path path) {
  final Paint paint = Paint();
  paint.color = const Color(0x00000000);
  paint.blendMode = BlendMode.clear;
  paint.style = PaintingStyle.fill;
  canvas.drawPath(path, paint);
}

/// Renders an image on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [topLeftPosition] parameter is the top-left position of the image.
/// The [image] parameter is the image to render.
void renderImage(
  Canvas canvas,
  Offset topLeftPosition,
  ui.Image image,
) {
  canvas.drawImage(image, topLeftPosition, Paint()..filterQuality = FilterQuality.medium);
}

/// The Gaussian blur sigma applied to a soft ("airbrush") stroke of [brushSize].
double softStrokeBlurSigma(double brushSize) => brushSize * AppStroke.softBlurSigmaFactor;

/// How far a soft ("airbrush") stroke of [brushSize] paints beyond its nominal
/// half-width, once the Gaussian feather is included. Used to size export/cache
/// bounds so the soft edge is not clipped.
double softStrokeOutset(double brushSize) =>
    brushSize * AppVisual.half + softStrokeBlurSigma(brushSize) * AppStroke.softBlurExtentSigmas;

/// How far a stroke of [brush] can paint from its path. Kept beside
/// [drawPathWithBrushStyle], whose drawing it bounds: export and storage crop
/// to it, so a style that paints further must say so here.
double brushStrokeOutset(MyBrush brush) {
  return switch (brush.style) {
    BrushStyle.slash => brush.size * AppStroke.dashWidthFactor * AppVisual.half,
    // The Gaussian feather paints beyond the nominal half-width.
    BrushStyle.soft => softStrokeOutset(brush.size),
    // Marks fan out from the path by their full length.
    BrushStyle.hatchMarks => hatchMarksOutset(brush.size, brush.marks),
    // Grain and hatch mask a solid stroke, so they stay within the nominal
    // half-width.
    BrushStyle.solid ||
    BrushStyle.dash ||
    BrushStyle.dotted ||
    BrushStyle.dashDot ||
    BrushStyle.grain ||
    BrushStyle.hatch ||
    BrushStyle.crossHatch => brush.size * AppVisual.half,
  };
}

/// Returns [base] with its crossing set by [brushStyle]: crossed only for
/// [BrushStyle.crossHatch]. The single source of truth for which hatch tile a
/// hatch style samples.
HatchPattern hatchPatternForStyle(BrushStyle brushStyle, [HatchPattern base = const HatchPattern()]) {
  return base.copyWith(crossed: brushStyle == BrushStyle.crossHatch);
}

/// Starts generating the async texture tile [brushStyle] samples, or returns
/// null when the style draws without one. Mirrors the tiles
/// [drawPathWithBrushStyle] reads, so callers can repaint once it is ready.
Future<void>? prewarmBrushStyleTextures(BrushStyle brushStyle, [HatchPattern hatch = const HatchPattern()]) {
  return switch (brushStyle) {
    BrushStyle.grain => BrushGrain.instance.prewarm(),
    BrushStyle.hatch || BrushStyle.crossHatch => BrushHatch.instance.prewarm(hatchPatternForStyle(brushStyle, hatch)),
    _ => null,
  };
}

/// Draws a path with a brush style.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [paint] parameter is the paint to use for the stroke.
/// The [path] parameter is the path to draw.
/// The [brushStyle] parameter is the brush style to use.
/// The [brushSize] parameter is the brush size to use.
/// The [hatch] parameter is the line geometry for the hatch styles; whether the
/// lines are crossed comes from [brushStyle], not from [hatch].
/// The [marks] parameter is the mark geometry for [BrushStyle.hatchMarks].
void drawPathWithBrushStyle(
  Canvas canvas,
  Paint paint,
  Path path,
  BrushStyle brushStyle,
  double brushSize, {
  HatchPattern hatch = const HatchPattern(),
  HatchMarks marks = const HatchMarks(),
}) {
  switch (brushStyle) {
    case BrushStyle.solid:
      canvas.drawPath(path, paint);
    case BrushStyle.hatchMarks:
      drawPathHatchMarks(canvas, path, paint.color, brushSize, marks);
    case BrushStyle.hatch:
    case BrushStyle.crossHatch:
      // The stroke is a mask over a stationary line field, so overlapping
      // strokes build one coherent hatch instead of doubling up. Falls back to
      // a solid stroke until the async tile is ready.
      applyHatchPaint(paint, hatchPatternForStyle(brushStyle, hatch));
      canvas.drawPath(path, paint);
    case BrushStyle.soft:
      // Feather the stroke edges into a soft "airbrush" falloff. The paint is
      // built fresh per render call, so setting the mask filter on it is safe.
      paint.maskFilter = MaskFilter.blur(BlurStyle.normal, softStrokeBlurSigma(brushSize));
      canvas.drawPath(path, paint);
    case BrushStyle.grain:
      // Modulate the stroke by a repeating paper-grain texture so it reads as a
      // pencil. The tile is sampled in canvas space (identity matrix) so the
      // grain stays paper-locked; srcIn tints white noise-alpha to the brush
      // colour (result alpha = brushColor.alpha * grainAlpha). Falls back to a
      // solid stroke until the async tile is ready.
      final ui.Image? grainTile = BrushGrain.instance.tile;
      if (grainTile != null) {
        final Color grainColor = paint.color;
        paint.shader = ui.ImageShader(
          grainTile,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.identity().storage,
        );
        paint.colorFilter = ColorFilter.mode(grainColor, BlendMode.srcIn);
      }
      canvas.drawPath(path, paint);
    case BrushStyle.dash:
      drawPathDash(
        path,
        canvas,
        paint,
        brushSize * AppStroke.dashWidthFactor,
        brushSize * AppStroke.dashGapFactor,
      );
    case BrushStyle.dotted:
      _drawPathDots(
        path,
        canvas,
        paint,
        brushSize,
      );
    case BrushStyle.dashDot:
      _drawPathDashDot(
        path,
        canvas,
        paint,
        brushSize,
        dotCount: 1,
      );
    case BrushStyle.slash:
      _drawPathSlashes(
        path,
        canvas,
        paint,
        brushSize,
      );
  }
}

/// Draws a dashed path.
///
/// The [path] parameter is the path to draw.
/// The [canvas] parameter is the canvas to draw on.
/// The [paint] parameter is the paint to use for the stroke.
/// The [dashWidth] parameter is the width of the dashes.
/// The [dashGap] parameter is the gap between the dashes.
void drawPathDash(
  Path path,
  Canvas canvas,
  Paint paint,
  double dashWidth,
  double dashGap,
) {
  final Path dashedPath = createDashedPath(
    path,
    dashWidth: dashWidth,
    dashGap: dashGap,
  );
  canvas.drawPath(dashedPath, paint);
}

/// Creates a dashed path from a source path.
///
/// The [source] parameter is the path to create the dashed path from.
/// The [dashWidth] parameter is the width of the dashes.
/// The [dashGap] parameter is the gap between the dashes.
/// The [phase] parameter is how far along each contour the first dash starts
/// (animate it to make the dashes "march").
Path createDashedPath(
  Path source, {
  required double dashWidth,
  required double dashGap,
  double phase = 0.0,
}) {
  return createDashedPathFromMetrics(
    source.computeMetrics(),
    dashWidth: dashWidth,
    dashGap: dashGap,
    phase: phase,
  );
}

/// Same as [createDashedPath], but walks precomputed [metrics] so animated
/// callers (marching ants) measure a static path once instead of every tick.
Path createDashedPathFromMetrics(
  Iterable<ui.PathMetric> metrics, {
  required double dashWidth,
  required double dashGap,
  double phase = 0.0,
}) {
  final Path dashedPath = Path();
  for (final ui.PathMetric pathMetric in metrics) {
    double distance = phase;
    while (distance < pathMetric.length) {
      final double nextDashLength = distance + dashWidth;
      dashedPath.addPath(
        pathMetric.extractPath(
          distance,
          nextDashLength.clamp(0.0, pathMetric.length),
        ),
        Offset.zero,
      );
      distance = nextDashLength + dashGap;
    }
  }
  return dashedPath;
}

/// Draws [path] as dashes of [dashLength] that alternate between
/// [firstPaint] and [secondPaint], each followed by [gap].
///
/// The [firstPaint] dashes start [phase] along each contour; the
/// [secondPaint] dashes are shifted by one dash-plus-gap so the two tones
/// interleave. With a zero [gap] they read as one continuous two-tone line.
void drawTwoToneDashedPath(
  Canvas canvas,
  Path path, {
  required double dashLength,
  required Paint firstPaint,
  required Paint secondPaint,
  double gap = 0.0,
  double phase = 0.0,
}) {
  final double period = dashLength + gap;
  final double sameToneGap = period + gap;
  canvas.drawPath(
    createDashedPath(path, dashWidth: dashLength, dashGap: sameToneGap, phase: phase),
    firstPaint,
  );
  canvas.drawPath(
    createDashedPath(path, dashWidth: dashLength, dashGap: sameToneGap, phase: phase + period),
    secondPaint,
  );
}

/// Draws circular dots along a [path].
///
/// Each dot is a filled circle with radius equal to half the stroke width.
void _drawPathDots(
  Path path,
  Canvas canvas,
  Paint paint,
  double brushSize,
) {
  final double radius = paint.strokeWidth / AppMath.pair;
  final double gap = brushSize * AppStroke.dashGapFactor;
  final Paint dotPaint = Paint()
    ..color = paint.color
    ..style = PaintingStyle.fill;

  _forEachPositionAlongPath(path, gap, (Offset position) => canvas.drawCircle(position, radius, dotPaint));
}

/// Calls [visit] with the position every [gap] along each contour of [path],
/// starting at each contour's beginning.
void _forEachPositionAlongPath(Path path, double gap, void Function(Offset) visit) {
  for (final ui.PathMetric metric in path.computeMetrics()) {
    double distance = AppMath.zero.toDouble();
    while (distance < metric.length) {
      final ui.Tangent? tangent = metric.getTangentForOffset(distance);
      if (tangent != null) {
        visit(tangent.position);
      }
      distance += gap;
    }
  }
}

/// Draws a dash-dot pattern on [canvas].
///
/// Each cycle consists of one dash followed by [dotCount] dots,
/// separated by gaps proportional to [brushSize].
void _drawPathDashDot(
  Path path,
  Canvas canvas,
  Paint paint,
  double brushSize, {
  required int dotCount,
}) {
  final double dashWidth = brushSize * AppStroke.dashWidthFactor;
  final double radius = paint.strokeWidth / AppMath.pair;
  final double gap = brushSize * AppStroke.dashGapFactor;
  final Paint dotPaint = Paint()
    ..color = paint.color
    ..style = PaintingStyle.fill;

  final Path dashPath = Path();
  for (final ui.PathMetric metric in path.computeMetrics()) {
    double distance = 0.0;
    while (distance < metric.length) {
      // Dash segment
      final double dashEnd = (distance + dashWidth).clamp(0.0, metric.length);
      dashPath.addPath(metric.extractPath(distance, dashEnd), Offset.zero);
      distance = dashEnd + gap;

      // Dot segments (circles)
      for (int i = 0; i < dotCount && distance < metric.length; i++) {
        final ui.Tangent? tangent = metric.getTangentForOffset(distance);
        if (tangent != null) {
          canvas.drawCircle(tangent.position, radius, dotPaint);
        }
        distance += gap;
      }
    }
  }
  canvas.drawPath(dashPath, paint);
}

/// Draws forward-slash marks along a [path].
///
/// Each slash is a short line segment perpendicular-ish to the path direction,
/// spaced evenly along the path.
void _drawPathSlashes(
  Path path,
  Canvas canvas,
  Paint paint,
  double brushSize,
) {
  final double slashLength = paint.strokeWidth * AppStroke.dashWidthFactor;
  final double gap = brushSize * AppStroke.dashGapFactor;
  final double halfSlash = slashLength / AppMath.pair;

  _forEachPositionAlongPath(path, gap, (Offset center) {
    // Draw a forward slash (/) — tilted line from bottom-left to top-right
    canvas.drawLine(
      Offset(center.dx - halfSlash, center.dy + halfSlash),
      Offset(center.dx + halfSlash, center.dy - halfSlash),
      paint,
    );
  });
}

/// Renders text on the canvas.
///
/// The [canvas] parameter is the canvas to draw on.
/// The [textObject] parameter is the text object to render.
void renderText(
  Canvas canvas,
  TextObject textObject,
) {
  if (textObject.text.isEmpty) {
    return; // Don't render empty or placeholder text
  }

  final ui.Paragraph paragraph = textObject.layoutParagraph();

  canvas.drawParagraph(paragraph, textObject.position);
}
