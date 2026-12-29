import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/switched_picker_dialog.dart';

/// Live controls for symmetry painting: the mode buttons and, for a radial
/// symmetry, its segment count and mirror switch.
///
/// The tool-options row shows them inline; the dialog adds the axis reset
/// ([showAxisReset]). They rebuild from [model] on their own, so they stay live
/// inside a dialog that sits above the editor's scopes.
class SymmetryControls extends StatelessWidget {
  /// Creates the symmetry controls editing [model].
  const SymmetryControls({
    super.key,
    required this.model,
    this.showAxisReset = false,
  });

  /// The symmetry settings these controls edit.
  final SymmetryModel model;

  /// Whether to show the button that puts the guide back in the middle.
  final bool showAxisReset;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return ListenableBuilder(
      listenable: model,
      builder: (BuildContext _, Widget? _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.small,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.small,
              children: <Widget>[
                for (final SymmetryMode mode in SymmetryMode.values)
                  AppButtonIcon.toolOption(
                    key: symmetryModeKey(mode),
                    icon: symmetryModeIcon(mode),
                    compact: false,
                    isSelected: model.enabled && model.mode == mode,
                    tooltip: symmetryModeLabel(l10n, mode),
                    onPressed: () => model.setMode(mode),
                  ),
              ],
            ),
            if (model.mode == SymmetryMode.radial) ...<Widget>[
              buildIntSlider(
                key: Keys.symmetrySegmentsSlider,
                label: l10n.symmetrySegments,
                valueLabel: '${model.radialSegments}',
                value: model.radialSegments,
                min: AppDrawingAssist.symmetryRadialSegmentsMin,
                max: AppDrawingAssist.symmetryRadialSegmentsMax,
                onChanged: model.setRadialSegments,
              ),
              buildLabeledSwitch(
                key: Keys.symmetryMirrorSwitch,
                label: l10n.symmetryMirrorSegments,
                value: model.radialMirror,
                onChanged: model.setRadialMirror,
              ),
            ],
            if (showAxisReset)
              Align(
                child: AppButtonText(
                  key: Keys.symmetryResetAxisButton,
                  text: l10n.symmetryResetAxis,
                  onPressed: model.resetAxis,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The icon of the [mode] button.
AppIcon symmetryModeIcon(SymmetryMode mode) {
  return switch (mode) {
    SymmetryMode.vertical => AppIcon.flipHorizontal,
    SymmetryMode.horizontal => AppIcon.flipVertical,
    SymmetryMode.both => AppIcon.symmetryBoth,
    SymmetryMode.radial => AppIcon.symmetryRadial,
  };
}

/// The localized description of [mode], shown as its button's tooltip.
String symmetryModeLabel(AppLocalizations l10n, SymmetryMode mode) {
  return switch (mode) {
    SymmetryMode.vertical => l10n.symmetryVertical,
    SymmetryMode.horizontal => l10n.symmetryHorizontal,
    SymmetryMode.both => l10n.symmetryBoth,
    SymmetryMode.radial => l10n.symmetryRadial,
  };
}

/// The widget key of the [mode] button.
Key symmetryModeKey(SymmetryMode mode) {
  return switch (mode) {
    SymmetryMode.vertical => Keys.symmetryModeVertical,
    SymmetryMode.horizontal => Keys.symmetryModeHorizontal,
    SymmetryMode.both => Keys.symmetryModeBoth,
    SymmetryMode.radial => Keys.symmetryModeRadial,
  };
}

/// Shows every symmetry control ([SymmetryControls]) and the symmetry switch,
/// leaving the canvas and its guide visible.
void showSymmetryPicker({required BuildContext context, required SymmetryModel model}) {
  showStrokeModifierDialog(
    context: context,
    modifier: model,
    title: context.l10n.symmetry,
    titleIcon: const AppSvgIcon(icon: AppIcon.symmetry),
    switchKey: Keys.symmetryEnabledSwitch,
    child: SymmetryControls(model: model, showAxisReset: true),
  );
}
