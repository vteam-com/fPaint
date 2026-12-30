import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/app_text.dart';
import 'package:fpaint/widgets/ellipsis_app_text.dart';

/// A slider widget replacing Material [Slider].
///
/// Drag along it, or tap a point on it. Dragging across it is left to whatever
/// it sits in, so a panel full of sliders still scrolls.
class AppSlider extends StatelessWidget {
  const AppSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.activeColor,
    this.inactiveColor,
    this.icon,
    this.label,
    this.valueLabel,
  });
  final Color? activeColor;
  final int? divisions;

  /// Optional icon shown to the left of [label] in the header row.
  final Widget? icon;

  final Color? inactiveColor;

  /// Optional title shown in the header row on the left (after [icon]).
  final String? label;
  final double max;
  final double min;
  final ValueChanged<double>? onChanged;
  final double value;

  /// Optional dynamic value shown in the header row on the right.
  final String? valueLabel;
  @override
  Widget build(BuildContext context) {
    final Widget slider = LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final double trackWidth = constraints.maxWidth;
        final double fraction = (value - min) / (max - min);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (TapUpDetails details) => _handleDrag(details.localPosition.dx, trackWidth),
          onHorizontalDragStart: (DragStartDetails details) => _handleDrag(details.localPosition.dx, trackWidth),
          onHorizontalDragUpdate: (DragUpdateDetails details) => _handleDrag(details.localPosition.dx, trackWidth),
          child: CustomPaint(
            size: Size(trackWidth, AppLayout.sliderHeight),
            painter: _SliderPainter(
              fraction: fraction,
              activeColor: activeColor ?? AppColors.secondary,
              inactiveColor: inactiveColor ?? AppColors.controlTrack,
            ),
          ),
        );
      },
    );

    if (label == null && valueLabel == null && icon == null) {
      return slider;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            // Flexible so a long label ellipsizes instead of overflowing the row
            // when the slider is laid out in a narrow column.
            Flexible(
              child: Row(
                spacing: AppSpacing.medium,
                children: <Widget>[
                  ?icon,
                  if (label != null)
                    Flexible(
                      child: EllipsisAppText(label!),
                    ),
                ],
              ),
            ),
            if (valueLabel != null) ...<Widget>[
              const SizedBox(width: AppSpacing.small),
              AppText(valueLabel!),
            ],
          ],
        ),
        slider,
      ],
    );
  }

  /// Converts a horizontal drag offset [dx] within [trackWidth] into a clamped,
  /// optionally snapped value and notifies [onChanged].
  void _handleDrag(double dx, double trackWidth) {
    if (onChanged == null) {
      return;
    }
    double newFraction = dx / trackWidth;
    newFraction = newFraction.clamp(0.0, 1.0);

    double newValue = min + newFraction * (max - min);
    if (divisions != null && divisions! > 0) {
      final double step = (max - min) / divisions!;
      newValue = (newValue / step).roundToDouble() * step;
    }
    onChanged!(newValue.clamp(min, max));
  }
}

class _SliderPainter extends CustomPainter {
  _SliderPainter({
    required this.fraction,
    required this.activeColor,
    required this.inactiveColor,
  });

  static const double _trackHeight = 4.0;
  static const double _thumbRadius = 8.0;
  static const double _trackRadius = 2.0;

  final double fraction;
  final Color activeColor;
  final Color inactiveColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double centerY = size.height / AppMath.pair;
    final double thumbX = fraction * size.width;

    // Inactive track.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, centerY - _trackHeight / AppMath.pair, size.width, _trackHeight),
        const Radius.circular(_trackRadius),
      ),
      Paint()..color = inactiveColor,
    );

    // Active track.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, centerY - _trackHeight / AppMath.pair, thumbX, _trackHeight),
        const Radius.circular(_trackRadius),
      ),
      Paint()..color = activeColor,
    );

    // Thumb.
    canvas.drawCircle(
      Offset(thumbX, centerY),
      _thumbRadius,
      Paint()..color = AppColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant _SliderPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}

/// An [AppSlider] over the whole numbers [min]..[max]. Positions round to the
/// nearest integer and, unless [divisions] says otherwise, it steps by one.
AppSlider buildIntSlider({
  required int value,
  required int min,
  required int max,
  required ValueChanged<int>? onChanged,
  Key? key,
  String? label,
  String? valueLabel,
  int? divisions,
}) {
  return AppSlider(
    key: key,
    label: label,
    valueLabel: valueLabel,
    value: value.toDouble(),
    min: min.toDouble(),
    max: max.toDouble(),
    divisions: divisions ?? max - min,
    onChanged: onChanged == null ? null : (double position) => onChanged(position.round()),
  );
}

/// A preview of [AppSlider].
@Preview(name: 'AppSlider')
Widget appSliderPreview() => const AppSlider(value: 1.0, onChanged: null);
