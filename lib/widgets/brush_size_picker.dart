import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/slider_picker_state.dart';

/// A widget that allows the user to pick a brush size using a slider.
class BrushSizePicker extends BasePicker<double> {
  /// Creates a [BrushSizePicker].
  BrushSizePicker({
    super.key,
    required super.title,
    required super.value,
    required super.onChanged,
    required double min,
    required double max,
    super.isDialog,
    super.titleIcon,
  }) : super(min: min, max: max, divisions: (max * AppMath.baseTen).toInt());

  @override
  BasePickerState<double> createState() => _BrushSizePickerState();
}

/// The state for [BrushSizePicker].
class _BrushSizePickerState extends SliderPickerState<double> {
  @override
  String formatValue(double value) {
    return value.toStringAsFixed(1);
  }
}

/// Shows a dialog containing a [BrushSizePicker].
void showBrushSizePicker({
  required BuildContext context,
  required String title,
  required double value,
  required double min,
  required double max,
  required ValueChanged<double> onChanged,
  Widget? titleIcon,
}) {
  showPicker<double>(
    context: context,
    picker: BrushSizePicker(
      isDialog: true,
      title: title,
      titleIcon: titleIcon,
      value: value,
      min: min,
      max: max,
      onChanged: onChanged,
    ),
  );
}
