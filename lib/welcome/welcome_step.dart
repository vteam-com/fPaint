import 'dart:ui';

import 'package:flutter/animation.dart' show Interval;
import 'package:fpaint/models/tool_kind.dart';

/// One part of the welcome painting: [strokes] laid down by a [tool] while the
/// animation runs through [interval].
class WelcomeStep {
  /// Creates a [WelcomeStep] painting in [paint], kept inside [shape] when one
  /// is given.
  WelcomeStep({
    required this.strokes,
    required this.tool,
    required this.interval,
    required this.paint,
    this.shape,
  });

  /// The part of the animation this step is painted in.
  final Interval interval;

  final Paint paint;

  /// The outline the strokes fill, or null for free strokes.
  final Path? shape;

  /// The path the tool follows, in artwork units.
  final Path strokes;

  /// The tool at work.
  final ToolKind tool;

  late final List<PathMetric> _metrics = strokes.computeMetrics().toList();
  late final double _length = _metrics.fold(0, (double sum, PathMetric stroke) => sum + stroke.length);

  /// Whether the tool is at work at [progress] of the animation.
  bool isActiveAt(double progress) => progress > interval.begin && progress < interval.end;

  /// Paints the part of the step done by [progress] of the animation.
  void paintAt(Canvas canvas, double progress) {
    if (progress <= interval.begin) {
      return;
    }
    canvas.save();
    if (shape != null) {
      canvas.clipPath(shape!);
    }
    canvas.drawPath(tracedAt(progress), paint);
    canvas.restore();
  }

  /// Where the tool's tip is at [progress] of the animation.
  Offset tipAt(double progress) {
    double remaining = _length * interval.transform(progress);
    for (final PathMetric stroke in _metrics) {
      if (remaining <= stroke.length) {
        return stroke.getTangentForOffset(remaining)!.position;
      }
      remaining -= stroke.length;
    }
    return _metrics.last.getTangentForOffset(_metrics.last.length)!.position;
  }

  /// The part of [strokes] done by [progress] of the animation.
  Path tracedAt(double progress) {
    if (progress >= interval.end) {
      return strokes;
    }
    final Path traced = Path();
    double remaining = _length * interval.transform(progress);
    for (final PathMetric stroke in _metrics) {
      if (remaining <= 0) {
        break;
      }
      traced.addPath(stroke.extractPath(0, remaining), Offset.zero);
      remaining -= stroke.length;
    }
    return traced;
  }
}
