import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_reveal_switcher.dart';
import 'package:fpaint/widgets/material_free.dart';

const String previewNameToolAttributeWidget = 'ToolAttributeWidget';
const Size previewSizeToolAttributeWidget = Size(350, 100);

/// One row of tool options, which all share this layout: an icon or a color on
/// the left, then the option's name with its switch and settings button, then
/// the control under the name.
///
/// In the narrow rail ([compact]) only [childLeft] fits, and it is a button.
class ToolAttributeWidget extends StatelessWidget {
  const ToolAttributeWidget({
    super.key,
    required this.name,
    required this.compact,
    this.childLeft,
    this.childRight,
    this.showsName = false,
    this.enabled,
    this.onEnabledChanged,
    this.enabledToggleKey,
    this.onMoreOptions,
    this.moreOptionsKey,
  });

  /// The widget to display on the left side of the tool attribute.
  final Widget? childLeft;

  /// The option's control, shown under its name.
  final Widget? childRight;

  /// Whether the widget is in minimal mode.
  final bool compact;

  /// Optional active state for attributes that can be toggled on or off.
  final bool? enabled;

  /// Optional key for the enable toggle control.
  final Key? enabledToggleKey;

  /// Optional key for the button that opens every setting of the option.
  final Key? moreOptionsKey;

  /// The name of the tool attribute.
  final String name;

  /// Optional callback to toggle the attribute on or off.
  final ValueChanged<bool>? onEnabledChanged;

  /// Opens every setting of the option, when there are more than fit here.
  final VoidCallback? onMoreOptions;

  /// Whether to write out [name] on a row that neither toggles nor has more
  /// options. A control that says its own name doesn't need it.
  final bool showsName;

  @override
  Widget build(BuildContext context) {
    if (compact && childRight == null) {
      return _buildRailButton();
    }

    final double titleHeight = InteractionDensity.of(context).iconButtonSize;
    final Widget row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: _hasTitleControls ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      spacing: AppSpacing.medium,
      children: <Widget>[
        if (childLeft case final Widget icon?)
          _hasTitleControls
              ? SizedBox(
                  height: titleHeight,
                  child: Center(widthFactor: 1, child: icon),
                )
              : icon,
        if (_hasTitle)
          Expanded(child: _buildTitledControl(context, titleHeight))
        else if (childRight case final Widget control?)
          Expanded(child: control),
      ],
    );

    return Container(
      padding: EdgeInsets.all(compact ? 0 : AppSpacing.small),
      decoration: BoxDecoration(
        color: AppColors.panelBackground,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: _hasTitle ? row : AppTooltip(message: name, child: row),
    );
  }

  /// The rail's one button, with a small switch in its corner when the option
  /// can be off.
  Widget _buildRailButton() {
    return SizedBox(
      width: AppLayout.toolbarButtonSize,
      height: AppLayout.toolbarButtonSize,
      child: _isToggleable
          ? Stack(
              children: <Widget>[
                Center(child: childLeft!),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Transform.scale(
                    scale: AppVisual.half,
                    alignment: Alignment.bottomRight,
                    child: _buildSwitch(isDense: true),
                  ),
                ),
              ],
            )
          : childLeft!,
    );
  }

  Widget _buildSwitch({bool isDense = false}) {
    return AppSwitch(
      key: enabledToggleKey,
      isDense: isDense,
      value: enabled!,
      onChanged: onEnabledChanged!,
    );
  }

  /// The name of a toggleable row turns it on and off too, so there is no need
  /// to aim for the switch.
  Widget _buildTitle(BuildContext context, double height) {
    final Widget title = Row(
      spacing: AppSpacing.small,
      children: <Widget>[
        Expanded(child: AppText(name)),
        if (onMoreOptions case final VoidCallback openOptions?)
          AppButtonIcon(
            key: moreOptionsKey,
            icon: AppIcon.settings,
            color: AppColors.textSecondary,
            size: AppLayout.iconSizeDense,
            tooltip: context.l10n.moreOptions,
            onPressed: openOptions,
          ),
        if (_isToggleable) _buildSwitch(),
      ],
    );
    if (!_hasTitleControls) {
      return title;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _isToggleable ? () => onEnabledChanged!(!enabled!) : null,
      child: SizedBox(height: height, child: title),
    );
  }

  /// The title above the control, which folds away while the option is off.
  Widget _buildTitledControl(BuildContext context, double titleHeight) {
    final Widget? control = enabled == false ? null : childRight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildTitle(context, titleHeight),
        AppRevealSwitcher(child: control ?? const SizedBox.shrink()),
      ],
    );
  }

  bool get _hasTitle => showsName || _hasTitleControls;

  bool get _hasTitleControls => _isToggleable || onMoreOptions != null;

  bool get _isToggleable => enabled != null && onEnabledChanged != null;
}

/// Widget preview entry for [ToolAttributeWidget].
@Preview(name: previewNameToolAttributeWidget, size: previewSizeToolAttributeWidget)
Widget toolAttributeWidgetPreview() {
  return SizedBox(
    width: AppLayout.sidePanelExpandedMin,
    height: AppLayout.toolAttributeWidgetHeight,
    child: ToolAttributeWidget(
      name: 'Banana Effect',
      compact: false,
      enabled: _toolAttributeWidgetPreviewEnabled,
      onEnabledChanged: _noopEnabledChanged,
      childRight: AppSlider(
        value: _toolAttributeWidgetPreviewHeight,
        valueLabel: '${(_toolAttributeWidgetPreviewHeight * AppLimits.percentMax).toStringAsFixed(0)}%',
        onChanged: (double value) {
          _toolAttributeWidgetPreviewHeight = value;
        },
      ),
    ),
  );
}

double _toolAttributeWidgetPreviewHeight = AppVisual.half;
bool _toolAttributeWidgetPreviewEnabled = true;
void _noopEnabledChanged(bool value) {
  _toolAttributeWidgetPreviewEnabled != value;
}
