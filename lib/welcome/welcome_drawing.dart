import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart' show Curves, Interval;
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/welcome/welcome_constants.dart';
import 'package:fpaint/welcome/welcome_palette.dart';
import 'package:fpaint/welcome/welcome_step.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// The welcome painting: a mountain lake in the light of the visitor's time of
/// day, signed with the time.
class WelcomeDrawing {
  /// Composes the painting for [moment], with the time as [localeName] writes
  /// it.
  WelcomeDrawing({required DateTime moment, required String localeName}) {
    final WelcomePalette palette = WelcomePalette.at(moment);
    final Offset light = Offset(WelcomeStyle.lightX, palette.lightHeight);
    final Path peaks = parseStrokes(welcomePeaks);

    _add(
      tool: ToolKind.brush,
      until: WelcomeStyle.skyEnd,
      strokes: _zigzag(_sky, WelcomeStyle.wideBrush),
      paint: _washPaint(_sky, <Color>[palette.skyTop, palette.skyMiddle, palette.skyBottom]),
      shape: Path()..addRect(_sky),
    );
    _addShape(
      Path()..addOval(Rect.fromCircle(center: light, radius: WelcomeStyle.lightRadius)),
      color: palette.light,
      until: WelcomeStyle.lightEnd,
      glow: _glowPaint(palette.light),
    );
    _add(
      tool: ToolKind.brush,
      until: WelcomeStyle.cloudsEnd,
      strokes: parseStrokes(welcomeCloudStrokes),
      paint: _linePaint(palette.cloud, WelcomeStyle.cloudBrush)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, WelcomeStyle.cloudBlur),
    );
    _addShape(parseStrokes(welcomeFarRidge), color: palette.farRidge, until: WelcomeStyle.farRidgeEnd);
    _addShape(peaks, color: palette.peak, until: WelcomeStyle.peaksEnd);
    _addShape(parseStrokes(welcomeLitFaces), color: palette.litFace, until: WelcomeStyle.litFacesEnd);
    _addShape(parseStrokes(welcomeSnow), color: palette.snow, until: WelcomeStyle.snowEnd);
    _add(
      tool: ToolKind.brush,
      until: WelcomeStyle.lakeEnd,
      strokes: _zigzag(_lake, WelcomeStyle.wideBrush),
      shape: Path()..addRect(_lake),
      paint: _washPaint(_lake, <Color>[palette.lakeTop, palette.lakeBottom]),
    );
    _addShape(
      _reflected(peaks),
      color: palette.peak.withValues(alpha: WelcomeStyle.reflectionOpacity),
      until: WelcomeStyle.reflectionEnd,
      tool: ToolKind.smudge,
    );
    _addShape(_treeLine(), color: palette.trees, until: WelcomeStyle.treesEnd);
    // The eraser lifts the light on the water back out to white paper.
    _add(
      tool: ToolKind.eraser,
      until: WelcomeStyle.glintsEnd,
      strokes: parseStrokes(welcomeGlints),
      paint: _linePaint(AppColors.white, WelcomeStyle.glintWidth),
    );
    _add(
      tool: ToolKind.pencil,
      until: WelcomeStyle.birdsEnd,
      strokes: parseStrokes(welcomeBirds),
      paint: _linePaint(palette.trees, WelcomeStyle.pencilWidth),
    );
    _add(
      tool: ToolKind.pencil,
      until: WelcomeStyle.signatureEnd,
      strokes: _signature(DateFormat.jm(localeName).format(moment)),
      paint: _linePaint(palette.snow, WelcomeStyle.pencilWidth),
    );
  }

  /// The parts of the painting, in the order they are painted.
  final List<WelcomeStep> steps = <WelcomeStep>[];

  final Map<WelcomeStep, Paint> _glows = <WelcomeStep, Paint>{};

  static final Rect _bounds = Offset.zero & WelcomeStyle.artworkSize;
  static final Rect _lake = Rect.fromLTRB(0, WelcomeStyle.horizon, _bounds.right, _bounds.bottom);
  static final Rect _sky = Rect.fromLTRB(0, 0, _bounds.right, WelcomeStyle.horizon);

  /// The step being painted at [progress], or null once the painting is done.
  WelcomeStep? activeStepAt(double progress) {
    for (final WelcomeStep step in steps) {
      if (step.isActiveAt(progress)) {
        return step;
      }
    }
    return null;
  }

  /// Paints, in artwork units, everything done by [progress].
  void paintAt(Canvas canvas, double progress) {
    canvas.save();
    canvas.clipRect(_bounds);
    for (final WelcomeStep step in steps) {
      final Paint? glow = _glows[step];
      if (glow != null && progress > step.interval.begin) {
        final Color color = glow.color;
        canvas.drawCircle(
          step.shape!.getBounds().center,
          WelcomeStyle.glowWidth / AppMath.pair,
          Paint.from(glow)..color = color.withValues(alpha: color.a * step.interval.transform(progress)),
        );
      }
      step.paintAt(canvas, progress);
    }
    canvas.restore();
  }

  /// Maps the painting to the middle of a canvas of [canvasSize], seen through
  /// [viewport].
  static Matrix4 toScreen({required Size canvasSize, required ViewportTransform viewport}) {
    const Size size = WelcomeStyle.artworkSize;
    final double scale =
        math.min(canvasSize.width / size.width, canvasSize.height / size.height) * WelcomeStyle.canvasShare;
    final Offset origin = canvasSize.center(Offset.zero) - size.center(Offset.zero) * scale;
    return viewport.matrix.clone()
      ..translateByDouble(origin.dx, origin.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  /// Adds a step running from the end of the previous one [until] a fraction
  /// of the animation.
  void _add({
    required ToolKind tool,
    required double until,
    required Path strokes,
    required Paint paint,
    Path? shape,
  }) {
    steps.add(
      WelcomeStep(
        strokes: strokes,
        tool: tool,
        interval: Interval(steps.isEmpty ? 0 : steps.last.interval.end, until, curve: Curves.easeInOut),
        paint: paint,
        shape: shape,
      ),
    );
  }

  /// Adds a step filling [shape] with back-and-forth strokes of one [color],
  /// over a [glow] when one is given.
  void _addShape(
    Path shape, {
    required Color color,
    required double until,
    ToolKind tool = ToolKind.brush,
    Paint? glow,
  }) {
    _add(
      tool: tool,
      until: until,
      strokes: _zigzag(shape.getBounds().intersect(_bounds), WelcomeStyle.mediumBrush),
      paint: _linePaint(color, WelcomeStyle.mediumBrush),
      shape: shape,
    );
    if (glow != null) {
      _glows[steps.last] = glow;
    }
  }

  static Paint _glowPaint(Color color) => Paint()
    ..color = color.withValues(alpha: WelcomeStyle.glowOpacity)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, WelcomeStyle.glowBlur);

  static Paint _linePaint(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// [land] mirrored in the lake.
  static Path _reflected(Path land) => land.transform(
    (Matrix4.translationValues(
      0,
      WelcomeStyle.horizon * (1 + WelcomeStyle.reflectionStretch),
      0,
    )..scaleByDouble(1, -WelcomeStyle.reflectionStretch, 1, 1)).storage,
  );

  /// The time, written in the bottom-right corner like a signature.
  static Path _signature(String time) {
    final Path text = textStrokes(
      time,
    ).transform(Matrix4.diagonal3Values(WelcomeStyle.signatureScale, WelcomeStyle.signatureScale, 1).storage);
    return text.shift(Offset(WelcomeStyle.signatureRight - text.getBounds().right, WelcomeStyle.signatureTop));
  }

  /// Pines along the shore on both sides, thinning out toward the middle.
  static Path _treeLine() {
    final Path trees = Path();
    void plant(double start, List<double> heights) {
      for (final (int index, double height) in heights.indexed) {
        final double x = start + index * WelcomeStyle.treeSpacing;
        trees
          ..moveTo(x - WelcomeStyle.treeSpacing / AppMath.pair, WelcomeStyle.horizon)
          ..lineTo(x, WelcomeStyle.horizon - height)
          ..lineTo(x + WelcomeStyle.treeSpacing / AppMath.pair, WelcomeStyle.horizon)
          ..close();
      }
    }

    plant(0, welcomeLeftTrees);
    plant(WelcomeStyle.rightTreesStart, welcomeRightTrees);
    return trees..addRect(
      Rect.fromLTWH(0, WelcomeStyle.horizon, _bounds.width, WelcomeStyle.shoreHeight),
    );
  }

  /// A wide brush shading through [colors] from the top of [area] to its
  /// bottom.
  static Paint _washPaint(Rect area, List<Color> colors) =>
      _linePaint(colors.first, WelcomeStyle.wideBrush)
        ..shader = Gradient.linear(area.topCenter, area.bottomCenter, colors, <double>[
          for (int i = 0; i < colors.length; i++) i / (colors.length - 1),
        ]);

  /// Back-and-forth strokes of a brush [width] wide that cover all of [area].
  static Path _zigzag(Rect area, double width) {
    final double left = area.left - WelcomeStyle.overshoot;
    final double right = area.right + WelcomeStyle.overshoot;
    final Path path = Path()..moveTo(left, area.top);
    bool goingRight = true;
    double y = area.top;
    while (y < area.bottom) {
      y += width * WelcomeStyle.passSpacing;
      path.lineTo(goingRight ? right : left, y);
      goingRight = !goingRight;
    }
    return path;
  }
}

/// The strokes that write [text] on one line, starting at the origin.
///
/// A character without strokes in [welcomeGlyphStrokes], such as any kind of
/// space, leaves a gap.
Path textStrokes(String text) {
  final Path line = Path();
  double x = 0;
  for (final String character in text.split('')) {
    final String? strokes = welcomeGlyphStrokes[character];
    if (strokes == null) {
      x += WelcomeStyle.wordGap;
      continue;
    }
    final Path glyph = parseStrokes(strokes);
    line.addPath(glyph, Offset(x, 0));
    x += glyph.getBounds().right + WelcomeStyle.letterGap;
  }
  return line;
}

/// Builds the path described by [strokes], a string of absolute SVG-style
/// move, line and cubic curve commands separated by spaces.
Path parseStrokes(String strokes) {
  final Path path = Path();
  final Iterator<String> tokens = strokes.split(welcomeTokenSeparator).iterator;
  double next() {
    tokens.moveNext();
    return double.parse(tokens.current);
  }

  while (tokens.moveNext()) {
    switch (tokens.current) {
      case welcomeMoveCommand:
        path.moveTo(next(), next());
      case welcomeLineCommand:
        path.lineTo(next(), next());
      case welcomeCurveCommand:
        path.cubicTo(next(), next(), next(), next(), next(), next());
      default:
        throw FormatException(strokes);
    }
  }
  return path;
}
