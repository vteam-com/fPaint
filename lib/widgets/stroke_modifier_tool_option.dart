import 'package:flutter/widgets.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/stroke_modifier_toggle.dart';
import 'package:fpaint/widgets/picker_slider_tool_option.dart';

/// The tool-options row of a stroke modifier (symmetry, the ruler): an on/off
/// toggle, the modifier's live controls inline, and a button opening every
/// control in a dialog.
///
/// A modifier is one editor-wide setting, so the same row appears under every
/// tool it applies to and always shows the same state. It rebuilds on its own
/// when [modifier] changes.
class StrokeModifierToolOption extends StatelessWidget {
  /// Creates the row switching [modifier] on and off.
  const StrokeModifierToolOption({
    super.key,
    required this.modifier,
    required this.compact,
    required this.label,
    required this.icon,
    required this.buttonKey,
    required this.toggleKey,
    required this.inlineControl,
    required this.onOpenPicker,
  });

  /// The key of the button that opens the sheet.
  final Key buttonKey;

  /// Whether the panel is in compact (minimal) mode.
  final bool compact;

  /// The icon of the button that opens the sheet.
  final AppIcon icon;

  /// The live controls shown inline while the modifier is on.
  final Widget inlineControl;

  /// The modifier's localized name: the row's title and tooltip.
  final String Function(AppLocalizations l10n) label;

  /// The modifier the row switches on and off.
  final StrokeModifierToggle modifier;

  /// Opens the sheet holding every control of the modifier.
  final void Function(BuildContext context) onOpenPicker;

  /// The key of the on/off toggle.
  final Key toggleKey;

  @override
  Widget build(BuildContext context) {
    final String name = label(context.l10n);
    return ListenableBuilder(
      listenable: modifier,
      builder: (BuildContext context, Widget? _) {
        return PickerSliderToolOption(
          compact: compact,
          name: name,
          buttonKey: buttonKey,
          enabledToggleKey: toggleKey,
          icon: icon,
          tooltip: name,
          isSelected: modifier.enabled,
          enabled: modifier.enabled,
          onEnabledChanged: modifier.setEnabled,
          onOpenPicker: () => onOpenPicker(context),
          hasMoreOptions: true,
          inlineControl: inlineControl,
        );
      },
    );
  }
}
