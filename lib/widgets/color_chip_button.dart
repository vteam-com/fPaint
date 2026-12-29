import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/transparent_background.dart';

/// A toolbar button that shows a color instead of an icon.
///
/// It fills a square of [size] like the icon buttons beside it, with the color
/// on a rounded chip a little smaller; a translucent color lets the paper
/// pattern through.
class ColorChipButton extends StatelessWidget {
  /// Creates the button showing [color].
  const ColorChipButton({
    super.key,
    required this.color,
    required this.size,
    required this.tooltip,
    required this.onPressed,
  });

  /// The color on the chip.
  final Color color;

  /// Called when the button is pressed.
  final VoidCallback onPressed;

  /// The side of the square that answers a press.
  final double size;

  /// What the color is for.
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = BorderRadius.circular(AppRadius.medium);

    return AppButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: AppColors.textSecondary, width: AppStroke.thin),
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              const TransparentPaper(patternSize: AppMath.bytesPerPixel),
              ColoredBox(color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// A preview of [ColorChipButton].
@Preview(name: 'ColorChipButton')
Widget colorChipButtonPreview() => ColorChipButton(
  color: AppColors.selected,
  size: AppLayout.layerPreviewCompactSize,
  tooltip: '',
  onPressed: () {},
);
