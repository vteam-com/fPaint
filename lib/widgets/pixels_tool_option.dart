import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/picker_slider_tool_option.dart';
import 'package:fpaint/widgets/pixels_picker.dart';

/// A tool-option row for a distance in canvas pixels that is off at zero.
class PixelsToolOption extends StatelessWidget {
  /// Creates a [PixelsToolOption].
  const PixelsToolOption({
    super.key,
    required this.name,
    required this.icon,
    required this.compact,
    required this.value,
    required this.max,
    required this.onChanged,
    this.buttonKey,
    this.sliderKey,
  });

  /// Optional key for the button that opens the picker.
  final Key? buttonKey;

  /// Whether the panel is in compact (minimal) mode.
  final bool compact;

  /// Icon of the option.
  final AppIcon icon;

  /// The longest distance on offer.
  final int max;

  /// Label of the option.
  final String name;

  /// Called with the distance as it changes.
  final ValueChanged<int> onChanged;

  /// Optional key for the inline slider.
  final Key? sliderKey;

  /// The current distance.
  final int value;

  @override
  Widget build(BuildContext context) {
    return PickerSliderToolOption(
      compact: compact,
      name: name,
      buttonKey: buttonKey,
      icon: icon,
      isSelected: value > AppMath.zero,
      onOpenPicker: () => showPicker<int>(
        context: context,
        picker: PixelsPicker(
          isDialog: true,
          title: name,
          titleIcon: AppSvgIcon(icon: icon),
          value: value,
          max: max,
          onChanged: onChanged,
        ),
      ),
      inlineControl: buildIntSlider(
        key: sliderKey,
        label: name,
        valueLabel: context.l10n.pixelsValue(value),
        value: value,
        min: AppMath.zero,
        max: max,
        onChanged: onChanged,
      ),
    );
  }
}
