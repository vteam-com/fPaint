import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Live controls for the ruler: its angle, read and set as a protractor would.
///
/// The tool-options row shows the angle slider inline; the picker sheet adds
/// the on/off switch ([showEnabledSwitch]) and the button that lays the ruler
/// level across the middle of the view ([showCenterButton]). They rebuild from
/// [model] on their own, so they stay live inside a bottom sheet that sits
/// above the editor's scopes.
class RulerControls extends StatelessWidget {
  /// Creates the ruler controls editing [model].
  const RulerControls({
    super.key,
    required this.model,
    this.showEnabledSwitch = false,
    this.showCenterButton = false,
  });

  /// The ruler these controls edit.
  final RulerModel model;

  /// Whether to show the button that recentres the ruler.
  final bool showCenterButton;

  /// Whether to show the on/off switch (the tool-options row has its own).
  final bool showEnabledSwitch;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return ListenableBuilder(
      listenable: model,
      builder: (BuildContext _, Widget? _) {
        final int degrees = model.protractorWholeDegrees;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.small,
          children: <Widget>[
            if (showEnabledSwitch)
              buildLabeledSwitch(
                key: Keys.rulerEnabledSwitch,
                label: l10n.ruler,
                value: model.enabled,
                onChanged: model.setEnabled,
              ),
            buildIntSlider(
              key: Keys.rulerAngleSlider,
              label: l10n.rulerAngle,
              valueLabel: l10n.degreesValue(degrees),
              value: degrees,
              min: AppMath.zero,
              max: AppDrawingAssist.rulerAngleMaxDegrees,
              onChanged: (int value) => model.setProtractorDegrees(value.toDouble()),
            ),
            if (showCenterButton)
              Align(
                child: AppButtonText(
                  key: Keys.rulerCenterButton,
                  text: l10n.rulerCenter,
                  onPressed: model.recenter,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Shows every ruler control ([RulerControls]) in a bottom sheet that leaves
/// the canvas and the ruler visible.
void showRulerPicker({required BuildContext context, required RulerModel model}) {
  showPickerDialog(
    context: context,
    title: context.l10n.ruler,
    titleIcon: const AppSvgIcon(icon: AppIcon.ruler),
    child: RulerControls(model: model, showEnabledSwitch: true, showCenterButton: true),
  );
}
