import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/brush_stroke_preview.dart';
import 'package:fpaint/widgets/material_free.dart';

/// One brush-library tile: a live stroke [preview] above the brush's name, with
/// an optional [trailing] control beside the name.
class BrushTile extends StatelessWidget {
  /// Creates a tile named [label].
  const BrushTile({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.preview,
    this.trailing,
  });

  /// Whether this is the brush in use.
  final bool isSelected;

  /// The brush's name.
  final String label;

  /// Called when the tile is tapped.
  final VoidCallback onTap;

  /// The sample stroke.
  final Widget preview;

  /// A control of its own, such as a menu button.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppBrushLibrary.tileWidth,
      padding: const EdgeInsets.all(AppSpacing.small),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.hover : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(
          color: isSelected ? AppColors.selected : AppColors.divider,
          width: isSelected ? AppBrushLibrary.selectedBorderWidth : AppBrushLibrary.borderWidth,
        ),
      ),
      child: BrushPreviewTapTarget(
        label: label,
        isSelected: isSelected,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(height: AppBrushLibrary.tilePreviewHeight, child: preview),
            Row(
              children: <Widget>[
                Expanded(
                  child: AppText(
                    label,
                    variant: isSelected ? AppTextVariant.bodyBold : AppTextVariant.body,
                    textAlign: trailing == null ? TextAlign.center : TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ?trailing,
              ],
            ),
          ],
        ),
      ),
    );
  }
}
