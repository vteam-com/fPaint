// ignore: fcheck_one_class_per_file
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/slider_picker_state.dart';
import 'package:fpaint/widgets/switched_picker_dialog.dart';

/// A widget that allows the user to pick the halftone dot-size percentage.
class HalftoneSizePicker extends BasePicker<int> {
  /// Creates a [HalftoneSizePicker].
  const HalftoneSizePicker({
    super.key,
    required super.title,
    required super.value,
    required super.onChanged,
  }) : super(
         min: AppMath.zero,
         max: AppLimits.percentMax,
         divisions: AppLimits.sliderDivisions,
       );

  @override
  HalftoneSizePickerState createState() => HalftoneSizePickerState();
}

/// The state for [HalftoneSizePicker].
class HalftoneSizePickerState extends SliderPickerState<int> {
  @override
  String formatValue(int value) {
    final AppLocalizations l10n = context.l10n;
    return l10n.percentageValue(value);
  }
}

/// Builds the inline halftone dot-size slider over the same percent range,
/// steps and label as [HalftoneSizePicker]. A null [onChanged] renders the
/// slider inert while keeping its value.
AppSlider buildHalftoneSizeSlider({
  required AppLocalizations l10n,
  required int value,
  required ValueChanged<int>? onChanged,
  Key? key,
}) {
  return buildIntSlider(
    key: key,
    label: l10n.effectSize,
    valueLabel: l10n.percentageValue(value),
    value: value,
    min: AppMath.zero,
    max: AppLimits.percentMax,
    divisions: AppLimits.sliderDivisions,
    onChanged: onChanged,
  );
}

/// Shows the halftone switch and, while it is on, a [HalftoneSizePicker].
void showHalftoneSizePicker({
  required BuildContext context,
  required int value,
  required bool enabled,
  required ValueChanged<int> onChanged,
  required ValueChanged<bool> onEnabledChanged,
}) {
  int currentValue = value;
  showSwitchedPickerDialog(
    context: context,
    title: context.l10n.toolHalftone,
    titleIcon: const AppSvgIcon(icon: AppIcon.halftone),
    switchKey: Keys.toolFillHalftoneToggle,
    enabled: enabled,
    onEnabledChanged: onEnabledChanged,
    childBuilder: (BuildContext context) => HalftoneSizePicker(
      title: context.l10n.effectSize,
      value: currentValue,
      onChanged: (int newValue) {
        currentValue = newValue;
        onChanged(newValue);
      },
    ),
  );
}
