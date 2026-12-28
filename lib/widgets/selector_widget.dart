import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/draw_path_helper.dart';
import 'package:fpaint/helpers/platform_modifiers.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/overlay_gesture_feedback.dart';
import 'package:fpaint/models/selection_command.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/selector_model.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/effect_preview_bottom_sheet.dart';
import 'package:fpaint/widgets/marching_ants_path.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/overlay_control_fit.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';

/// The non-readout drag running on the selection overlay; scale and rotate
/// readouts live in [OverlayGestureFeedback].
enum _SelectionOverlayDragMode {
  none,
  translate,
  resize,
}

typedef DuplicateMoveCallback = Future<void> Function(Offset offset, bool duplicateOnNewLayer);

/// A widget that displays a selection rectangle with handles for resizing and moving.
class SelectionRectWidget extends StatefulWidget {
  /// Creates a [SelectionRectWidget].
  ///
  /// The [path1] parameter specifies the primary path of the selection rectangle.
  /// The [path2] parameter specifies an optional secondary path for the selection rectangle.
  /// The [onDrag] parameter is a callback that is called when the selection rectangle is dragged.
  /// The [onResize] parameter is a callback that is called when the selection rectangle is resized.
  /// The [enableMoveAndResize] parameter specifies whether the selection rectangle can be moved and resized.
  const SelectionRectWidget({
    super.key,
    required this.path1,
    required this.path2,
    required this.onDrag,
    this.onDuplicateMove,
    required this.onScale,
    required this.onResize,
    required this.onRotate,
    required this.onToggleTransformMode,
    required this.onCancel,
    required this.onCopy,
    required this.onDuplicate,
    required this.onEffectSelected,
    this.enableMoveAndResize = true,
    this.isDrawing = false,
    this.controlsArea,
  });

  /// The part of the canvas the contextual toolbar must stay in, or null to
  /// let it follow the selection anywhere.
  final Rect? controlsArea;

  /// Whether the selection rectangle can be moved and resized.
  final bool enableMoveAndResize;

  /// Whether a new selection is actively being drawn.
  final bool isDrawing;

  /// A callback that cancels the selection.
  final VoidCallback onCancel;

  /// A callback that copies the selection to the clipboard.
  final Future<void> Function() onCopy;

  /// A callback that is called when the selection rectangle is dragged.
  final void Function(Offset) onDrag;

  /// A callback that duplicates the selection (copy then paste).
  final Future<void> Function() onDuplicate;

  /// A callback that duplicates the selection and starts moving the duplicate.
  final DuplicateMoveCallback? onDuplicateMove;

  /// Called when the user selects an effect from the popup menu.
  /// Receives the chosen [SelectionEffect] and the [BuildContext] of the
  /// popup button so the caller can start a live preview and show a bottom sheet.
  final Future<void> Function(SelectionEffect effect, BuildContext context) onEffectSelected;

  /// A callback that is called when the selection rectangle is resized.
  final void Function(NineGridHandle, Offset) onResize;

  /// A callback that is called when the selection is rotated by [angleRadians].
  final void Function(double angleRadians) onRotate;

  /// A callback that is called when the selection is uniformly scaled.
  final void Function(double factor) onScale;

  /// A callback that toggles between resize/rotate and perspective/skew modes.
  final VoidCallback onToggleTransformMode;

  /// The primary path of the selection rectangle.
  final Path? path1;

  /// An optional secondary path for the selection rectangle.
  final Path? path2;
  @override
  State<SelectionRectWidget> createState() => _SelectionRectWidgetState();
}

/// Metadata describing one resize handle of the selection rectangle.
class _HandleDescriptor {
  const _HandleDescriptor({
    required this.handle,
    required this.cursor,
    required this.position,
  });

  /// The mouse cursor to show while hovering.
  final MouseCursor cursor;

  /// Which grid handle this represents.
  final NineGridHandle handle;

  /// Computes the screen position from the selection bounds.
  final Offset Function(Rect bounds) position;
}

/// All eight resize handles around the selection rectangle.
const List<_HandleDescriptor> _resizeHandles = <_HandleDescriptor>[
  _HandleDescriptor(
    handle: NineGridHandle.topLeft,
    cursor: SystemMouseCursors.resizeUpLeft,
    position: _topLeft,
  ),
  _HandleDescriptor(
    handle: NineGridHandle.topRight,
    cursor: SystemMouseCursors.resizeUpRight,
    position: _topRight,
  ),
  _HandleDescriptor(
    handle: NineGridHandle.bottomLeft,
    cursor: SystemMouseCursors.resizeDownLeft,
    position: _bottomLeft,
  ),
  _HandleDescriptor(
    handle: NineGridHandle.bottomRight,
    cursor: SystemMouseCursors.resizeDownRight,
    position: _bottomRight,
  ),
  _HandleDescriptor(
    handle: NineGridHandle.left,
    cursor: SystemMouseCursors.resizeLeft,
    position: _centerLeft,
  ),
  _HandleDescriptor(
    handle: NineGridHandle.right,
    cursor: SystemMouseCursors.resizeRight,
    position: _centerRight,
  ),
  _HandleDescriptor(
    handle: NineGridHandle.top,
    cursor: SystemMouseCursors.resizeUp,
    position: _centerTop,
  ),
  _HandleDescriptor(
    handle: NineGridHandle.bottom,
    cursor: SystemMouseCursors.resizeDown,
    position: _centerBottom,
  ),
];

const int _selectionQuickActionButtonCount = AppMath.triple;

Offset _topLeft(Rect b) => b.topLeft;
Offset _topRight(Rect b) => b.topRight;
Offset _bottomLeft(Rect b) => b.bottomLeft;
Offset _bottomRight(Rect b) => b.bottomRight;
Offset _centerLeft(Rect b) => Offset(b.left, b.center.dy);
Offset _centerRight(Rect b) => Offset(b.right, b.center.dy);
Offset _centerTop(Rect b) => Offset(b.center.dx, b.top);
Offset _centerBottom(Rect b) => Offset(b.center.dx, b.bottom);

class _SelectionRectWidgetState extends State<SelectionRectWidget> with EscapeFocusMixin<SelectionRectWidget> {
  Size _activeResizeDimensions = Size.zero;
  _SelectionOverlayDragMode _dragMode = _SelectionOverlayDragMode.none;
  bool _duplicateMoveOnNewLayer = false;
  final OverlayGestureFeedback _gestureFeedback = OverlayGestureFeedback();
  bool _isDuplicateMovePending = false;
  Offset _pendingDuplicateMoveDelta = Offset.zero;
  @override
  Widget build(BuildContext context) {
    if (widget.path1 == null) {
      return const SizedBox();
    }

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ShellProvider? shellProvider = ShellProvider.maybeOf(context);
    final InteractionLayoutProfile interactionProfile =
        shellProvider?.interactionLayoutProfile ?? AppInteractionProfiles.mouse;
    final double handleSize = interactionProfile.dragHandleSize;
    final bool showQuickActions = widget.enableMoveAndResize && !widget.isDrawing;
    final Rect bounds = widget.path1!.getBounds();
    final List<int> groupButtonCounts = <int>[
      overlayModeButtonCount,
      if (showQuickActions) _selectionQuickActionButtonCount,
    ];
    final OverlayControlFit controlFit = OverlayControlFit.resolve(
      profile: interactionProfile,
      groupButtonCounts: groupButtonCounts,
      centerX: bounds.center.dx,
      area: widget.controlsArea,
    );
    final double modeToggleSize = controlFit.buttonSize;
    final double contextualToolbarWidth = overlayControlRowWidth(
      buttonSize: controlFit.buttonSize,
      spacing: controlFit.spacing,
      groupButtonCounts: groupButtonCounts,
    );
    final double width = max(
      bounds.left + bounds.width + handleSize,
      controlFit.left + contextualToolbarWidth,
    );

    final double rotationOverhead = widget.enableMoveAndResize
        ? AppInteraction.selectionToolbarMargin + modeToggleSize
        : 0;
    final double height = bounds.bottom + bounds.height + handleSize + rotationOverhead;

    final List<Widget> stackChildren = <Widget>[
      AnimatedMarchingAntsPath(path: widget.path1!),
      if (widget.path2 != null) AnimatedMarchingAntsPath(path: widget.path2!),
      _buildModeControls(
        bounds,
        l10n,
        interactionProfile,
        controlFit,
        showQuickActions: showQuickActions,
      ),
    ];

    if (widget.enableMoveAndResize) {
      stackChildren.add(
        OverlayDragHandle(
          position: bounds.center,
          size: handleSize,
          cursor: SystemMouseCursors.move,
          onPanStart: (DragStartDetails _) => _beginTranslateFeedback(),
          onPanUpdate: (DragUpdateDetails details) => _handleMoveDelta(details.delta),
          onPanEnd: _endFeedback,
          onPanCancel: _endFeedback,
        ),
      );

      for (final _HandleDescriptor desc in _resizeHandles) {
        stackChildren.add(
          OverlayDragHandle(
            position: desc.position(bounds),
            size: handleSize,
            cursor: desc.cursor,
            onPanUpdate: (DragUpdateDetails details) {
              widget.onResize(desc.handle, details.delta);
              _updateResizeFeedback();
            },
            onPanEnd: _endFeedback,
          ),
        );
      }
    }

    return wrapWithEscapeFocus(
      child: SizedBox(
        width: width < 0 ? 0 : width,
        height: height < 0 ? 0 : height,
        child: Stack(children: stackChildren),
      ),
    );
  }

  @override
  void onEscapePressed() => widget.onCancel();
  void _beginRotateFeedback() {
    setState(() {
      _dragMode = _SelectionOverlayDragMode.none;
      _gestureFeedback.beginRotate();
    });
  }

  void _beginScaleFeedback() {
    setState(() {
      _dragMode = _SelectionOverlayDragMode.none;
      _gestureFeedback.beginScale();
    });
  }

  void _beginTranslateFeedback() {
    _duplicateMoveOnNewLayer = false;
    _pendingDuplicateMoveDelta = Offset.zero;
    _isDuplicateMovePending = false;
    setState(() {
      _gestureFeedback.end();
      _dragMode = _SelectionOverlayDragMode.translate;
    });
  }

  /// Builds the contextual selection toolbar and feedback bubble.
  Widget _buildModeControls(
    Rect bounds,
    AppLocalizations l10n,
    InteractionLayoutProfile interactionProfile,
    OverlayControlFit controlFit, {
    required bool showQuickActions,
  }) {
    final double buttonSize = controlFit.buttonSize;
    final double spacing = controlFit.spacing;
    final double iconSize = interactionProfile.iconSize;
    final double viewportHeight = MediaQuery.sizeOf(context).height;
    final double snappedControlsTop =
        _controlsTopInArea(bounds, interactionProfile.dragHandleSize, buttonSize) ??
        MediaQuery.paddingOf(context).top + AppLayout.shellTopBarHeight + AppSpacing.small;
    final OverlayPlacement placement = computeOverlayPlacement(
      viewportHeight: viewportHeight,
      idealTop: snappedControlsTop,
      bottomTop: snappedControlsTop,
      buttonSize: buttonSize,
      spacing: spacing,
      isFeedbackVisible: _isFeedbackVisible,
    );
    final double controlsLeft = controlFit.left;
    Offset handleCenter(int buttonIndex) => overlayModeHandleCenter(
      surfaceLeft: controlsLeft,
      surfaceTop: placement.controlsTop,
      buttonSize: buttonSize,
      spacing: spacing,
      buttonIndex: buttonIndex,
    );
    final Offset scaleHandleCenter = handleCenter(overlayScaleButtonIndex);
    final Offset rotateHandleCenter = handleCenter(overlayRotateButtonIndex);

    final Widget feedbackBubble = buildOverlayFeedbackBubble(label: _feedbackLabel(l10n));
    final Widget modeButtons = buildOverlayModeRow(
      l10n: l10n,
      buttonSize: buttonSize,
      iconSize: iconSize,
      spacing: spacing,
      translate: OverlayModeAction(
        isSelected: _dragMode == _SelectionOverlayDragMode.translate,
        onPanStart: (DragStartDetails _) => _beginTranslateFeedback(),
        onPanUpdate: (DragUpdateDetails details) => _handleMoveDelta(details.delta),
        onPanEnd: (DragEndDetails _) => _endFeedback(),
        onPanCancel: _endFeedback,
      ),
      scale: OverlayModeAction(
        isSelected: _gestureFeedback.isScaleVisible,
        onPanStart: (DragStartDetails _) => _beginScaleFeedback(),
        onPanUpdate: (DragUpdateDetails details) {
          final double? factor = scaleFactorForHandleDrag(
            handleCenter: scaleHandleCenter,
            pivot: bounds.center,
            dragDelta: details.delta,
          );
          if (factor == null) {
            return;
          }
          _updateScaleFeedback(factor);
          widget.onScale(factor);
        },
        onPanEnd: (DragEndDetails _) => _endFeedback(),
        onPanCancel: _endFeedback,
      ),
      rotate: OverlayModeAction(
        isSelected: _gestureFeedback.isRotationVisible,
        onPanStart: (DragStartDetails _) => _beginRotateFeedback(),
        onPanUpdate: (DragUpdateDetails details) {
          final double angleDelta = angleDeltaForHandleDrag(
            handleCenter: rotateHandleCenter,
            pivot: bounds.center,
            dragDelta: details.delta,
          );
          _updateRotateFeedback(angleDelta);
          widget.onRotate(angleDelta);
        },
        onPanEnd: (DragEndDetails _) => _endFeedback(),
        onPanCancel: _endFeedback,
      ),
      transform: OverlayModeAction(onTap: widget.onToggleTransformMode),
    );
    final Widget? quickActions = showQuickActions
        ? buildOverlayControlSurface(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: spacing,
              children: <Widget>[
                buildOverlayCircleButton(
                  tooltip: SelectionCommand.copy.tooltip(l10n),
                  icon: SelectionCommand.copy.icon,
                  contentSemantic: AppButtonContentSemantic.enabled,
                  cursor: SystemMouseCursors.click,
                  showBorder: false,
                  size: buttonSize,
                  iconSize: iconSize,
                  onTap: () => _handleCopy(l10n),
                ),
                buildOverlayCircleButton(
                  tooltip: SelectionCommand.duplicate.tooltip(l10n),
                  icon: SelectionCommand.duplicate.icon,
                  contentSemantic: AppButtonContentSemantic.enabled,
                  cursor: SystemMouseCursors.click,
                  size: buttonSize,
                  showBorder: false,
                  iconSize: iconSize,
                  onTap: _handleDuplicate,
                ),
                _EffectsPopupButton(
                  l10n: l10n,
                  buttonSize: buttonSize,
                  iconSize: iconSize,
                  onEffectSelected: widget.onEffectSelected,
                ),
              ],
            ),
          )
        : null;

    return buildPositionedOverlayControls(
      left: controlsLeft,
      placement: placement,
      spacing: spacing,
      controlGroups: <Widget>[modeButtons, ?quickActions],
      isFeedbackVisible: _isFeedbackVisible,
      feedbackBubble: feedbackBubble,
    );
  }

  /// The top of the contextual toolbar inside [SelectionRectWidget.controlsArea]:
  /// its top edge, or just below the selection's top handles when those are in
  /// the way. Null without an area to stay in.
  double? _controlsTopInArea(Rect bounds, double handleSize, double buttonSize) {
    final double? areaTop = widget.controlsArea?.top;
    if (areaTop == null) {
      return null;
    }
    final double toolbarBottom = areaTop + buttonSize + overlayControlSurfacePadding * AppMath.pair;
    final double handlesTop = bounds.top - handleSize / AppMath.pair;
    final double handlesBottom = bounds.top + handleSize / AppMath.pair;
    final bool overlapsHandles = handlesTop < toolbarBottom && handlesBottom > areaTop;
    return overlapsHandles ? handlesBottom + AppSpacing.small : areaTop;
  }

  bool get _duplicateMoveCreatesNewLayer {
    return HardwareKeyboard.instance.isShiftPressed;
  }

  /// Clears any transient drag state and hides the current feedback bubble.
  void _endFeedback() {
    _duplicateMoveOnNewLayer = false;
    _pendingDuplicateMoveDelta = Offset.zero;
    _isDuplicateMovePending = false;
    setState(() {
      _dragMode = _SelectionOverlayDragMode.none;
      _gestureFeedback.end();
      _activeResizeDimensions = Size.zero;
    });
  }

  /// Returns the localized label for the active feedback bubble.
  String _feedbackLabel(AppLocalizations l10n) {
    if (widget.isDrawing && widget.path1 != null) {
      final Rect bounds = widget.path1!.getBounds();
      return l10n.dimensionsValue(
        bounds.width.round(),
        bounds.height.round(),
      );
    }
    switch (_gestureFeedback.kind) {
      case OverlayFeedbackKind.scale:
        return l10n.percentageValue(_gestureFeedback.scalePercent.round());
      case OverlayFeedbackKind.rotate:
        return l10n.degreesValue(_gestureFeedback.rotationDegrees.round());
      case OverlayFeedbackKind.none:
        break;
    }
    switch (_dragMode) {
      case _SelectionOverlayDragMode.resize:
        return l10n.dimensionsValue(
          _activeResizeDimensions.width.round(),
          _activeResizeDimensions.height.round(),
        );
      case _SelectionOverlayDragMode.translate:
      case _SelectionOverlayDragMode.none:
        return '';
    }
  }

  /// Drains queued modifier-assisted move deltas into the duplicate-move
  /// callback so the selection only duplicates once per drag gesture.
  Future<void> _flushDuplicateMove() async {
    try {
      while (_pendingDuplicateMoveDelta != Offset.zero) {
        final Offset moveDelta = _pendingDuplicateMoveDelta;
        _pendingDuplicateMoveDelta = Offset.zero;
        await widget.onDuplicateMove!(moveDelta, _duplicateMoveOnNewLayer);
        if (!mounted) {
          return;
        }
      }
    } finally {
      _isDuplicateMovePending = false;
    }
  }

  /// Executes the copy action and confirms it with a transient snackbar.
  Future<void> _handleCopy(AppLocalizations l10n) async {
    await widget.onCopy();
    if (!mounted) {
      return;
    }
    context.showSnackBarMessage(l10n.copied);
  }

  /// Executes the duplicate action.
  Future<void> _handleDuplicate() async {
    await widget.onDuplicate();
  }

  /// Routes move deltas either to marquee translation or, when the platform
  /// duplicate modifier is held, to the duplicate-and-move handoff callback.
  void _handleMoveDelta(Offset delta) {
    if (_shouldDuplicateMoveGesture) {
      if (!_isDuplicateMovePending && _pendingDuplicateMoveDelta == Offset.zero) {
        _duplicateMoveOnNewLayer = _duplicateMoveCreatesNewLayer;
      }
      _pendingDuplicateMoveDelta += delta;
      if (_isDuplicateMovePending) {
        return;
      }
      _isDuplicateMovePending = true;
      unawaited(_flushDuplicateMove());
      return;
    }

    widget.onDrag(delta);
    _updateResizeFeedback();
  }

  bool get _isFeedbackVisible =>
      _gestureFeedback.isVisible || _dragMode == _SelectionOverlayDragMode.resize || widget.isDrawing;

  bool get _shouldDuplicateMoveGesture {
    if (widget.onDuplicateMove == null) {
      return false;
    }
    return isPrimaryAltModifierPressed();
  }

  /// Updates the resize dimensions feedback from the current path bounds.
  void _updateResizeFeedback() {
    if (widget.path1 == null) {
      return;
    }
    setState(() {
      _gestureFeedback.end();
      _dragMode = _SelectionOverlayDragMode.resize;
      final Rect bounds = widget.path1!.getBounds();
      _activeResizeDimensions = bounds.size;
    });
  }

  /// Accumulates [angleRadians] into the live rotation feedback and triggers
  /// haptic feedback when the cumulative angle crosses a snap interval.
  void _updateRotateFeedback(double angleRadians) {
    setState(() {
      _dragMode = _SelectionOverlayDragMode.none;
      _gestureFeedback.addRotation(angleRadians);
    });
  }

  /// Multiplies the live scale percentage by [factor] and triggers haptic
  /// feedback when the cumulative scale crosses a snap interval.
  void _updateScaleFeedback(double factor) {
    setState(() {
      _dragMode = _SelectionOverlayDragMode.none;
      _gestureFeedback.addScale(factor);
    });
  }
}

/// A circular button that opens a popup menu of [SelectionEffect] options.
class _EffectsPopupButton extends StatefulWidget {
  const _EffectsPopupButton({
    required this.l10n,
    required this.buttonSize,
    required this.iconSize,
    required this.onEffectSelected,
  });
  final double buttonSize;
  final double iconSize;
  final AppLocalizations l10n;
  final Future<void> Function(SelectionEffect effect, BuildContext context) onEffectSelected;
  @override
  State<_EffectsPopupButton> createState() => _EffectsPopupButtonState();
}

class _EffectsPopupButtonState extends State<_EffectsPopupButton> {
  @override
  Widget build(BuildContext context) {
    return buildOverlayCircleButton(
      key: Keys.effectsButton,
      tooltip: widget.l10n.effects,
      icon: AppIcon.autoFixHigh,
      showBorder: false,
      contentSemantic: AppButtonContentSemantic.enabled,
      cursor: SystemMouseCursors.click,
      size: widget.buttonSize,
      iconSize: widget.iconSize,
      onTap: () => _showEffectsMenu(context),
    );
  }

  /// Opens the selection effects menu below this button and forwards the
  /// chosen [SelectionEffect] to the caller.
  void _showEffectsMenu(BuildContext context) {
    showSelectionEffectsMenu(context, widget.l10n).then((SelectionEffect? selected) {
      if (mounted && selected != null) {
        // ignore: use_build_context_synchronously
        widget.onEffectSelected(selected, context);
      }
    });
  }
}
