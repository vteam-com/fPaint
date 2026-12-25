import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/widgets/ruler_controls.dart';
import 'package:fpaint/widgets/stroke_modifier_tool_option.dart';

/// The Ruler row: an on/off toggle, the ruler's angle inline, and a button
/// opening every ruler control in a sheet.
///
/// It appears under every tool that follows the ruler (the freehand tools,
/// the line and every armed effect brush).
class RulerToolOption extends StrokeModifierToolOption {
  /// Creates the Ruler tool-option row editing [model].
  RulerToolOption({super.key, required RulerModel model, required super.compact})
    : super(
        modifier: model,
        label: _label,
        icon: AppIcon.ruler,
        buttonKey: Keys.toolRulerButton,
        toggleKey: Keys.toolRulerToggle,
        inlineControl: RulerControls(model: model),
        onOpenPicker: (BuildContext context) => showRulerPicker(context: context, model: model),
      );

  /// The row's localized name.
  static String _label(AppLocalizations l10n) => l10n.ruler;
}
