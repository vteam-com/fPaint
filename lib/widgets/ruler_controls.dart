import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/switched_picker_dialog.dart';

/// Live controls for the ruler: its angle, read and set as a protractor would.
///
/// The tool-options row shows the angle slider inline; the dialog adds the
/// button that lays the ruler level across the middle of the view
/// ([showCenterButton]). They rebuild from [model] on their own, so they stay
/// live inside a dialog that sits above the editor's scopes.
class RulerControls extends StatelessWidget {
  /// Creates the ruler controls editing [model].
  const RulerControls({
    super.key,
    required this.model,
    this.showCenterButton = false,
  });

  /// The ruler these controls edit.
  final RulerModel model;

  /// Whether to show the button that recentres the ruler.
  final bool showCenterButton;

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

/// Shows every ruler control ([RulerControls]) and the ruler switch, leaving
/// the canvas and the ruler visible.
void showRulerPicker({required BuildContext context, required RulerModel model}) {
  showStrokeModifierDialog(
    context: context,
    modifier: model,
    title: context.l10n.ruler,
    titleIcon: const AppSvgIcon(icon: AppIcon.ruler),
    switchKey: Keys.rulerEnabledSwitch,
    child: RulerControls(model: model, showCenterButton: true),
  );
}
