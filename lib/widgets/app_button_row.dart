// ignore: fcheck_one_class_per_file
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_modal_scope.dart';

const String _previewTextDelete = 'Delete';
const String _previewTextCancel = 'Cancel';
const String _previewTextApply = 'Apply';
const String _previewTextReplace = 'Replace';
const String _previewTextRotate = 'Rotate';
const String _previewTextFlip = 'Flip';
const String previewNameAppRowDangerButton = 'AppRowDangerButton';
const String previewNameAppRowIconButton = 'AppRowIconButton';
const String previewNameAppRowSecondaryButton = 'AppRowSecondaryButton';
const String previewNameAppRowPrimaryButton = 'AppRowPrimaryButton';
const String previewNameAppButtonRowDefault = 'AppButtonRowDefault';
const String previewNameAppButtonRowWithIcon = 'AppButtonRowWithIcon';
const String previewNameAppButtonRowCompact = 'AppButtonRowCompact';
const double _previewWideContainerWidth = AppLayout.sidePanelExpandedMin;
const Size previewSizeAppRowIconButton = Size(200, 60);
const Size previewSizeAppRowPrimaryButton = Size(516, 50);
const Size previewSizeAppButtonRowDefault = Size(600, 60);
const Size previewSizeAppButtonRowWithIcon = Size(340, 100);
const Size previewSizeAppButtonRowCompact = Size(130, 100);

/// Semantic placement slots supported by [AppButtonRow].
enum AppButtonRowSlot {
  danger,
  icon,
  secondary,
  primary,
}

/// The buttons of a dialog, in the one order used everywhere: destructive,
/// then Cancel, then the action itself on the far right.
///
/// In a sheet they share the full width, big enough for a thumb. In a card, and
/// in the side panel, they keep their own width in left, center and right
/// groups. Labels too long to sit side by side stack instead, in the same order.
class AppButtonRow extends StatelessWidget {
  const AppButtonRow({
    super.key,
    required this.actions,
  });

  /// Buttons for any of the [AppButtonRowSlot]s, in any order.
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    final _AppButtonRowGroups groups = _AppButtonRowGroups.fromActions(actions);
    if (AppModalScope.isSheet(context) && groups.icon.isEmpty) {
      return _AppButtonFullWidthRow(actions: inOrder(actions));
    }

    final List<Widget> trailingActions = <Widget>[
      ...groups.secondary,
      ...groups.primary,
    ];

    return SizedBox(
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (groups.danger.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: _AppButtonRowGroup(
                actions: groups.danger,
                stackAlignment: OverflowBarAlignment.start,
              ),
            ),
          if (groups.icon.isNotEmpty)
            Align(
              alignment: Alignment.center,
              child: _AppButtonRowGroup(
                actions: groups.icon,
                stackAlignment: OverflowBarAlignment.center,
              ),
            ),
          if (trailingActions.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: _AppButtonRowGroup(
                actions: trailingActions,
                stackAlignment: OverflowBarAlignment.end,
              ),
            ),
        ],
      ),
    );
  }

  /// [actions] in the order they are shown, from left to right.
  static List<Widget> inOrder(List<Widget> actions) {
    final _AppButtonRowGroups groups = _AppButtonRowGroups.fromActions(actions);
    return <Widget>[...groups.danger, ...groups.icon, ...groups.secondary, ...groups.primary];
  }
}

/// Base contract for widgets that declare an explicit dialog action slot.
abstract class AppButtonRowWidget extends StatelessWidget {
  const AppButtonRowWidget({super.key});

  /// The text on the button, or null for one without.
  String? get label => null;

  /// Placement slot used by [AppButtonRow] when grouping this action.
  AppButtonRowSlot get slot;
}

/// Semantic dialog action rendered in the destructive left-side slot.
class AppRowDangerButton extends AppButtonRowWidget {
  const AppRowDangerButton({
    super.key,
    required this.onPressed,
    required this.text,
  });

  final VoidCallback onPressed;
  final String text;

  @override
  String get label => text;

  @override
  AppButtonRowSlot get slot => AppButtonRowSlot.danger;

  @override
  Widget build(BuildContext context) {
    return AppButtonDanger(
      onPressed: onPressed,
      text: text,
    );
  }
}

/// Semantic dialog action rendered in the centered icon slot.
class AppRowIconButton extends AppButtonRowWidget {
  const AppRowIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.isSelected = false,
    this.color,
    this.size,
    this.tooltip,
    this.constraints,
    this.padding,
  });

  final Color? color;
  final BoxConstraints? constraints;
  final AppIcon icon;
  final bool isSelected;
  final VoidCallback onPressed;
  final EdgeInsetsGeometry? padding;
  final double? size;
  final String? tooltip;

  @override
  AppButtonRowSlot get slot => AppButtonRowSlot.icon;

  @override
  Widget build(BuildContext context) {
    return AppButtonIcon(
      icon: icon,
      onPressed: onPressed,
      isSelected: isSelected,
      color: color,
      size: size,
      tooltip: tooltip,
      constraints: constraints,
      padding: padding,
    );
  }
}

/// Semantic dialog action rendered on the right before primaries.
class AppRowSecondaryButton extends AppButtonRowWidget {
  const AppRowSecondaryButton({
    super.key,
    required this.onPressed,
    required this.text,
  });

  final VoidCallback onPressed;
  final String text;

  @override
  String get label => text;

  @override
  AppButtonRowSlot get slot => AppButtonRowSlot.secondary;

  @override
  Widget build(BuildContext context) {
    return AppButtonText(
      onPressed: onPressed,
      text: text,
    );
  }
}

/// Semantic dialog action rendered at the far right.
class AppRowPrimaryButton extends AppButtonRowWidget {
  const AppRowPrimaryButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.isDestructive = false,
  });

  /// Whether the action the dialog asks about throws work away, which the
  /// button then says in red.
  final bool isDestructive;

  final VoidCallback onPressed;
  final String text;

  @override
  String get label => text;

  @override
  AppButtonRowSlot get slot => AppButtonRowSlot.primary;

  @override
  Widget build(BuildContext context) {
    return AppButtonPrimary(
      onPressed: onPressed,
      text: text,
      isDestructive: isDestructive,
    );
  }
}

/// [actions] side by side at one width, or below each other when a label needs
/// more than its share.
class _AppButtonFullWidthRow extends StatelessWidget {
  const _AppButtonFullWidthRow({required this.actions});
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double share =
            (constraints.maxWidth - AppSpacing.medium * (actions.length - AppMath.one)) / actions.length;
        final bool fits = actions
            .map(_labelOf)
            .nonNulls
            .every((String label) => labelButtonWidth(context, label) <= share);

        return Flex(
          direction: fits ? Axis.horizontal : Axis.vertical,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: fits ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
          spacing: AppSpacing.medium,
          children: fits ? <Widget>[for (final Widget action in actions) Expanded(child: action)] : actions,
        );
      },
    );
  }

  static String? _labelOf(Widget action) => switch (action) {
    AppButtonRowWidget(:final String? label) => label,
    AppButtonDanger(:final String text) ||
    AppButtonPrimary(:final String text) ||
    AppButtonText(:final String text) => text,
    _ => null,
  };
}

class _AppButtonRowGroup extends StatelessWidget {
  const _AppButtonRowGroup({
    required this.actions,
    required this.stackAlignment,
  });
  final List<Widget> actions;

  /// How the buttons line up when they stack.
  final OverflowBarAlignment stackAlignment;
  @override
  Widget build(BuildContext context) {
    return OverflowBar(
      spacing: AppSpacing.medium,
      overflowSpacing: AppSpacing.medium,
      overflowAlignment: stackAlignment,
      children: actions,
    );
  }
}

class _AppButtonRowGroups {
  factory _AppButtonRowGroups.fromActions(List<Widget> actions) {
    final List<Widget> danger = <Widget>[];
    final List<Widget> icon = <Widget>[];
    final List<Widget> secondary = <Widget>[];
    final List<Widget> primary = <Widget>[];

    for (final Widget action in actions) {
      switch (_slotOf(action)) {
        case AppButtonRowSlot.danger:
          danger.add(action);
        case AppButtonRowSlot.icon:
          icon.add(action);
        case AppButtonRowSlot.secondary:
          secondary.add(action);
        case AppButtonRowSlot.primary:
          primary.add(action);
      }
    }

    return _AppButtonRowGroups(
      danger: danger,
      icon: icon,
      secondary: secondary,
      primary: primary,
    );
  }
  const _AppButtonRowGroups({
    required this.danger,
    required this.icon,
    required this.secondary,
    required this.primary,
  });

  final List<Widget> danger;
  final List<Widget> icon;
  final List<Widget> primary;
  final List<Widget> secondary;
}

/// The slot of [action]; a plain button gets the one that suits its look.
AppButtonRowSlot _slotOf(Widget action) => switch (action) {
  AppButtonRowWidget(:final AppButtonRowSlot slot) => slot,
  AppButtonDanger() => AppButtonRowSlot.danger,
  AppButtonPrimary() => AppButtonRowSlot.primary,
  AppButtonIcon() => AppButtonRowSlot.icon,
  _ => AppButtonRowSlot.secondary,
};

/// Wraps button-row previews with directionality and a constrained width.
Widget _buildButtonRowPreviewContainer({
  required Widget child,
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: SizedBox(
        width: _previewWideContainerWidth,
        child: child,
      ),
    ),
  );
}

void _noopButtonRowPreviewAction() {}

/// Widget preview entry for [AppRowDangerButton].
@Preview(name: previewNameAppRowDangerButton)
Widget appRowDangerButtonPreview() {
  return _buildButtonRowPreviewContainer(
    child: const AppRowDangerButton(
      onPressed: _noopButtonRowPreviewAction,
      text: _previewTextDelete,
    ),
  );
}

/// Widget preview entry for [AppRowIconButton].
@Preview(name: previewNameAppRowIconButton, size: previewSizeAppRowIconButton)
Widget appRowIconButtonPreview() {
  return _buildButtonRowPreviewContainer(
    child: const AppRowIconButton(
      icon: AppIcon.refresh,
      onPressed: _noopButtonRowPreviewAction,
      tooltip: _previewTextReplace,
    ),
  );
}

/// Widget preview entry for [AppRowSecondaryButton].
@Preview(name: previewNameAppRowSecondaryButton)
Widget appRowSecondaryButtonPreview() {
  return _buildButtonRowPreviewContainer(
    child: const AppRowSecondaryButton(
      onPressed: _noopButtonRowPreviewAction,
      text: _previewTextCancel,
    ),
  );
}

/// Widget preview entry for [AppRowPrimaryButton].
@Preview(name: previewNameAppRowPrimaryButton, size: previewSizeAppRowPrimaryButton)
Widget appRowPrimaryButtonPreview() {
  return _buildButtonRowPreviewContainer(
    child: const AppRowPrimaryButton(
      onPressed: _noopButtonRowPreviewAction,
      text: _previewTextApply,
    ),
  );
}

/// Widget preview entry for [AppButtonRow] with danger and trailing actions.
@Preview(name: previewNameAppButtonRowDefault, size: previewSizeAppButtonRowDefault)
Widget appButtonRowDefaultPreview() {
  return const AppButtonRow(
    actions: <Widget>[
      AppRowDangerButton(
        onPressed: _noopButtonRowPreviewAction,
        text: _previewTextDelete,
      ),
      AppRowSecondaryButton(
        onPressed: _noopButtonRowPreviewAction,
        text: _previewTextCancel,
      ),
      AppRowPrimaryButton(
        onPressed: _noopButtonRowPreviewAction,
        text: _previewTextApply,
      ),
    ],
  );
}

/// Widget preview entry for [AppButtonRow] including centered icon controls.
@Preview(name: previewNameAppButtonRowWithIcon, size: previewSizeAppButtonRowWithIcon)
Widget appButtonRowWithIconPreview() {
  return const AppButtonRow(
    actions: <Widget>[
      AppRowIconButton(
        icon: AppIcon.rotateRight,
        onPressed: _noopButtonRowPreviewAction,
        tooltip: _previewTextRotate,
      ),
      AppRowIconButton(
        icon: AppIcon.flipHorizontal,
        onPressed: _noopButtonRowPreviewAction,
        tooltip: _previewTextFlip,
      ),
      AppRowSecondaryButton(
        onPressed: _noopButtonRowPreviewAction,
        text: _previewTextCancel,
      ),
      AppRowPrimaryButton(
        onPressed: _noopButtonRowPreviewAction,
        text: _previewTextApply,
      ),
    ],
  );
}

/// Widget preview entry for [AppButtonRow] in narrow containers.
@Preview(name: previewNameAppButtonRowCompact, size: previewSizeAppButtonRowCompact)
Widget appButtonRowCompactPreview() {
  return const AppButtonRow(
    actions: <Widget>[
      AppRowSecondaryButton(
        onPressed: _noopButtonRowPreviewAction,
        text: _previewTextCancel,
      ),
      AppRowPrimaryButton(
        onPressed: _noopButtonRowPreviewAction,
        text: _previewTextApply,
      ),
    ],
  );
}
