// ignore: fcheck_one_class_per_file
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_modal_scope.dart';
import 'package:fpaint/widgets/app_switch.dart';

/// A row widget replacing Material [ListTile].
///
/// In a dialog, which insets its content already, it lines up with the title.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    this.leading,
    this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });
  final Widget? leading;
  final VoidCallback? onTap;
  final Widget? subtitle;
  final Widget? title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);
    final Widget row = Container(
      constraints: BoxConstraints(minHeight: profile.iconButtonSize),
      padding: EdgeInsets.symmetric(
        horizontal: AppModalScope.maybeOf(context) == null ? AppSpacing.large : 0,
        vertical: AppSpacing.medium,
      ),
      child: Row(
        spacing: AppSpacing.large,
        children: <Widget>[
          ?leading,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (title != null)
                  DefaultTextStyle(
                    style: AppTextStyle.body.copyWith(fontSize: profile.fontSize),
                    child: title!,
                  ),
                if (subtitle != null)
                  DefaultTextStyle(
                    style: AppTextStyle.subtitle.copyWith(fontSize: profile.captionFontSize),
                    child: subtitle!,
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: row,
        ),
      );
    }
    return row;
  }
}

/// A list tile with a trailing toggle switch, replacing Material [SwitchListTile].
class AppSwitchListTile extends StatelessWidget {
  const AppSwitchListTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });
  final ValueChanged<bool> onChanged;

  /// Optional secondary line beneath [title].
  final Widget? subtitle;
  final Widget title;
  final bool value;
  @override
  Widget build(BuildContext context) {
    return AppListTile(
      title: title,
      subtitle: subtitle,
      trailing: AppToggleSwitch(value: value, onChanged: onChanged),
      onTap: () => onChanged(!value),
    );
  }
}

/// A toggle switch replacing Material [Switch].
///
/// Delegates to [AppSwitch] to avoid duplicating the switch rendering logic.
class AppToggleSwitch extends StatelessWidget {
  const AppToggleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final ValueChanged<bool> onChanged;
  final bool value;
  @override
  Widget build(BuildContext context) {
    return AppSwitch(value: value, onChanged: onChanged);
  }
}
