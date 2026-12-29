import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/tool_attribute_widget.dart';

/// The standard tool-option row: an icon and an inline control, usually a
/// slider.
///
/// A [compact] panel has room for the icon only, so there it is a button that
/// opens the control as a dialog. In a full panel a dialog opens only for the
/// options that have more settings than fit in the row ([hasMoreOptions]), and
/// its button sits beside the row's name. Pass [enabled] / [onEnabledChanged] / [enabledToggleKey] to
/// make the row a toggleable option.
class PickerSliderToolOption extends StatelessWidget {
  /// Creates a [PickerSliderToolOption].
  const PickerSliderToolOption({
    super.key,
    required this.name,
    required this.compact,
    required this.icon,
    required this.onOpenPicker,
    this.inlineControl,
    this.buttonKey,
    this.tooltip,
    this.isSelected = false,
    this.hasMoreOptions = false,
    this.enabled,
    this.onEnabledChanged,
    this.enabledToggleKey,
  });

  /// Optional key for the button that opens the picker.
  final Key? buttonKey;

  /// Whether the panel is in compact (minimal) mode.
  final bool compact;

  /// Optional active state for toggleable options.
  final bool? enabled;

  /// Optional key for the enable toggle control.
  final Key? enabledToggleKey;

  /// Whether the picker offers more than [inlineControl] does.
  final bool hasMoreOptions;

  /// Icon of the option.
  final AppIcon icon;

  /// Inline control shown beside the button when not [compact].
  final Widget? inlineControl;

  /// Whether the icon is drawn selected.
  final bool isSelected;

  /// Label of the option, shown as its tooltip / toggle title.
  final String name;

  /// Optional callback to toggle the option on or off.
  final ValueChanged<bool>? onEnabledChanged;

  /// Opens the option's dialog.
  final VoidCallback onOpenPicker;

  /// Optional tooltip of the picker button.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return ToolAttributeWidget(
      compact: compact,
      name: name,
      enabled: enabled,
      onEnabledChanged: onEnabledChanged,
      enabledToggleKey: enabledToggleKey,
      onMoreOptions: hasMoreOptions && !compact ? onOpenPicker : null,
      moreOptionsKey: buttonKey,
      childLeft: compact
          ? AppButtonIcon.toolOption(
              key: buttonKey,
              icon: icon,
              compact: compact,
              isSelected: isSelected,
              tooltip: tooltip ?? name,
              onPressed: onOpenPicker,
            )
          : Padding(
              padding: const EdgeInsets.all(AppSpacing.small),
              child: AppSvgIcon(icon: icon, isSelected: isSelected),
            ),
      childRight: compact ? null : inlineControl,
    );
  }
}
