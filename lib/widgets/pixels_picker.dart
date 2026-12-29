import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Picks a distance in whole canvas pixels, from none to [max].
class PixelsPicker extends BasePicker<int> {
  /// Creates a [PixelsPicker].
  const PixelsPicker({
    super.key,
    required super.title,
    required super.value,
    required super.max,
    required super.onChanged,
    super.isDialog,
    super.titleIcon,
  }) : super(min: AppMath.zero);

  @override
  BasePickerState<int> createState() => _PixelsPickerState();
}

class _PixelsPickerState extends BasePickerState<int> {
  @override
  Widget buildPickerWidget() => buildIntSlider(
    value: currentValue,
    min: widget.min!,
    max: widget.max!,
    onChanged: updateValue,
  );

  @override
  int clampValue(int value) => value.clamp(widget.min!, widget.max!);

  @override
  String formatValue(int value) => context.l10n.pixelsValue(value);
}
