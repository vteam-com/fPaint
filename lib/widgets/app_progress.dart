import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/widgets/looping_animation_controller.dart';
import 'package:fpaint/widgets/looping_paint.dart';

/// A loading indicator replacing Material [CircularProgressIndicator].
class AppProgressIndicator extends StatelessWidget {
  const AppProgressIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return LoopingPaint(
      size: const Size(AppLayout.loaderRadius, AppLayout.loaderRadius),
      painterBuilder: (Animation<double> loop) => _SpinnerPainter(
        loop,
        color: AppColors.primary,
        strokeWidth: AppLayout.loaderStrokeWidth,
      ),
    );
  }
}

class _SpinnerPainter extends LoopingPainter {
  _SpinnerPainter(
    super.animation, {
    required this.color,
    required this.strokeWidth,
  });

  static const double _startAngle = -1.5708; // -pi/2
  static const double _sweepAngle = 4.7124; // 3*pi/4 * 2

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.shortestSide / AppMath.pair;
    final Offset center = Offset(size.width / AppMath.pair, size.height / AppMath.pair);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - strokeWidth / AppMath.pair),
      _startAngle + degreesToRadians(progress * AppMath.degreesPerFullTurn),
      _sweepAngle,
      false,
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpinnerPainter oldDelegate) {
    return !identical(oldDelegate.animation, animation) ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
