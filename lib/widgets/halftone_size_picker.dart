// ignore: fcheck_one_class_per_file
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/app_reveal_switcher.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/slider_picker_state.dart';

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
    valueLabel: l10n.percentageValue(value),
    value: value,
    min: AppMath.zero,
    max: AppLimits.percentMax,
    divisions: AppLimits.sliderDivisions,
    onChanged: onChanged,
  );
}

/// Shows a dialog containing a [HalftoneSizePicker].
void showHalftoneSizePicker({
  required BuildContext context,
  required int value,
  required bool enabled,
  required ValueChanged<int> onChanged,
  required ValueChanged<bool> onEnabledChanged,
}) {
  final AppLocalizations l10n = context.l10n;
  int currentValue = value;
  bool isEnabled = enabled;

  showAppBottomSheet<void>(
    context: context,
    barrierColor: AppColors.transparent,
    builder: (BuildContext _) {
      return StatefulBuilder(
        builder: (BuildContext _, void Function(void Function()) setSheetState) {
          return AppBottomSheetContent(
            title: l10n.toolHalftone,
            titleIcon: const AppSvgIcon(icon: AppIcon.halftone),
            titleTrailing: AppSwitch(
              key: Keys.toolFillHalftoneToggle,
              value: isEnabled,
              onChanged: (bool nextValue) {
                setSheetState(() {
                  isEnabled = nextValue;
                });
                onEnabledChanged(nextValue);
              },
            ),
            child: AppRevealSwitcher(
              child: isEnabled
                  ? HalftoneSizePicker(
                      key: const ValueKey<String>('halftone_size_picker_enabled'),
                      title: l10n.toolHalftone,
                      value: currentValue,
                      onChanged: (int newValue) {
                        currentValue = newValue;
                        onChanged(newValue);
                      },
                    )
                  : const SizedBox.shrink(),
            ),
          );
        },
      );
    },
  );
}
