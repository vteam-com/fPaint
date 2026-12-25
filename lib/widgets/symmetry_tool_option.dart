import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/widgets/picker_slider_tool_option.dart';
import 'package:fpaint/widgets/symmetry_controls.dart';

/// The stroke tools' Symmetry row: an on/off toggle, the mode buttons inline,
/// and a button opening every symmetry control in a sheet.
///
/// Symmetry is one editor-wide setting, so the same row appears under every
/// tool it applies to (each stroke tool and every armed effect brush) and
/// always shows the same state. It rebuilds on its own when [model] changes.
class SymmetryToolOption extends StatelessWidget {
  /// Creates the Symmetry tool-option row editing [model].
  const SymmetryToolOption({super.key, required this.model, required this.compact});

  /// Whether the panel is in compact (minimal) mode.
  final bool compact;

  /// The symmetry settings the row edits.
  final SymmetryModel model;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return ListenableBuilder(
      listenable: model,
      builder: (BuildContext context, Widget? _) {
        return PickerSliderToolOption(
          compact: compact,
          name: l10n.symmetry,
          buttonKey: Keys.toolSymmetryButton,
          enabledToggleKey: Keys.toolSymmetryToggle,
          icon: AppIcon.symmetry,
          tooltip: l10n.symmetry,
          isSelected: model.enabled,
          enabled: model.enabled,
          onEnabledChanged: model.setEnabled,
          onOpenPicker: () => showSymmetryPicker(context: context, model: model),
          inlineControl: SymmetryControls(model: model),
        );
      },
    );
  }
}
