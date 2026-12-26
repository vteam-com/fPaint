// ignore: fcheck_one_class_per_file
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Live controls for [HatchMarks]: angle (relative to the stroke), spacing,
/// length, taper and curve. Every change is reported through [onChanged] as a
/// whole value.
class HatchMarksControls extends StatefulWidget {
  /// Creates a [HatchMarksControls].
  const HatchMarksControls({
    super.key,
    required this.marks,
    required this.onChanged,
  });

  /// The marks geometry to edit.
  final HatchMarks marks;

  /// Called with the updated geometry after every slider change.
  final ValueChanged<HatchMarks> onChanged;

  @override
  State<HatchMarksControls> createState() => _HatchMarksControlsState();
}

class _HatchMarksControlsState extends State<HatchMarksControls> {
  late HatchMarks _marks = widget.marks;
  @override
  void didUpdateWidget(covariant HatchMarksControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.marks != widget.marks) {
      _marks = widget.marks;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.small,
      children: <Widget>[
        buildIntSlider(
          key: Keys.hatchMarksAngleSlider,
          label: l10n.hatchAngle,
          valueLabel: l10n.degreesValue(_marks.angleDegrees),
          value: _marks.angleDegrees,
          min: AppHatchMarks.minAngleDegrees,
          max: AppHatchMarks.maxAngleDegrees,
          divisions: AppHatchMarks.angleDivisions,
          onChanged: (int value) => _update(_marks.copyWith(angleDegrees: value)),
        ),
        buildIntSlider(
          key: Keys.hatchMarksSpacingSlider,
          label: l10n.hatchSpacing,
          valueLabel: l10n.pixelsValue(_marks.spacing),
          value: _marks.spacing,
          min: AppHatchMarks.minSpacing,
          max: AppHatchMarks.maxSpacing,
          onChanged: (int value) => _update(_marks.copyWith(spacing: value)),
        ),
        buildHatchMarksLengthSlider(
          key: Keys.hatchMarksLengthSlider,
          l10n: l10n,
          length: _marks.length,
          onChanged: (int value) => _update(_marks.copyWith(length: value)),
        ),
        buildIntSlider(
          key: Keys.hatchMarksTaperSlider,
          label: l10n.hatchTaper,
          valueLabel: l10n.percentageValue(_marks.taperPercent),
          value: _marks.taperPercent,
          min: AppMath.zero,
          max: AppLimits.percentMax,
          divisions: AppLimits.sliderDivisions,
          onChanged: (int value) => _update(_marks.copyWith(taperPercent: value)),
        ),
        buildIntSlider(
          key: Keys.hatchMarksCurveSlider,
          label: l10n.hatchCurve,
          valueLabel: l10n.percentageValue(_marks.curvePercent),
          value: _marks.curvePercent,
          min: AppHatchMarks.minCurvePercent,
          max: AppHatchMarks.maxCurvePercent,
          divisions: AppHatchMarks.curveDivisions,
          onChanged: (int value) => _update(_marks.copyWith(curvePercent: value)),
        ),
      ],
    );
  }

  void _update(HatchMarks next) {
    setState(() {
      _marks = next;
    });
    widget.onChanged(next);
  }
}

/// Builds the hatch-marks **length** slider shared by [HatchMarksControls] and
/// the inline hatch-marks tool option row. It reports the new length alone,
/// so each caller merges it into its *current* marks.
AppSlider buildHatchMarksLengthSlider({
  required AppLocalizations l10n,
  required int length,
  required ValueChanged<int> onChanged,
  Key? key,
}) {
  return buildIntSlider(
    key: key,
    label: l10n.hatchLength,
    valueLabel: l10n.pixelsValue(length),
    value: length,
    min: AppHatchMarks.minLength,
    max: AppHatchMarks.maxLength,
    onChanged: onChanged,
  );
}

/// Shows the hatch-marks settings ([HatchMarksControls]) in a bottom sheet
/// that leaves the canvas visible.
void showHatchMarksPicker({
  required BuildContext context,
  required HatchMarks marks,
  required ValueChanged<HatchMarks> onChanged,
}) {
  showPickerDialog(
    context: context,
    title: context.l10n.toolHatchMarks,
    titleIcon: const AppSvgIcon(icon: AppIcon.hatch),
    child: HatchMarksControls(
      marks: marks,
      onChanged: onChanged,
    ),
  );
}
