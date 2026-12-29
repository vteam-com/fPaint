// ignore: fcheck_one_class_per_file
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/shortcut_tooltip.dart';
import 'package:fpaint/helpers/shortcuts_constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Coordinate format template for handle labels.
const String _coordinatesFormat = '{x}\n{y}';
const String _placeholderX = '{x}';
const String _placeholderY = '{y}';
const double _overlayControlBorderAlpha = 0.35;
const Duration _overlayControlPressAnimationDuration = Duration(milliseconds: 110);
const double _overlayControlPressedOpacity = 0.88;
const double _overlayControlPressedScale = 0.94;
const double _overlayControlShadowAlpha = 0.2;
const double _overlayControlSurfaceAlpha = 0.78;
const String _overlayButtonContentAssertionMessage = 'buildOverlayButton requires exactly one of icon or child.';

/// Builds a semantic overlay button.
///
/// Callers must pass a localized [tooltip] string, typically from
/// [AppLocalizations]. Exactly one of [icon] or [child] must be provided.
/// When [child] is an [AppSvgIcon] or [AppText], the helper re-applies the
/// semantic content tint automatically. Other child widgets inherit merged
/// text and icon themes when possible.
Widget buildOverlayButton({
  required MouseCursor cursor,
  required String tooltip,
  AppIcon? icon,
  Widget? child,
  AppButtonContentSemantic contentSemantic = AppButtonContentSemantic.enabled,
  bool useSourceColors = false,
  bool isSelected = false,
  bool showBorder = true,
  double width = AppInteraction.imagePlacementButtonSize,
  double height = AppInteraction.imagePlacementButtonSize,
  double iconSize = AppLayout.iconSize,
  BoxShape shape = BoxShape.rectangle,
  BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(AppRadius.large)),
  Key? key,
  VoidCallback? onTap,
  GestureDragStartCallback? onPanStart,
  GestureDragUpdateCallback? onPanUpdate,
  GestureDragEndCallback? onPanEnd,
  GestureDragCancelCallback? onPanCancel,
}) {
  assert(
    (icon == null) != (child == null),
    _overlayButtonContentAssertionMessage,
  );

  return AppButton(
    cursor: cursor,
    tooltip: tooltip,
    tooltipKey: key,
    padding: EdgeInsets.zero,
    hoverScale: AppVisual.full,
    pressedScale: _overlayControlPressedScale,
    pressedOpacity: _overlayControlPressedOpacity,
    animationDuration: _overlayControlPressAnimationDuration,
    onPressed: onTap,
    onPanStart: onPanStart,
    onPanUpdate: onPanUpdate,
    onPanEnd: onPanEnd,
    onPanCancel: onPanCancel,
    builder: (BuildContext _, AppButtonVisualState state) {
      final Color backgroundColor = (isSelected || state.isPressed)
          ? AppColors.buttonSelected
          : AppColors.buttonBackground;
      final Color contentColor = contentSemantic.color;

      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: shape,
          border: showBorder ? Border.all(color: AppColors.buttonBorder, width: AppStroke.thin) : null,
          borderRadius: shape == BoxShape.circle ? null : borderRadius,
        ),
        child: Center(
          child: _buildOverlayButtonContent(
            icon: icon,
            child: child,
            contentColor: contentColor,
            iconSize: iconSize,
            useSourceColors: useSourceColors,
          ),
        ),
      );
    },
  );
}

/// Builds a circular control button used by canvas overlays.
Widget buildOverlayCircleButton({
  required MouseCursor cursor,
  required String tooltip,
  AppIcon? icon,
  Widget? child,
  AppButtonContentSemantic contentSemantic = AppButtonContentSemantic.enabled,
  bool useSourceColors = false,
  bool isSelected = false,
  bool showBorder = true,
  double size = AppInteraction.imagePlacementButtonSize,
  double iconSize = AppLayout.iconSize,
  Key? key,
  VoidCallback? onTap,
  GestureDragStartCallback? onPanStart,
  GestureDragUpdateCallback? onPanUpdate,
  GestureDragEndCallback? onPanEnd,
  GestureDragCancelCallback? onPanCancel,
}) {
  return buildOverlayButton(
    key: key,
    cursor: cursor,
    tooltip: tooltip,
    icon: icon,
    child: child,
    contentSemantic: contentSemantic,
    useSourceColors: useSourceColors,
    isSelected: isSelected,
    showBorder: showBorder,
    width: size,
    height: size,
    iconSize: iconSize,
    shape: BoxShape.circle,
    onTap: onTap,
    onPanStart: onPanStart,
    onPanUpdate: onPanUpdate,
    onPanEnd: onPanEnd,
    onPanCancel: onPanCancel,
  );
}

/// Builds and semantically tints either the explicit child or the requested
/// overlay icon so callers do not need to manage content colors manually.
Widget _buildOverlayButtonContent({
  required AppIcon? icon,
  required Widget? child,
  required Color contentColor,
  required double iconSize,
  required bool useSourceColors,
}) {
  if (icon != null) {
    return AppSvgIcon(
      icon: icon,
      color: useSourceColors ? null : contentColor,
      size: iconSize,
      useSourceColors: useSourceColors,
    );
  }

  final Widget resolvedChild = child!;
  if (resolvedChild is AppSvgIcon) {
    return AppSvgIcon(
      key: resolvedChild.key,
      icon: resolvedChild.icon,
      color: useSourceColors ? null : contentColor,
      size: resolvedChild.size ?? iconSize,
      isSelected: resolvedChild.isSelected,
      useSourceColors: useSourceColors,
    );
  }
  if (resolvedChild is AppText) {
    return AppText(
      resolvedChild.data,
      key: resolvedChild.key,
      variant: resolvedChild.variant,
      color: contentColor,
      textAlign: resolvedChild.textAlign,
    );
  }
  return IconTheme(
    data: IconThemeData(color: contentColor, size: iconSize),
    child: DefaultTextStyle.merge(
      style: AppTextStyle.body.copyWith(color: contentColor),
      child: resolvedChild,
    ),
  );
}

/// Builds a standardized mode toggle button for canvas overlays.
///
/// Visual behavior is consistent across overlays: the shared button background
/// comes from [AppColors.buttonBackground], selected and pressed buttons use
/// [AppColors.buttonSelected], and icon tint comes from
/// [AppButtonContentSemantic.enabled].
Widget buildOverlayModeButton({
  required String tooltip,
  required AppIcon icon,
  required MouseCursor cursor,
  double size = AppInteraction.imagePlacementButtonSize,
  double iconSize = AppLayout.iconSize,
  bool isSelected = false,
  VoidCallback? onTap,
  GestureDragStartCallback? onPanStart,
  GestureDragUpdateCallback? onPanUpdate,
  GestureDragEndCallback? onPanEnd,
  GestureDragCancelCallback? onPanCancel,
}) {
  return buildOverlayCircleButton(
    tooltip: tooltip,
    icon: icon,
    contentSemantic: AppButtonContentSemantic.enabled,
    cursor: cursor,
    size: size,
    showBorder: false,
    iconSize: iconSize,
    isSelected: isSelected,
    onTap: onTap,
    onPanStart: onPanStart,
    onPanUpdate: onPanUpdate,
    onPanEnd: onPanEnd,
    onPanCancel: onPanCancel,
  );
}

/// Builds the floating feedback bubble used by selection and transform controls.
Widget buildOverlayFeedbackBubble({required String label}) {
  return Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.small,
      vertical: AppSpacing.small,
    ),
    decoration: _overlayPanelDecoration(
      color: AppColors.surface,
      radius: AppRadius.medium,
    ),
    child: AppText(
      label,
      variant: AppTextVariant.bodyBold,
      color: AppColors.white,
    ),
  );
}

/// The translucent rounded panel (hairline light border + soft drop shadow)
/// shared by overlay feedback bubbles and control surfaces.
BoxDecoration _overlayPanelDecoration({required Color color, required double radius}) {
  return BoxDecoration(
    color: color.withValues(alpha: _overlayControlSurfaceAlpha),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: AppColors.white.withValues(alpha: _overlayControlBorderAlpha),
      width: AppStroke.thin,
    ),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: AppColors.black.withValues(alpha: _overlayControlShadowAlpha),
        blurRadius: AppSpacing.large,
        offset: const Offset(0, AppSpacing.small),
      ),
    ],
  );
}

/// Inner padding [buildOverlayControlSurface] leaves around its content on
/// every side.
const double overlayControlSurfacePadding = AppSpacing.small;

/// The surface every group of controls floating over the canvas sits on.
final BoxDecoration overlayControlSurfaceDecoration = _overlayPanelDecoration(
  color: AppColors.overlayDark,
  radius: AppRadius.large,
);

/// Wraps overlay actions in a shared surface so related controls scan as one unit.
Widget buildOverlayControlSurface({
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(overlayControlSurfacePadding),
}) {
  return DecoratedBox(
    decoration: overlayControlSurfaceDecoration,
    child: Padding(
      padding: padding,
      child: child,
    ),
  );
}

/// Builds the shared positioned scaffold for selection and transform overlay controls.
Widget buildPositionedOverlayControls({
  required double left,
  required OverlayPlacement placement,
  required double spacing,
  required List<Widget> controlGroups,
  required bool isFeedbackVisible,
  required Widget feedbackBubble,
}) {
  final Widget feedbackSpacer = SizedBox(height: spacing);
  final Widget buttonsRow = Row(
    mainAxisSize: MainAxisSize.min,
    spacing: spacing,
    children: controlGroups,
  );

  return Positioned(
    left: left,
    top: placement.positionedTop,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: placement.orderedColumnChildren(
        buttonsRow: buttonsRow,
        isFeedbackVisible: isFeedbackVisible,
        feedbackBubble: feedbackBubble,
        feedbackSpacer: feedbackSpacer,
      ),
    ),
  );
}

/// Builds the standard Cancel (red X) and Apply (check) button row used by
/// canvas overlays such as transform, image placement, eye dropper and the
/// gradient-fill session, in the order every dialog has them: the button that
/// finishes comes last. [confirmKey] / [cancelKey] key the two buttons.
Widget buildOverlayConfirmCancelButtons({
  required AppLocalizations l10n,
  required VoidCallback onConfirm,
  required VoidCallback onCancel,
  double buttonSize = AppInteraction.imagePlacementButtonSize,
  double spacing = AppInteraction.imagePlacementButtonSpacing,
  double iconSize = AppLayout.iconSize,
  Key? confirmKey,
  Key? cancelKey,
}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    spacing: spacing,
    children: <Widget>[
      buildOverlayCircleButton(
        key: cancelKey,
        tooltip: tooltipWithShortcut(l10n.cancel, singleKeyShortcut(ShortcutKeys.escape))!,
        icon: AppIcon.close,
        contentSemantic: AppButtonContentSemantic.dangerous,
        cursor: SystemMouseCursors.click,
        size: buttonSize,
        iconSize: iconSize,
        onTap: onCancel,
      ),
      buildOverlayCircleButton(
        key: confirmKey,
        tooltip: l10n.apply,
        icon: AppIcon.check,
        contentSemantic: AppButtonContentSemantic.enabled,
        cursor: SystemMouseCursors.click,
        size: buttonSize,
        iconSize: iconSize,
        onTap: onConfirm,
      ),
    ],
  );
}

/// Returns a [Positioned] that places a [size]d [child] centred on [center].
///
/// Only the top-left corner is pinned (via [Rect.fromCenter]); the child keeps
/// its own size and loose constraints, exactly like a hand-written
/// `Positioned(left: center.dx - width / 2, top: center.dy - height / 2)`.
Positioned centeredPositioned({
  required Offset center,
  required Size size,
  required Widget child,
  Key? key,
}) {
  final Rect bounds = Rect.fromCenter(center: center, width: size.width, height: size.height);
  return Positioned(
    key: key,
    left: bounds.left,
    top: bounds.top,
    child: child,
  );
}

/// What one button of a [buildOverlayModeRow] does: whether it shows as
/// selected, and its tap and drag handlers.
class OverlayModeAction {
  /// Creates a mode-button behaviour; every handler is optional.
  const OverlayModeAction({
    this.isSelected = false,
    this.onTap,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
    this.onPanCancel,
  });

  /// Whether the button shows as the active mode.
  final bool isSelected;

  /// Called on a tap.
  final VoidCallback? onTap;

  /// Called when a drag starts on the button.
  final GestureDragStartCallback? onPanStart;

  /// Called for each drag movement.
  final GestureDragUpdateCallback? onPanUpdate;

  /// Called when a drag ends.
  final GestureDragEndCallback? onPanEnd;

  /// Called when a drag is cancelled.
  final GestureDragCancelCallback? onPanCancel;
}

/// Buttons in a [buildOverlayModeRow]: translate, scale, rotate, transform.
const int overlayModeButtonCount = AppMath.four;

/// Builds the translate / scale / rotate / transform mode row the selection
/// and transform overlays share, on its control surface. The button order
/// matches [overlayTranslateButtonIndex], [overlayScaleButtonIndex] and
/// [overlayRotateButtonIndex], so [overlayModeHandleCenter] finds them.
Widget buildOverlayModeRow({
  required AppLocalizations l10n,
  required double buttonSize,
  required double iconSize,
  required double spacing,
  required OverlayModeAction translate,
  required OverlayModeAction scale,
  required OverlayModeAction rotate,
  required OverlayModeAction transform,
}) {
  Widget button(String tooltip, AppIcon icon, MouseCursor cursor, OverlayModeAction action) {
    return buildOverlayModeButton(
      tooltip: tooltip,
      icon: icon,
      cursor: cursor,
      size: buttonSize,
      iconSize: iconSize,
      isSelected: action.isSelected,
      onTap: action.onTap,
      onPanStart: action.onPanStart,
      onPanUpdate: action.onPanUpdate,
      onPanEnd: action.onPanEnd,
      onPanCancel: action.onPanCancel,
    );
  }

  return buildOverlayControlSurface(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: spacing,
      children: <Widget>[
        button(l10n.translate, AppIcon.move, SystemMouseCursors.move, translate),
        button(l10n.scale, AppIcon.openInFull, SystemMouseCursors.grab, scale),
        button(l10n.resizeRotate, AppIcon.rotateRight, SystemMouseCursors.grab, rotate),
        button(l10n.transform, AppIcon.transform, SystemMouseCursors.click, transform),
      ],
    ),
  );
}

/// Index of the translate (move) button in an overlay mode-button row.
const int overlayTranslateButtonIndex = AppMath.zero;

/// Index of the uniform-scale button in an overlay mode-button row.
const int overlayScaleButtonIndex = AppMath.one;

/// Index of the rotate button in an overlay mode-button row.
const int overlayRotateButtonIndex = AppMath.pair;

/// Returns the content width of an overlay row of [buttonCount] buttons of
/// [buttonSize] separated by [spacing] (no surface padding).
double overlayControlGroupContentWidth({
  required double buttonSize,
  required double spacing,
  required int buttonCount,
}) {
  final int gapCount = max(AppMath.zero, buttonCount - AppMath.one);
  return (buttonSize * buttonCount) + (spacing * gapCount);
}

/// Returns the full width of [buildOverlayControlSurface] groups laid out in
/// one row by [buildPositionedOverlayControls]: group `i` holds
/// `groupButtonCounts[i]` buttons, buttons and groups sit [spacing] apart, and
/// every group carries its [overlayControlSurfacePadding] on both sides.
double overlayControlRowWidth({
  required double buttonSize,
  required double spacing,
  required List<int> groupButtonCounts,
}) {
  double width = spacing * max(AppMath.zero, groupButtonCounts.length - AppMath.one);
  for (final int buttonCount in groupButtonCounts) {
    width +=
        overlayControlGroupContentWidth(buttonSize: buttonSize, spacing: spacing, buttonCount: buttonCount) +
        overlayControlSurfacePadding * AppMath.pair;
  }
  return width;
}

/// Returns the screen-space centre of the mode button at [buttonIndex] in a
/// mode row whose control surface's top-left corner is at ([surfaceLeft],
/// [surfaceTop]); the surface padding is accounted for here.
///
/// Drag-to-scale and drag-to-rotate mode buttons use this centre as the
/// virtual handle their drag deltas are applied to.
Offset overlayModeHandleCenter({
  required double surfaceLeft,
  required double surfaceTop,
  required double buttonSize,
  required double spacing,
  required int buttonIndex,
}) {
  return Offset(
    surfaceLeft + overlayControlSurfacePadding + (buttonSize + spacing) * buttonIndex + buttonSize / AppMath.pair,
    surfaceTop + overlayControlSurfacePadding + buttonSize / AppMath.pair,
  );
}

/// Returns the uniform scale factor produced by dragging the virtual handle at
/// [handleCenter] by [dragDelta] relative to [pivot].
///
/// Returns `null` when the handle sits on the pivot (distance at or below
/// [AppMath.tinyPercentage]) so callers skip the degenerate update.
double? scaleFactorForHandleDrag({
  required Offset handleCenter,
  required Offset pivot,
  required Offset dragDelta,
}) {
  final double previousDistance = (handleCenter - pivot).distance;
  if (previousDistance <= AppMath.tinyPercentage) {
    return null;
  }
  final double currentDistance = (handleCenter + dragDelta - pivot).distance;
  return currentDistance / previousDistance;
}

/// Returns the rotation (radians) produced by dragging the virtual handle at
/// [handleCenter] by [dragDelta] around [pivot].
double angleDeltaForHandleDrag({
  required Offset handleCenter,
  required Offset pivot,
  required Offset dragDelta,
}) {
  final Offset pointer = handleCenter + dragDelta;
  final double previousAngle = atan2(handleCenter.dy - pivot.dy, handleCenter.dx - pivot.dx);
  final double currentAngle = atan2(pointer.dy - pivot.dy, pointer.dx - pivot.dx);
  return currentAngle - previousAngle;
}

/// A draggable handle that shows X/Y coordinates while being dragged.
///
/// Used by both the selection overlay and the transform overlay.
class OverlayDragHandle extends StatelessWidget {
  /// Creates an [OverlayDragHandle].
  const OverlayDragHandle({
    super.key,
    required this.position,
    required this.cursor,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
    this.onPanCancel,
    this.size = AppInteraction.selectionHandleSize,
    this.borderRadius = AppRadius.large,
    this.backgroundColor = AppColors.overlayDark,
    this.borderColor = AppColors.overlayLight,
  });

  /// Background color of the handle box.
  final Color backgroundColor;

  /// Border color of the handle box.
  final Color borderColor;

  /// Corner radius of the handle box.
  final double borderRadius;

  /// Mouse cursor shown when hovering.
  final MouseCursor cursor;

  /// Called when the drag is canceled.
  final GestureDragCancelCallback? onPanCancel;

  /// Called when the drag ends.
  final VoidCallback? onPanEnd;

  /// Called when the drag starts.
  final GestureDragStartCallback? onPanStart;

  /// Called on every drag update.
  final void Function(DragUpdateDetails)? onPanUpdate;

  /// Screen-space position of the handle center.
  final Offset position;

  /// Base size of the handle in logical pixels.
  final double size;
  @override
  Widget build(BuildContext context) {
    final double activeSize = size * AppVisual.previewTextScale;

    return centeredPositioned(
      center: position,
      size: Size.square(activeSize),
      child: GestureDetector(
        onPanStart: onPanStart,
        onPanUpdate: onPanUpdate,
        onPanEnd: (DragEndDetails _) => onPanEnd?.call(),
        onPanCancel: onPanCancel,
        child: MouseRegion(
          cursor: cursor,
          child: Container(
            width: activeSize,
            height: activeSize,
            decoration: BoxDecoration(
              color: backgroundColor,
              border: Border.all(color: borderColor, width: AppStroke.regular),
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: Center(
              child: AppText(
                _coordinatesFormat
                    .replaceFirst(_placeholderX, position.dx.toInt().toString())
                    .replaceFirst(_placeholderY, position.dy.toInt().toString()),
                textAlign: TextAlign.center,
                variant: AppTextVariant.label,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Adds Escape key handling to an overlay [State] class.
///
/// Manages a [FocusNode] lifecycle and requests focus when the widget mounts.
/// When the Escape key is pressed, [onEscapePressed] is called.
///
/// Usage:
/// ```dart
/// class _MyState extends State<MyWidget> with EscapeFocusMixin {
///   @override
///   void onEscapePressed() => widget.onCancel();
///
///   @override
///   Widget build(BuildContext context) {
///     return wrapWithEscapeFocus(child: ...);
///   }
/// }
/// ```
mixin EscapeFocusMixin<T extends StatefulWidget> on State<T> {
  late FocusNode _escapeFocusNode;

  /// Called when the user presses the Escape key while this widget has focus.
  void onEscapePressed();

  @override
  void initState() {
    super.initState();
    _escapeFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _escapeFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _escapeFocusNode.dispose();
    super.dispose();
  }

  /// Wraps [child] in a [Focus] widget that calls [onEscapePressed] on Escape.
  Widget wrapWithEscapeFocus({required Widget child}) {
    return Focus(
      focusNode: _escapeFocusNode,
      onKeyEvent: (FocusNode _, KeyEvent _) {
        if (HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.escape)) {
          onEscapePressed();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }
}

/// Result of [computeOverlayPlacement]: pre-computed vertical positioning
/// values for an overlay controls row (mode buttons + optional feedback bubble).
class OverlayPlacement {
  const OverlayPlacement._({
    required this.positionedTop,
    required this.controlsTop,
    required this.centeredTop,
    required this.isFlippedToBottom,
    required this.isCentered,
  });

  /// Top offset for the outermost [Positioned] widget.
  final double positionedTop;

  /// Top offset of the buttons row itself (used for handle-centre calculations).
  final double controlsTop;

  /// Vertical mid-point used when placement falls back to centred.
  final double centeredTop;

  /// Whether the controls were flipped below the content to avoid top clipping.
  final bool isFlippedToBottom;

  /// Whether the controls were centred because both top and bottom would clip.
  final bool isCentered;

  /// Returns the children for a [Column] in the correct order for this placement.
  ///
  /// The feedback bubble appears above the buttons row for top/centred placement,
  /// and below for bottom placement.
  List<Widget> orderedColumnChildren({
    required Widget buttonsRow,
    required bool isFeedbackVisible,
    required Widget feedbackBubble,
    required Widget feedbackSpacer,
  }) {
    if (isFlippedToBottom) {
      return <Widget>[
        buttonsRow,
        if (isFeedbackVisible) feedbackSpacer,
        if (isFeedbackVisible) feedbackBubble,
      ];
    }
    return <Widget>[
      if (isFeedbackVisible) feedbackBubble,
      if (isFeedbackVisible) feedbackSpacer,
      buttonsRow,
    ];
  }
}

/// Computes the vertical placement for an overlay controls row, avoiding
/// viewport clipping at both top and bottom edges.
///
/// Pass [idealTop] (the preferred top-above-content position) and [bottomTop]
/// (the fallback position below content). When both positions would clip,
/// the controls are centred between [viewportTop] and [viewportHeight].
///
/// [viewportTop] is where the room for them starts: below a toolbar floating
/// over the canvas, or the top of the view.
///
/// [buttonSize] and [spacing] are the ones the row is built with; a finger or
/// a phone gets other sizes than a mouse does.
OverlayPlacement computeOverlayPlacement({
  required double viewportHeight,
  required double idealTop,
  required double bottomTop,
  required double buttonSize,
  required double spacing,
  required bool isFeedbackVisible,
  double viewportTop = 0,
}) {
  final double rowHeight = buttonSize + overlayControlSurfacePadding * AppMath.pair;
  final double controlsHeight = isFeedbackVisible ? buttonSize + spacing + rowHeight : rowHeight;

  final double topPositionedTop = isFeedbackVisible ? idealTop - buttonSize : idealTop;
  final bool topClips = topPositionedTop < viewportTop;
  final bool bottomClips = bottomTop + controlsHeight > viewportHeight;

  final bool isBottom = topClips && !bottomClips;
  final bool isCentered = topClips && bottomClips;
  final double centeredTop = max(viewportTop, (viewportTop + viewportHeight - controlsHeight) / AppMath.pair);
  final double controlsTop = isCentered
      ? centeredTop + (isFeedbackVisible ? buttonSize + spacing : 0)
      : (isBottom ? bottomTop : idealTop);
  final double positionedTop = isCentered
      ? centeredTop
      : isBottom
      ? controlsTop
      : isFeedbackVisible
      ? controlsTop - buttonSize
      : controlsTop;

  return OverlayPlacement._(
    positionedTop: positionedTop,
    controlsTop: controlsTop,
    centeredTop: centeredTop,
    isFlippedToBottom: isBottom,
    isCentered: isCentered,
  );
}
