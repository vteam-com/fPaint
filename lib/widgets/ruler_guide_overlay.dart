import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/ruler_end.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';
import 'package:fpaint/widgets/ruler_painter.dart';

/// The on-canvas ruler: a translucent straightedge with a grip at each end and
/// its angle read out in the middle.
///
/// Drag the middle to move it; drag a grip to swing it around the other end
/// (snapping to [AppDrawingAssist.rulerAngleSnapDegrees] steps); double-tap
/// the middle to make it level, then plumb. A stroke started beside either
/// long edge follows that edge ([RulerModel.strokeLockAt]); every touch off
/// the ruler falls through to the canvas, so painting elsewhere is
/// unaffected. Shown while the ruler is on and [isToolActive] says the active
/// tool follows it.
class RulerGuideOverlay extends StatefulWidget {
  /// Creates the ruler for [model], seen through [viewport].
  const RulerGuideOverlay({
    super.key,
    required this.model,
    required this.viewport,
    required this.isToolActive,
  });

  /// Whether the active tool follows the ruler; the ruler hides otherwise.
  final bool isToolActive;

  /// The ruler the overlay shows and edits.
  final RulerModel model;

  /// The canvas-to-screen transform the canvas is drawn with.
  final ViewportTransform viewport;

  @override
  State<RulerGuideOverlay> createState() => _RulerGuideOverlayState();
}

class _RulerGuideOverlayState extends State<RulerGuideOverlay> {
  /// How far the pointer grabbed the dragged part (the middle's centre or a
  /// grip's centre) from where it went down, in screen pixels, so the ruler
  /// never jumps under the pointer when a drag starts off-centre.
  Offset _grabOffset = Offset.zero;

  /// Whether a post-frame placement of the ruler is already scheduled.
  bool _isPlacementScheduled = false;

  /// The far end a grip drag swings the ruler around, in canvas space.
  Offset? _pivot;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (BuildContext _, Widget? _) {
        final RulerModel model = widget.model;
        if (!model.enabled || !widget.isToolActive) {
          return const SizedBox.shrink();
        }
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Offset? center = model.center;
            if (model.isPlacementPending || center == null) {
              _schedulePlacement(constraints.biggest);
              return const SizedBox.shrink();
            }
            return _buildRuler(context.l10n, center);
          },
        );
      },
    );
  }

  /// The ruler centred on canvas point [center]: the bar, turned to the
  /// ruler's on-screen angle, with the upright angle readout over its middle.
  Widget _buildRuler(AppLocalizations l10n, Offset center) {
    final RulerModel model = widget.model;
    final ViewportTransform viewport = widget.viewport;
    final Offset centerScreen = viewport.toScreen(center);
    const double thickness = AppDrawingAssist.rulerThicknessScreen;
    final double span = model.lengthScreen + thickness;

    return Stack(
      key: Keys.rulerGuide,
      children: <Widget>[
        Positioned(
          left: centerScreen.dx - span / AppMath.pair,
          top: centerScreen.dy - thickness / AppMath.pair,
          width: span,
          height: thickness,
          child: Transform.rotate(
            angle: model.angle + viewport.rotation,
            child: CustomPaint(
              painter: RulerPainter(scale: viewport.scale),
              child: Row(
                children: <Widget>[
                  _grip(l10n, RulerEnd.start),
                  Expanded(child: _middle(l10n, centerScreen)),
                  _grip(l10n, RulerEnd.end),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: centerScreen.dx,
          top: centerScreen.dy,
          child: FractionalTranslation(
            translation: const Offset(-AppVisual.half, -AppVisual.half),
            child: IgnorePointer(
              key: Keys.rulerAngleReadout,
              child: buildOverlayFeedbackBubble(label: l10n.degreesValue(model.protractorWholeDegrees)),
            ),
          ),
        ),
      ],
    );
  }

  /// The grip at [end]: drag to swing the ruler around its other end.
  Widget _grip(AppLocalizations l10n, RulerEnd end) {
    const double thickness = AppDrawingAssist.rulerThicknessScreen;
    const double disc = AppDrawingAssist.rulerGripSize;
    return Semantics(
      label: l10n.rulerTurnHint,
      child: GestureDetector(
        key: end == RulerEnd.start ? Keys.rulerStartGrip : Keys.rulerEndGrip,
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (DragStartDetails details) => _startTurn(end, details.globalPosition),
        onPanUpdate: (DragUpdateDetails details) => _turnTo(end, details.globalPosition),
        onPanEnd: (DragEndDetails _) => _pivot = null,
        onPanCancel: () => _pivot = null,
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: SizedBox.square(
            dimension: thickness,
            child: Center(
              child: Container(
                width: disc,
                height: disc,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.overlayDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.accent, width: AppStroke.regular),
                ),
                child: const AppSvgIcon(icon: AppIcon.rotateRight, color: AppColors.white, size: disc / AppMath.pair),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The middle of the ruler: drag to move it, double-tap to level it.
  Widget _middle(AppLocalizations l10n, Offset centerScreen) {
    return Semantics(
      label: l10n.rulerMoveHint,
      child: GestureDetector(
        key: Keys.rulerBody,
        behavior: HitTestBehavior.opaque,
        // Report the drag start where the pointer went down, not where it
        // crossed the slop, so the point grabbed stays under the pointer.
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (DragStartDetails details) => _grabOffset = centerScreen - _toLocal(details.globalPosition),
        onPanUpdate: (DragUpdateDetails details) =>
            widget.model.moveCenter(widget.viewport.toCanvas(_toLocal(details.globalPosition) + _grabOffset)),
        onDoubleTap: widget.model.toggleLevel,
        child: const MouseRegion(cursor: SystemMouseCursors.move, child: SizedBox.expand()),
      ),
    );
  }

  /// Settles the model's pending placement for a view of [viewSize] after this
  /// frame: the model cannot change while the frame that read it is building.
  void _schedulePlacement(Size viewSize) {
    if (_isPlacementScheduled) {
      return;
    }
    _isPlacementScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _isPlacementScheduled = false;
      if (mounted) {
        widget.model.resolvePlacement(viewSize: viewSize, viewport: widget.viewport);
      }
    });
  }

  /// Starts a grip drag on [end]: pins the other end as the pivot and notes
  /// where on the grip the pointer went down.
  void _startTurn(RulerEnd end, Offset globalPosition) {
    final RulerModel model = widget.model;
    final double scale = widget.viewport.scale;
    final Offset? grip = model.endOn(end, scale);
    _pivot = model.endOn(end.opposite, scale);
    _grabOffset = grip == null ? Offset.zero : widget.viewport.toScreen(grip) - _toLocal(globalPosition);
  }

  /// Converts a global pointer position into this overlay's (screen) space.
  Offset _toLocal(Offset globalPosition) {
    final RenderBox box = context.findRenderObject()! as RenderBox;
    return box.globalToLocal(globalPosition);
  }

  /// Swings the ruler around its pinned far end so the [grabbed] grip follows
  /// the pointer.
  void _turnTo(RulerEnd grabbed, Offset globalPosition) {
    final Offset? pivot = _pivot;
    if (pivot == null) {
      return;
    }
    widget.model.turnAbout(
      pivot,
      grabbed: grabbed,
      toward: widget.viewport.toCanvas(_toLocal(globalPosition) + _grabOffset),
      scale: widget.viewport.scale,
    );
  }
}
