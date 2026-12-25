import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Live controls for symmetry painting: the mode buttons and, for a radial
/// symmetry, its segment count and mirror switch.
///
/// The tool-options row shows them inline; the picker sheet adds the on/off
/// switch ([showEnabledSwitch]) and the axis reset ([showAxisReset]). They
/// rebuild from [model] on their own, so they stay live inside a bottom sheet
/// that sits above the editor's scopes.
class SymmetryControls extends StatelessWidget {
  /// Creates the symmetry controls editing [model].
  const SymmetryControls({
    super.key,
    required this.model,
    this.showEnabledSwitch = false,
    this.showAxisReset = false,
  });

  /// The symmetry settings these controls edit.
  final SymmetryModel model;

  /// Whether to show the button that puts the guide back in the middle.
  final bool showAxisReset;

  /// Whether to show the on/off switch (the tool-options row has its own).
  final bool showEnabledSwitch;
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
            if (showEnabledSwitch)
              _labeledSwitch(
                key: Keys.symmetryEnabledSwitch,
                label: l10n.symmetry,
                value: model.enabled,
                onChanged: model.setEnabled,
              ),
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
              _labeledSwitch(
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

  Widget _labeledSwitch({
    required Key key,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(child: AppText(label)),
        AppSwitch(key: key, value: value, onChanged: onChanged),
      ],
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

/// Shows every symmetry control ([SymmetryControls]) in a bottom sheet that
/// leaves the canvas and its guide visible.
void showSymmetryPicker({required BuildContext context, required SymmetryModel model}) {
  showPickerDialog(
    context: context,
    title: context.l10n.symmetry,
    titleIcon: const AppSvgIcon(icon: AppIcon.symmetry),
    child: SymmetryControls(model: model, showEnabledSwitch: true, showAxisReset: true),
  );
}
