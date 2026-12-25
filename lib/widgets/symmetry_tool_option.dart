import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/widgets/stroke_modifier_tool_option.dart';
import 'package:fpaint/widgets/symmetry_controls.dart';

/// The stroke tools' Symmetry row: an on/off toggle, the mode buttons inline,
/// and a button opening every symmetry control in a sheet.
///
/// It appears under every tool symmetry applies to (each stroke tool and
/// every armed effect brush).
class SymmetryToolOption extends StrokeModifierToolOption {
  /// Creates the Symmetry tool-option row editing [model].
  SymmetryToolOption({super.key, required SymmetryModel model, required super.compact})
    : super(
        modifier: model,
        label: _label,
        icon: AppIcon.symmetry,
        buttonKey: Keys.toolSymmetryButton,
        toggleKey: Keys.toolSymmetryToggle,
        inlineControl: SymmetryControls(model: model),
        onOpenPicker: (BuildContext context) => showSymmetryPicker(context: context, model: model),
      );

  /// The row's localized name.
  static String _label(AppLocalizations l10n) => l10n.symmetry;
}
