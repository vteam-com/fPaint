import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/transparent_background.dart';

/// The [colors] of a palette as swatches: tap one to use it.
class PaletteSwatches extends StatelessWidget {
  /// Creates the swatches, marking the [selected] color.
  const PaletteSwatches({
    super.key,
    required this.colors,
    required this.selected,
    required this.onPicked,
    this.onRemoved,
  });

  /// The colors, in order.
  final List<Color> colors;

  /// Called with a color when its swatch is tapped.
  final ValueChanged<Color> onPicked;

  /// Called with the index of a color to take out of the palette, or null where
  /// the palette is only picked from. Holding or right-clicking a swatch offers
  /// it.
  final ValueChanged<int>? onRemoved;

  /// The color in use now.
  final Color selected;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: AppSpacing.small,
    runSpacing: AppSpacing.small,
    children: <Widget>[
      for (int index = 0; index < colors.length; index++) _buildSwatch(colors[index], index),
    ],
  );

  /// Builds the swatch of the [color] at [index].
  Widget _buildSwatch(Color color, int index) {
    final bool isSelected = color.toARGB32() == selected.toARGB32();
    return Builder(
      builder: (BuildContext context) => GestureDetector(
        onLongPress: onRemoved == null ? null : () => _offerToRemove(context, index),
        onSecondaryTap: onRemoved == null ? null : () => _offerToRemove(context, index),
        child: AppButton(
          key: ValueKey<String>('${Keys.paletteSwatchKeyPrefixText}$index'),
          tooltip: colorToHexString(color),
          // Holding a swatch opens its menu.
          showsTooltipOnLongPress: onRemoved == null,
          padding: EdgeInsets.zero,
          onPressed: () => onPicked(color),
          child: Container(
            width: AppLayout.paletteSwatchSize,
            height: AppLayout.paletteSwatchSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.medium),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.grey600,
                width: isSelected ? AppStroke.emphasis : AppStroke.thin,
              ),
            ),
            child: transparentPaperContainer(ColoredBox(color: color, child: const SizedBox.expand())),
          ),
        ),
      ),
    );
  }

  /// Opens the menu that takes the color at [index] out of the palette.
  Future<void> _offerToRemove(BuildContext context, int index) async {
    final int? removed = await showAppMenuBelow<int>(
      context: context,
      items: <AppPopupMenuItem<int>>[
        buildMenuItem<int>(value: index, text: context.l10n.paletteRemoveColor, icon: AppIcon.playlistRemove),
      ],
    );
    if (removed != null) {
      onRemoved?.call(removed);
    }
  }
}
