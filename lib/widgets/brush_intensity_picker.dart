import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/slider_picker_state.dart';

/// A widget that allows the user to pick pixel-brush intensity using a slider.
class BrushIntensityPicker extends BasePicker<double> {
  /// Creates a [BrushIntensityPicker].
  const BrushIntensityPicker({
    super.key,
    required super.title,
    required super.value,
    required super.onChanged,
    super.isDialog,
    super.titleIcon,
  }) : super(
         min: AppEffects.minIntensity,
         max: AppEffects.maxIntensity,
         divisions: AppLimits.sliderDivisions,
       );

  @override
  BasePickerState<double> createState() => _BrushIntensityPickerState();
}

/// The state for [BrushIntensityPicker].
class _BrushIntensityPickerState extends SliderPickerState<double> {
  @override
  String formatValue(double value) {
    return formatFractionPercent(context.l10n, value);
  }
}

/// Builds the inline brush-intensity slider over the same range, steps and
/// percent label as [BrushIntensityPicker].
AppSlider buildBrushIntensitySlider({
  required AppLocalizations l10n,
  required double value,
  required ValueChanged<double> onChanged,
  Key? key,
}) {
  return AppSlider(
    key: key,
    value: value,
    min: AppEffects.minIntensity,
    max: AppEffects.maxIntensity,
    divisions: AppLimits.sliderDivisions,
    label: l10n.effectIntensity,
    valueLabel: formatFractionPercent(l10n, value),
    onChanged: onChanged,
  );
}

/// Shows a dialog containing a [BrushIntensityPicker].
void showBrushIntensityPicker({
  required BuildContext context,
  required String title,
  required double value,
  required ValueChanged<double> onChanged,
  Widget? titleIcon,
}) {
  showPicker<double>(
    context: context,
    picker: BrushIntensityPicker(
      isDialog: true,
      title: title,
      titleIcon: titleIcon,
      value: value,
      onChanged: onChanged,
    ),
  );
}
