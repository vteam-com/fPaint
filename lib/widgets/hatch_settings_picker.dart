// ignore: fcheck_one_class_per_file
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/hatch_pattern.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Live controls for a [HatchPattern]: the cross-hatch switch plus angle,
/// spacing and line-weight sliders. Every change is reported through
/// [onChanged] as a whole pattern so the caller decides where each field lives
/// (brush style vs. fill flag for `crossed`, shared geometry for the rest).
class HatchSettingsControls extends StatefulWidget {
  /// Creates a [HatchSettingsControls].
  const HatchSettingsControls({
    super.key,
    required this.pattern,
    required this.onChanged,
  });

  /// Called with the updated pattern after every slider or switch change.
  final ValueChanged<HatchPattern> onChanged;

  /// The pattern to edit; [HatchPattern.crossed] drives the switch.
  final HatchPattern pattern;
  @override
  State<HatchSettingsControls> createState() => _HatchSettingsControlsState();
}

class _HatchSettingsControlsState extends State<HatchSettingsControls> {
  late HatchPattern _pattern = widget.pattern;
  @override
  void didUpdateWidget(covariant HatchSettingsControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pattern != widget.pattern) {
      _pattern = widget.pattern;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.small,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            AppText(l10n.hatchCrossed),
            AppSwitch(
              key: Keys.hatchCrossedToggle,
              value: _pattern.crossed,
              onChanged: (bool value) => _update(_pattern.copyWith(crossed: value)),
            ),
          ],
        ),
        buildIntSlider(
          key: Keys.hatchAngleSlider,
          label: l10n.hatchAngle,
          valueLabel: l10n.degreesValue(_pattern.angleDegrees),
          value: _pattern.angleDegrees,
          min: AppHatch.minAngleDegrees,
          max: AppHatch.maxAngleDegrees,
          divisions: AppHatch.angleDivisions,
          onChanged: (int value) => _update(_pattern.copyWith(angleDegrees: value)),
        ),
        buildHatchSpacingSlider(
          key: Keys.hatchSpacingSlider,
          l10n: l10n,
          spacing: _pattern.spacing,
          onChanged: (int value) => _update(_pattern.copyWith(spacing: value)),
        ),
        buildIntSlider(
          key: Keys.hatchLineWidthSlider,
          label: l10n.hatchLineWidth,
          valueLabel: l10n.pixelsValue(_pattern.lineWidth),
          value: _pattern.lineWidth,
          min: AppHatch.minLineWidth,
          max: AppHatch.maxLineWidth,
          onChanged: (int value) => _update(_pattern.copyWith(lineWidth: value)),
        ),
      ],
    );
  }

  void _update(HatchPattern next) {
    setState(() {
      _pattern = next;
    });
    widget.onChanged(next);
  }
}

/// Builds the hatch **spacing** slider shared by [HatchSettingsControls] and the
/// inline hatching tool option row. It reports the new spacing alone, so each
/// caller merges it into its *current* pattern; a null [onChanged] renders the
/// slider inert.
AppSlider buildHatchSpacingSlider({
  required AppLocalizations l10n,
  required int spacing,
  required ValueChanged<int>? onChanged,
  Key? key,
}) {
  return buildIntSlider(
    key: key,
    label: l10n.hatchSpacing,
    valueLabel: l10n.pixelsValue(spacing),
    value: spacing,
    min: AppHatch.minSpacing,
    max: AppHatch.maxSpacing,
    onChanged: onChanged,
  );
}

/// Shows the hatch settings ([HatchSettingsControls]) in a bottom sheet that
/// leaves the canvas visible, so the pattern can be tuned against the artwork.
void showHatchSettingsPicker({
  required BuildContext context,
  required HatchPattern pattern,
  required ValueChanged<HatchPattern> onChanged,
}) {
  showPickerDialog(
    context: context,
    title: context.l10n.toolHatching,
    titleIcon: const AppSvgIcon(icon: AppIcon.hatch),
    child: HatchSettingsControls(
      pattern: pattern,
      onChanged: onChanged,
    ),
  );
}
