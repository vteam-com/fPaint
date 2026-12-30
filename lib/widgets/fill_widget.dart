import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/marching_ants_path.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';

/// A widget that displays the fill controls for a gradient or solid color fill.
class FillWidget extends StatefulWidget {
  /// Creates a [FillWidget].
  ///
  /// The [fillModel] parameter specifies the fill model to use.
  /// The [onUpdate] parameter is a callback that is called when a gradient point is updated.
  const FillWidget({
    super.key,
    required this.fillModel,
    required this.onUpdate,
    required this.onApply,
    required this.onCancel,
    this.controlsArea,
  });

  /// The part of the canvas Apply and Cancel stay in; null to let them follow
  /// the gradient anywhere.
  final Rect? controlsArea;

  /// The fill model to use.
  final FillModel fillModel;

  /// Called to commit the live gradient-fill session (Apply).
  final VoidCallback onApply;

  /// Called to discard the live gradient-fill session (Cancel).
  final VoidCallback onCancel;

  /// A callback that is called when a gradient point is updated.
  final void Function(GradientPoint) onUpdate;
  @override
  State<FillWidget> createState() => _FillWidgetState();
}

class _FillWidgetState extends State<FillWidget> {
  bool showDetails = false;
  @override
  Widget build(BuildContext context) {
    final List<Widget> stackChildren = <Widget>[];

    // For radial gradients, show a circular marching ants path
    if (widget.fillModel.mode == FillMode.radial && widget.fillModel.gradientPoints.length >= AppMath.pair) {
      final Offset center = widget.fillModel.gradientPoints.first.offset;
      final Offset outerPoint = widget.fillModel.gradientPoints.last.offset;
      final double radius = (outerPoint - center).distance;

      final Path circlePath = Path()..addOval(Rect.fromCircle(center: center, radius: radius));

      stackChildren.add(
        AnimatedMarchingAntsPath(
          path: circlePath,
        ),
      );
    } else {
      // For linear gradients, show linear marching ants
      stackChildren.add(
        AnimatedMarchingAntsPath(
          linePointStart: widget.fillModel.gradientPoints.first.offset,
          linePointEnd: widget.fillModel.gradientPoints.last.offset,
        ),
      );
    }

    final int stopCount = widget.fillModel.gradientStopColors.length;
    for (int stopIndex = 0; stopIndex < stopCount; stopIndex++) {
      final bool isStartHandle = stopIndex == 0;
      final bool isEndHandle = stopIndex == stopCount - 1;
      final bool isEndpointHandle = isStartHandle || isEndHandle;
      final GradientPoint? draggablePoint = isStartHandle
          ? widget.fillModel.gradientPoints.first
          : (isEndHandle ? widget.fillModel.gradientPoints.last : null);

      stackChildren.add(
        _builFillKnob(
          key: Key('${Keys.gradientHandleKeyPrefixText}$stopIndex'),
          context: context,
          handleIndex: stopIndex,
          handleCount: stopCount,
          color: widget.fillModel.gradientStopColors[stopIndex],
          point: draggablePoint,
          canDragEndpoint: isEndpointHandle,
        ),
      );
    }

    // For linear gradients, show center dot at midpoint
    if (widget.fillModel.mode == FillMode.linear) {
      final Offset midPoint = widget.fillModel.centerPoint;
      const double centerDot = AppSpacing.small;
      stackChildren.add(
        centeredPositioned(
          center: midPoint,
          size: const Size.square(centerDot),
          child: Container(
            width: centerDot,
            height: centerDot,
            decoration: BoxDecoration(
              color: AppColors.black,
              shape: BoxShape.rectangle,
              border: Border.all(color: AppColors.white, width: AppStroke.thin),
              borderRadius: BorderRadius.circular(centerDot),
            ),
          ),
        ),
      );
    }
    // For radial gradients, the center is already clearly indicated by the first handle

    // Apply / Cancel controls for the live gradient session, anchored below the
    // gradient center so they stay clear of the color-stop handles.
    stackChildren.add(_buildSessionControls(context));

    return Stack(
      children: stackChildren,
    );
  }

  /// Builds a fill knob for the given gradient point.
  Widget _builFillKnob({
    required Key key,
    required BuildContext context,
    required Color color,
    required int handleIndex,
    required int handleCount,
    required GradientPoint? point,
    required bool canDragEndpoint,
  }) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);
    final double handleSize = profile.dragHandleSize * (showDetails ? AppVisual.previewTextScale : AppVisual.full);
    // The target reaches past the knob where a finger needs the room.
    final double targetSize = math.max(handleSize, profile.iconButtonSize);
    final Offset handleOffset = _handleOffsetForStop(
      stopIndex: handleIndex,
      stopCount: handleCount,
    );
    final bool isInnerHandle = handleIndex > 0 && handleIndex < handleCount - 1;

    return centeredPositioned(
      center: handleOffset,
      size: Size.square(targetSize),
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onPanUpdate: canDragEndpoint
            ? (DragUpdateDetails details) {
                setState(() {
                  showDetails = true;
                  point!.offset += details.delta;
                  widget.onUpdate(point);
                });
              }
            : isInnerHandle
            ? (DragUpdateDetails details) {
                _moveInnerHandleByDelta(
                  stopIndex: handleIndex,
                  delta: details.delta,
                );
              }
            : null,
        onPanEnd: (DragEndDetails _) => setState(() => showDetails = false),
        onTapDown: (TapDownDetails _) {
          setState(() {
            showDetails = true;
          });
        },
        onTapUp: (TapUpDetails _) {
          setState(() {
            showDetails = false;
          });
        },
        onTapCancel: () {
          setState(() {
            showDetails = false;
          });
        },
        onLongPress: () {
          final AppLocalizations l10n = context.l10n;

          showColorPicker(
            context: context,
            title: l10n.gradientPointColor,
            color: color,
            onSelectedColor: (Color selectedColor) {
              setState(() {
                // The model keeps the side-panel stop list and the endpoint
                // handles in step with the pick made on the canvas handle.
                widget.fillModel.setGradientStopColor(handleIndex, selectedColor);
                widget.onUpdate(point ?? widget.fillModel.gradientPoints.first);
              });
            },
          );
        },
        child: MouseRegion(
          cursor: canDragEndpoint || isInnerHandle ? SystemMouseCursors.move : SystemMouseCursors.click,
          child: Container(
            width: targetSize,
            height: targetSize,
            alignment: Alignment.center,
            child: Container(
              width: handleSize,
              height: handleSize,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: AppColors.white, width: AppStroke.thin),
                shape: BoxShape.circle,
              ),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.black, width: AppStroke.thin),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds the on-canvas Apply (commit) / Cancel (discard) controls for the
  /// live gradient-fill session.
  Widget _buildSessionControls(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Offset topLeft = _sessionControlsTopLeft();
    return Positioned(
      left: topLeft.dx,
      top: topLeft.dy,
      child: buildOverlayConfirmCancelButtons(
        l10n: l10n,
        onConfirm: widget.onApply,
        onCancel: widget.onCancel,
        confirmKey: Keys.fillApply,
        cancelKey: Keys.fillCancel,
      ),
    );
  }

  /// Computes the on-canvas position for a color-stop handle.
  ///
  /// For both linear and radial gradients, inner handles are placed according
  /// to [FillModel.gradientStopPositions].
  Offset _handleOffsetForStop({
    required int stopIndex,
    required int stopCount,
  }) {
    if (widget.fillModel.gradientPoints.length < AppMath.pair) {
      return Offset.zero;
    }

    final Offset startOffset = widget.fillModel.gradientPoints.first.offset;
    final Offset endOffset = widget.fillModel.gradientPoints.last.offset;

    if (stopIndex == 0) {
      return startOffset;
    }

    if (stopIndex == stopCount - 1) {
      return endOffset;
    }

    final List<double> positions = widget.fillModel.gradientStopPositions;
    final double ratio = stopIndex < positions.length
        ? positions[stopIndex].clamp(AppMath.zero.toDouble(), AppVisual.full)
        : stopIndex / (stopCount - 1);
    return Offset.lerp(startOffset, endOffset, ratio) ?? startOffset;
  }

  /// Moves an inner stop by projecting [delta] onto the gradient axis.
  void _moveInnerHandleByDelta({
    required int stopIndex,
    required Offset delta,
  }) {
    if (widget.fillModel.gradientPoints.length < AppMath.pair) {
      return;
    }
    final List<double> positions = widget.fillModel.gradientStopPositions;
    if (stopIndex <= 0 || stopIndex >= positions.length - 1) {
      return;
    }

    final Offset startOffset = widget.fillModel.gradientPoints.first.offset;
    final Offset endOffset = widget.fillModel.gradientPoints.last.offset;
    final Offset axis = endOffset - startOffset;
    final double axisLenSquared = (axis.dx * axis.dx) + (axis.dy * axis.dy);
    if (axisLenSquared <= 0) {
      return;
    }

    final double deltaProjected = ((delta.dx * axis.dx) + (delta.dy * axis.dy)) / axisLenSquared;
    final double currentPosition = positions[stopIndex];
    final double previousNeighbor = positions[stopIndex - AppMath.one];
    final double nextNeighbor = positions[stopIndex + AppMath.one];
    if (!deltaProjected.isFinite || !currentPosition.isFinite || !previousNeighbor.isFinite || !nextNeighbor.isFinite) {
      return;
    }

    final bool neighborsInOrder = previousNeighbor <= nextNeighbor;
    final double lowerBound = neighborsInOrder ? previousNeighbor : nextNeighbor;
    final double upperBound = neighborsInOrder ? nextNeighbor : previousNeighbor;

    setState(() {
      showDetails = true;
      final double next = currentPosition + deltaProjected;
      positions[stopIndex] = next.clamp(lowerBound, upperBound);
      positions[0] = AppMath.zero.toDouble();
      positions[positions.length - 1] = AppVisual.full;
    });

    widget.onUpdate(widget.fillModel.gradientPoints.first);
  }

  /// Where Apply and Cancel go: below the gradient's center, moved as far as
  /// [FillWidget.controlsArea] needs.
  Offset _sessionControlsTopLeft() {
    final Offset ideal =
        widget.fillModel.centerPoint +
        const Offset(-AppInteraction.fillControlsHalfWidth, AppInteraction.fillControlsVerticalOffset);
    final Rect? area = widget.controlsArea;
    if (area == null) {
      return ideal;
    }
    const double width = AppInteraction.fillControlsHalfWidth * AppMath.pair;
    return Offset(
      ideal.dx.clamp(area.left, math.max(area.left, area.right - width)),
      ideal.dy.clamp(area.top, math.max(area.top, area.bottom - AppInteraction.imagePlacementButtonSize)),
    );
  }
}
