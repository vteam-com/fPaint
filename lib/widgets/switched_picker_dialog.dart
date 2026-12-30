import 'package:flutter/widgets.dart';
import 'package:fpaint/models/stroke_modifier_toggle.dart';
import 'package:fpaint/widgets/app_reveal_switcher.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/material_free.dart';

/// The controls of a feature that can be off, with its switch beside the title
/// and the rest of the controls shown only while it is on.
class SwitchedPickerDialog extends StatefulWidget {
  /// Creates the dialog, starting [enabled] or not.
  const SwitchedPickerDialog({
    super.key,
    required this.title,
    required this.titleIcon,
    required this.switchKey,
    required this.enabled,
    required this.onEnabledChanged,
    required this.childBuilder,
  });

  /// Builds the controls shown while the feature is on.
  final WidgetBuilder childBuilder;

  /// Whether the feature is on when the dialog opens.
  final bool enabled;

  /// Turns the feature on or off.
  final ValueChanged<bool> onEnabledChanged;

  /// The key of the switch.
  final Key switchKey;

  /// The feature's name.
  final String title;

  /// The feature's icon.
  final Widget titleIcon;

  @override
  State<SwitchedPickerDialog> createState() => _SwitchedPickerDialogState();
}

class _SwitchedPickerDialogState extends State<SwitchedPickerDialog> {
  late bool _isEnabled = widget.enabled;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      titleIcon: widget.titleIcon,
      titleTrailing: AppSwitch(
        key: widget.switchKey,
        value: _isEnabled,
        semanticsLabel: widget.title,
        onChanged: (bool value) {
          setState(() => _isEnabled = value);
          widget.onEnabledChanged(value);
        },
      ),
      content: AppRevealSwitcher(
        child: _isEnabled
            ? KeyedSubtree(key: const ValueKey<bool>(true), child: widget.childBuilder(context))
            : const SizedBox.shrink(),
      ),
    );
  }
}

/// Shows a [SwitchedPickerDialog] over the canvas it adjusts.
Future<void> showSwitchedPickerDialog({
  required BuildContext context,
  required String title,
  required Widget titleIcon,
  required Key switchKey,
  required bool enabled,
  required ValueChanged<bool> onEnabledChanged,
  required WidgetBuilder childBuilder,
}) {
  return showAppAdjustment<void>(
    context: context,
    builder: (BuildContext _) => SwitchedPickerDialog(
      title: title,
      titleIcon: titleIcon,
      switchKey: switchKey,
      enabled: enabled,
      onEnabledChanged: onEnabledChanged,
      childBuilder: childBuilder,
    ),
  );
}

/// Shows the controls of [modifier], [child], with its switch beside the
/// [title].
///
/// They stay in view while it is off: picking a symmetry mode, for one, turns
/// symmetry on.
Future<void> showStrokeModifierDialog({
  required BuildContext context,
  required StrokeModifierToggle modifier,
  required String title,
  required Widget titleIcon,
  required Key switchKey,
  required Widget child,
}) {
  return showPickerDialog(
    context: context,
    title: title,
    titleIcon: titleIcon,
    titleTrailing: ListenableBuilder(
      listenable: modifier,
      builder: (BuildContext _, Widget? _) => AppSwitch(
        key: switchKey,
        value: modifier.enabled,
        semanticsLabel: title,
        onChanged: modifier.setEnabled,
      ),
    ),
    child: child,
  );
}
