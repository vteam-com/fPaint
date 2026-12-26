import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// The spacing, in canvas pixels, between the ruler's minor tick marks at the
/// canvas zoom [scale]: the smallest round distance (1, 2 or 5 times a power
/// of ten) at least [AppDrawingAssist.rulerMinTickSpacingScreen] apart on
/// screen, so the ticks measure the artwork at any zoom.
double rulerTickStep(double scale) {
  final double minStep = AppDrawingAssist.rulerMinTickSpacingScreen / scale;
  final double decade = math.pow(AppMath.baseTen, (math.log(minStep) / math.ln10).floor()).toDouble();
  for (final double mantissa in AppDrawingAssist.rulerTickSteps) {
    if (mantissa * decade >= minStep) {
      return mantissa * decade;
    }
  }
  return decade * AppMath.baseTen;
}

/// Paints the ruler bar in its own turned frame: a translucent dark stadium
/// whose two long edges (where strokes snap) carry the guide-line look of the
/// symmetry guide, with tick marks along both edges measuring canvas pixels
/// from the start grip.
class RulerPainter extends CustomPainter {
  /// Creates the painter for a canvas zoom of [scale].
  const RulerPainter({required this.scale});

  /// The canvas zoom, which sets the tick spacing.
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final double thickness = size.height;
    final double radius = thickness / AppMath.pair;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      Paint()..color = AppColors.black.withValues(alpha: AppDrawingAssist.rulerFillOpacity),
    );
    _paintTicks(canvas, size);

    // The two snapping edges, between the grips' centres.
    final Path edges = Path()
      ..moveTo(radius, AppMath.zero.toDouble())
      ..lineTo(size.width - radius, AppMath.zero.toDouble())
      ..moveTo(radius, thickness)
      ..lineTo(size.width - radius, thickness);
    canvas.drawPath(
      edges,
      _linePaint(AppColors.black, AppDrawingAssist.symmetryGuideHaloOpacity, AppDrawingAssist.symmetryGuideHaloWidth),
    );
    canvas.drawPath(
      edges,
      _linePaint(AppColors.accent, AppDrawingAssist.symmetryGuideLineOpacity, AppDrawingAssist.symmetryGuideLineWidth),
    );
  }

  /// Minor and major tick marks along both edges, between the grips.
  void _paintTicks(Canvas canvas, Size size) {
    final double thickness = size.height;
    final double step = rulerTickStep(scale);
    final double spacing = step * scale;
    final double origin = thickness / AppMath.pair;
    final Path ticks = Path();
    for (int index = AppMath.zero; origin + index * spacing <= size.width - thickness; index++) {
      final double x = origin + index * spacing;
      if (x < thickness) {
        continue;
      }
      final double length =
          thickness *
          (index % AppDrawingAssist.rulerMajorTickInterval == AppMath.zero
              ? AppDrawingAssist.rulerMajorTickFraction
              : AppDrawingAssist.rulerMinorTickFraction);
      ticks
        ..moveTo(x, AppMath.zero.toDouble())
        ..lineTo(x, length)
        ..moveTo(x, thickness)
        ..lineTo(x, thickness - length);
    }
    canvas.drawPath(ticks, _linePaint(AppColors.white, AppDrawingAssist.rulerTickOpacity, AppStroke.thin));
  }

  /// A stroke paint [width] screen pixels wide.
  Paint _linePaint(Color color, double opacity, double width) {
    return Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
  }

  @override
  bool shouldRepaint(covariant RulerPainter oldDelegate) => oldDelegate.scale != scale;
}
