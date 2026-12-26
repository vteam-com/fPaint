import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/looping_animation_controller.dart';

/// Builds the painter of a [LoopingPaint] around its looping [loop].
typedef LoopingPainterBuilder = CustomPainter Function(Animation<double> loop);

/// Paints a looping indicator (spinner, marching ants, processing shimmer).
///
/// Owns the repeating controller and hands it to [painterBuilder]; the painter
/// repaints itself on every tick (see [LoopingPainter]) behind a
/// [RepaintBoundary], so the loop neither rebuilds widgets nor repaints what
/// lies beneath it.
class LoopingPaint extends StatefulWidget {
  /// Creates a [LoopingPaint].
  const LoopingPaint({
    super.key,
    required this.painterBuilder,
    this.duration = AppDefaults.animationLoopDuration,
    this.size = Size.zero,
  });

  /// One loop period, read when the loop starts.
  final Duration duration;

  /// Creates the painter, given the looping animation that drives it.
  final LoopingPainterBuilder painterBuilder;

  /// The size to paint at when there is no child to size to.
  final Size size;

  @override
  State<LoopingPaint> createState() => _LoopingPaintState();
}

class _LoopingPaintState extends State<LoopingPaint> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = createLoopingAnimationController(this, duration: widget.duration);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(size: widget.size, painter: widget.painterBuilder(_controller)),
    );
  }
}
