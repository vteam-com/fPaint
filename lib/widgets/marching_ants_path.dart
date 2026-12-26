import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/render_helper.dart';
import 'package:fpaint/widgets/looping_animation_controller.dart';
import 'package:fpaint/widgets/looping_paint.dart';

/// Length of each marching-ants dash (px).
const double _antDashWidth = 4;

/// Gap between successive marching-ants dashes (px).
const double _antDashSpace = 6;

/// A widget that displays an animated "marching ants" path.
///
/// The "marching ants" effect is a visual effect used to indicate a selection
/// or boundary, typically consisting of a dashed line that appears to be
/// moving or "marching" along the path.
class AnimatedMarchingAntsPath extends StatefulWidget {
  /// Creates an [AnimatedMarchingAntsPath].
  ///
  /// The [path] parameter specifies the path to draw.
  /// The [linePointStart] and [linePointEnd] parameters specify the start and end points of a line to draw.
  const AnimatedMarchingAntsPath({
    super.key,
    this.path,
    this.linePointStart,
    this.linePointEnd,
  });

  /// The end point of a line to draw.
  final Offset? linePointEnd;

  /// The start point of a line to draw.
  final Offset? linePointStart;

  /// The path to draw.
  final Path? path;

  @override
  State<AnimatedMarchingAntsPath> createState() => _AnimatedMarchingAntsPathState();
}

/// The state for [AnimatedMarchingAntsPath].
class _AnimatedMarchingAntsPathState extends State<AnimatedMarchingAntsPath> {
  /// Measured contours of [AnimatedMarchingAntsPath.path], computed once per
  /// path so each animation tick only re-extracts dashes.
  List<ui.PathMetric>? _pathMetrics;
  @override
  void initState() {
    super.initState();
    _measurePath();
  }

  @override
  void didUpdateWidget(covariant AnimatedMarchingAntsPath oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.path, widget.path)) {
      _measurePath();
    }
  }

  @override
  Widget build(BuildContext context) {
    // The ants animate every frame for as long as a selection is visible;
    // [LoopingPaint]'s boundary keeps those ticks off the canvas beneath them.
    return LoopingPaint(
      painterBuilder: (Animation<double> loop) => MarchingAntsPainter(
        loop,
        path: widget.path,
        pathMetrics: _pathMetrics,
        linePointStart: widget.linePointStart,
        linePointEnd: widget.linePointEnd,
      ),
    );
  }

  void _measurePath() {
    _pathMetrics = widget.path?.computeMetrics().toList();
  }
}

/// A custom painter that draws a "marching ants" path whose dashes march as
/// its looping animation ticks.
class MarchingAntsPainter extends LoopingPainter {
  /// Creates a [MarchingAntsPainter] driven by [animation].
  ///
  /// The [path] parameter specifies the path to draw.
  /// The [linePointStart] and [linePointEnd] parameters specify the start and end points of a line to draw.
  /// The optional [pathMetrics] are [path]'s precomputed contours.
  MarchingAntsPainter(
    super.animation, {
    required this.path,
    this.pathMetrics,
    required this.linePointStart,
    required this.linePointEnd,
  });

  /// The path to draw.
  final Path? path;

  /// Precomputed contours of [path]; measured on demand when null.
  final List<ui.PathMetric>? pathMetrics;

  /// The start point of a line to draw.
  final Offset? linePointStart;

  /// The end point of a line to draw.
  final Offset? linePointEnd;

  /// How far along the dash pattern starts (px), advancing with the loop.
  double get phase => progress * AppMath.baseTen;

  @override
  void paint(Canvas canvas, Size size) {
    // First, draw a solid border
    final Paint paint = Paint()
      ..color = AppColors.overlayLight
      ..strokeWidth = AppStroke.regular
      // ..blendMode = BlendMode.difference
      ..style = PaintingStyle.stroke;

    if (path != null) {
      canvas.drawPath(path!, paint);

      // Now, draw the dashes on top

      paint.color = AppColors.overlayDark;
      paint.strokeCap = StrokeCap.round;

      final Path dashPath = createDashedPathFromMetrics(
        pathMetrics ?? path!.computeMetrics(),
        dashWidth: _antDashWidth,
        dashGap: _antDashSpace,
        phase: phase,
      );

      // Draw dashes over the border
      canvas.drawPath(dashPath, paint);
    }

    if (linePointStart != null && linePointEnd != null) {
      paint.color = AppColors.overlayLight;
      paint.strokeWidth = AppStroke.regular;
      canvas.drawLine(linePointStart!, linePointEnd!, paint);

      paint.color = AppColors.black;
      paint.strokeWidth = AppStroke.thin;

      final Path line = Path()
        ..moveTo(linePointStart!.dx, linePointStart!.dy)
        ..lineTo(linePointEnd!.dx, linePointEnd!.dy);
      canvas.drawPath(
        createDashedPath(line, dashWidth: _antDashWidth, dashGap: _antDashSpace, phase: phase),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant MarchingAntsPainter oldDelegate) {
    return !identical(oldDelegate.animation, animation) ||
        !identical(oldDelegate.path, path) ||
        oldDelegate.linePointStart != linePointStart ||
        oldDelegate.linePointEnd != linePointEnd;
  }
}
