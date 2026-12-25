import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/transparent_background.dart';

const String _colorPreviewHexPairSeparator = ' ';

/// Creates a color preview with a transparent paper background.
///
/// This widget combines a [ColorPreview] with a transparent paper background
/// for a visually appealing color selection interface.
///
/// Parameters:
///   [minimal]   Whether to display a minimal version of the color preview.
///   [color]     The color to preview.
///   [onPressed] A callback that is called when the color preview is tapped.
Widget colorPreviewWithTransparentPaper({
  required Key key,
  required bool minimal,
  required Color color,
  required GestureTapCallback onPressed,
}) {
  return SizedBox(
    key: key,
    height: minimal ? AppLayout.layerPreviewCompactSize : AppLayout.layerPreviewSize,
    width: minimal ? AppLayout.layerPreviewCompactSize : AppLayout.layerPreviewSize,
    child: transparentPaperContainer(
      radius: minimal ? AppRadius.large : AppRadius.medium,
      Padding(
        padding: const EdgeInsets.all(AppSpacing.small),
        child: ColorPreview(
          color: color,
          onPressed: onPressed,
          border: false,
          minimal: minimal,
        ),
      ),
    ),
  );
}

/// Displays a preview of a color inside a soft water-drop silhouette.
///
/// The [ColorPreview] widget keeps the same footprint as the previous square
/// chip, but paints the color inside a proportional droplet path for a more
/// modern look. The color's alpha byte is drawn above its `RR GG BB` bytes in
/// the center of the drop.
///
/// The widget can be tapped to trigger the provided [onPressed] callback.
/// The tooltip shows [tooltipText], or the color's hex value when it is null.
class ColorPreview extends StatelessWidget {
  const ColorPreview({
    super.key,
    required this.color,
    required this.onPressed,
    this.border = true,
    this.minimal = true,
    this.tooltipText,
  });

  /// Legacy compatibility flag retained for existing callers.
  final bool border;

  /// The color to preview.
  final Color color;

  /// Whether to display a minimal version of the color preview.
  final bool minimal;

  /// A callback that is called when the color preview is tapped.
  final GestureTapCallback onPressed;

  /// The text to display in the tooltip.
  final String? tooltipText;

  @override
  Widget build(BuildContext context) {
    final double size = minimal ? AppSpacing.largest : AppLayout.layerPreviewCompactSize;

    final List<String> channels = getColorComponentsAsHex(color);
    final Color textColor = color.computeLuminance() > AppVisual.half ? AppColors.black : AppColors.white;

    return AppTooltip(
      message: tooltipText ?? colorToHexString(color),
      child: GestureDetector(
        key: super.key,
        onTap: onPressed,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: AlignmentDirectional.center,
              children: <Widget>[
                Transform.scale(
                  scaleX: _ColorPreviewIconScaleFactors.horizontal,
                  scaleY: _ColorPreviewIconScaleFactors.vertical,
                  child: AppSvgIcon(
                    icon: AppIcon.waterDrop,
                    color: color,
                    size: size,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(AppSpacing.small),
                  child: Center(
                    child: _buildColorPreviewLabel(
                      alpha: channels.first,
                      rgb: channels.skip(AppMath.one).join(_colorPreviewHexPairSeparator),
                      textColor: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders the [alpha] byte stacked above the [rgb] bytes, scaled down to fit.
Widget _buildColorPreviewLabel({
  required String alpha,
  required String rgb,
  required Color textColor,
}) {
  return FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final String line in <String>[alpha, rgb])
          AppText(
            line,
            textAlign: TextAlign.center,
            variant: AppTextVariant.label,
            color: textColor,
          ),
      ],
    ),
  );
}

/// Compensates for the Material-style water-drop icon occupying only part of its 24x24 view-box.
class _ColorPreviewIconScaleFactors {
  static const double iconViewBoxSize = 24.0;
  static const double iconVisibleWidth = 16.0;
  static const double iconVisibleHeight = 19.5;
  static const double horizontal = iconViewBoxSize / iconVisibleWidth;
  static const double vertical = iconViewBoxSize / iconVisibleHeight;
}

/// A preview of [ColorPreview].
@Preview(name: 'ColorPreview')
Widget colorPreviewPreview() => ColorPreview(color: const Color(0xFF2196F3), onPressed: () {});
