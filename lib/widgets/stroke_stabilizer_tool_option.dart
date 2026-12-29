import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/brush_intensity_picker.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/picker_slider_tool_option.dart';

/// The freehand tools' Stabilizer row (StreamLine): how strongly strokes are
/// smoothed, from 0 % (raw input) to 100 %.
///
/// The amount is an app preference rather than per-document state, so it
/// follows the artist across files and survives restarts, and it rebuilds on
/// its own when the preference changes.
class StrokeStabilizerToolOption extends StatelessWidget {
  /// Creates the Stabilizer tool-option row editing [preferences].
  const StrokeStabilizerToolOption({super.key, required this.preferences, required this.compact});

  /// Whether the panel is in compact (minimal) mode.
  final bool compact;

  /// The preferences that hold the StreamLine amount.
  final AppPreferences preferences;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return ListenableBuilder(
      listenable: preferences,
      builder: (BuildContext context, Widget? _) {
        final double amount = preferences.streamLine;
        return PickerSliderToolOption(
          compact: compact,
          name: l10n.strokeStabilizer,
          buttonKey: Keys.toolStrokeStabilizerButton,
          icon: AppIcon.stabilizer,
          isSelected: amount > AppDrawingAssist.streamLineMin,
          onOpenPicker: () {
            showBrushIntensityPicker(
              context: context,
              title: l10n.strokeStabilizer,
              titleIcon: const AppSvgIcon(icon: AppIcon.stabilizer),
              value: amount,
              onChanged: preferences.setStreamLine,
            );
          },
          inlineControl: AppSlider(
            key: Keys.toolStrokeStabilizerSlider,
            value: amount,
            min: AppDrawingAssist.streamLineMin,
            max: AppDrawingAssist.streamLineMax,
            divisions: AppLimits.sliderDivisions,
            label: l10n.strokeStabilizer,
            valueLabel: formatFractionPercent(l10n, amount),
            onChanged: preferences.setStreamLine,
          ),
        );
      },
    );
  }
}
