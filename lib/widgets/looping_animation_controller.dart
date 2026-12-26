import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// Creates an [AnimationController] driven by [vsync] that repeats forever.
///
/// Shared by the looping indicators (spinner, marching ants, processing
/// shimmer) so they all start the same way; their painters extend
/// [LoopingPainter]. [duration] is one loop period and
/// defaults to [AppDefaults.animationLoopDuration]. The caller owns the
/// controller and must dispose it.
AnimationController createLoopingAnimationController(
  TickerProvider vsync, {
  Duration duration = AppDefaults.animationLoopDuration,
}) {
  return AnimationController(vsync: vsync, duration: duration)..repeat();
}

/// A [CustomPainter] driven by a looping [animation]: it repaints on every tick
/// through `CustomPainter(repaint:)` and reads [progress] at paint time, so a
/// looping indicator repaints without rebuilding its widget subtree each frame.
abstract class LoopingPainter extends CustomPainter {
  /// Creates a [LoopingPainter] repainting whenever [animation] ticks.
  LoopingPainter(this.animation) : super(repaint: animation);

  /// The looping animation that drives the repaints.
  final Animation<double> animation;

  /// The current loop position, from 0 to 1.
  double get progress => animation.value;
}
