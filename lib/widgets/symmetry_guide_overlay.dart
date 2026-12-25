// ignore: fcheck_one_class_per_file
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';

/// The on-canvas symmetry guide: the mirror axes (or radial spokes) drawn
/// across the canvas, a centre handle that moves them and a rotate handle that
/// turns them.
///
/// The guide lives in canvas coordinates, so pan, zoom and view rotation
/// carry it with the artwork. Only the two handles take pointer input; every
/// other touch falls through to the canvas, so painting next to the guide is
/// unaffected. Shown while symmetry is on and [isToolActive] says the active
/// tool mirrors its strokes.
class SymmetryGuideOverlay extends StatefulWidget {
  /// Creates the guide for [model] on a canvas of [canvasSize] seen through
  /// [viewport].
  const SymmetryGuideOverlay({
    super.key,
    required this.model,
    required this.viewport,
    required this.canvasSize,
    required this.isToolActive,
  });

  /// The canvas size, in canvas pixels.
  final Size canvasSize;

  /// Whether the active tool mirrors its strokes; the guide hides otherwise.
  final bool isToolActive;

  /// The symmetry settings the guide shows and edits.
  final SymmetryModel model;

  /// The canvas-to-screen transform the canvas is drawn with.
  final ViewportTransform viewport;

  @override
  State<SymmetryGuideOverlay> createState() => _SymmetryGuideOverlayState();
}

class _SymmetryGuideOverlayState extends State<SymmetryGuideOverlay> {
  /// How far the pointer grabbed the centre handle from its middle, so the
  /// guide does not jump under the finger when a drag starts off-centre.
  Offset _grabOffset = Offset.zero;

  /// Whether the rotate handle is being dragged (shows the angle readout).
  bool _isRotating = false;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.model,
      builder: (BuildContext context, Widget? _) {
        final SymmetryModel model = widget.model;
        if (!model.enabled || !widget.isToolActive) {
          return const SizedBox.shrink();
        }
        final AppLocalizations l10n = context.l10n;
        final ViewportTransform viewport = widget.viewport;
        final Offset center = model.centerOn(widget.canvasSize);
        final Offset centerScreen = viewport.toScreen(center);
        final Offset handleDirection = symmetryHandleDirection(model.mode, model.angle);
        final Offset rotateHandleScreen =
            centerScreen +
            _screenDirection(viewport, center, handleDirection) * AppDrawingAssist.symmetryRotateHandleDistance;

        return Stack(
          key: Keys.symmetryGuide,
          children: <Widget>[
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SymmetryGuidePainter(
                    viewport: viewport,
                    canvasSize: widget.canvasSize,
                    center: center,
                    guide: symmetryGuideDirections(
                      mode: model.mode,
                      angle: model.angle,
                      radialSegments: model.radialSegments,
                    ),
                  ),
                ),
              ),
            ),
            _handle(
              key: Keys.symmetryRotateHandle,
              center: rotateHandleScreen,
              semanticsLabel: l10n.symmetryRotateAxis,
              cursor: SystemMouseCursors.grab,
              icon: AppIcon.rotateRight,
              onPanStart: (DragStartDetails _) => setState(() => _isRotating = true),
              onPanUpdate: (DragUpdateDetails details) => _rotateTo(details.globalPosition),
              onPanEnd: () => setState(() => _isRotating = false),
            ),
            _handle(
              key: Keys.symmetryCenterHandle,
              center: centerScreen,
              semanticsLabel: l10n.symmetryMoveCenter,
              cursor: SystemMouseCursors.move,
              icon: AppIcon.symmetry,
              onPanStart: (DragStartDetails details) => _grabOffset = centerScreen - _toLocal(details.globalPosition),
              onPanUpdate: (DragUpdateDetails details) => _moveTo(details.globalPosition),
              onDoubleTap: model.resetAxis,
            ),
            // Last, so showing it never shifts the handles in this list: a
            // shifted handle would be rebuilt and drop the drag in progress.
            if (_isRotating)
              Positioned(
                left: rotateHandleScreen.dx + AppSpacing.large,
                top: rotateHandleScreen.dy - AppSpacing.largest,
                child: IgnorePointer(
                  child: buildOverlayFeedbackBubble(label: l10n.degreesValue(_angleDegrees(model.angle))),
                ),
              ),
          ],
        );
      },
    );
  }

  /// A round guide handle centred on [center] (screen space).
  Widget _handle({
    required Key key,
    required Offset center,
    required String semanticsLabel,
    required MouseCursor cursor,
    required AppIcon icon,
    required GestureDragStartCallback onPanStart,
    required GestureDragUpdateCallback onPanUpdate,
    VoidCallback? onPanEnd,
    VoidCallback? onDoubleTap,
  }) {
    const double size = AppDrawingAssist.symmetryHandleSize;
    return centeredPositioned(
      center: center,
      size: const Size.square(size),
      child: Semantics(
        label: semanticsLabel,
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          // Report the drag start where the pointer went down, not where it
          // crossed the slop, so the point grabbed stays under the pointer.
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: onPanStart,
          onPanUpdate: onPanUpdate,
          onPanEnd: (DragEndDetails _) => onPanEnd?.call(),
          onPanCancel: onPanEnd,
          onDoubleTap: onDoubleTap,
          child: MouseRegion(
            cursor: cursor,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.overlayDark,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accent, width: AppStroke.regular),
              ),
              child: AppSvgIcon(icon: icon, color: AppColors.white, size: size / AppMath.pair),
            ),
          ),
        ),
      ),
    );
  }

  /// Moves the guide centre under the pointer, snapping it onto the canvas's
  /// midlines when it comes close.
  void _moveTo(Offset globalPosition) {
    final Size canvasSize = widget.canvasSize;
    final Offset target = widget.viewport.toCanvas(_toLocal(globalPosition) + _grabOffset);
    final double snap = AppDrawingAssist.symmetryCenterSnapScreen / widget.viewport.scale;
    final Offset middle = canvasSize.center(Offset.zero);
    widget.model.moveCenter(
      Offset(
        (target.dx - middle.dx).abs() <= snap ? middle.dx : target.dx,
        (target.dy - middle.dy).abs() <= snap ? middle.dy : target.dy,
      ),
      canvasSize,
    );
  }

  /// Turns the guide so its rotate handle points at the pointer, snapping to
  /// the nearest [AppDrawingAssist.symmetryAngleSnapDegrees] step when close.
  void _rotateTo(Offset globalPosition) {
    final SymmetryModel model = widget.model;
    final Offset pointer = widget.viewport.toCanvas(_toLocal(globalPosition));
    final Offset fromCenter = pointer - model.centerOn(widget.canvasSize);
    if (fromCenter == Offset.zero) {
      return;
    }
    final double pointerAngle = math.atan2(fromCenter.dy, fromCenter.dx);
    model.setAngle(snapSymmetryAngle(pointerAngle - symmetryHandleBaseAngle(model.mode)));
  }

  /// Converts a global pointer position into this overlay's (screen) space.
  Offset _toLocal(Offset globalPosition) {
    final RenderBox box = context.findRenderObject()! as RenderBox;
    return box.globalToLocal(globalPosition);
  }
}

/// The on-screen unit direction of the canvas-space [direction] at [origin].
Offset _screenDirection(ViewportTransform viewport, Offset origin, Offset direction) {
  final Offset screen = viewport.toScreen(origin + direction) - viewport.toScreen(origin);
  final double length = screen.distance;
  return length == AppMath.zero ? direction : screen / length;
}

/// [radians] as whole degrees in `0 ..< 360`.
int _angleDegrees(double radians) {
  return (radians * AppMath.degreesPerHalfTurn / math.pi).round() % AppMath.degreesPerFullTurn.round();
}

/// Paints the symmetry axes (or radial spokes) across the canvas: a dark halo
/// under a light core line, so the guide reads over any artwork. Drawn in
/// canvas space through the viewport and clipped to the canvas.
class _SymmetryGuidePainter extends CustomPainter {
  const _SymmetryGuidePainter({
    required this.viewport,
    required this.canvasSize,
    required this.center,
    required this.guide,
  });

  final Size canvasSize;
  final Offset center;
  final ({List<Offset> directions, bool isFullLine}) guide;
  final ViewportTransform viewport;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.transform(viewport.matrix.storage);
    canvas.clipRect(Offset.zero & canvasSize);
    // Long enough to cross the whole canvas from any centre on it.
    final double reach = canvasSize.longestSide * AppMath.pair;
    final Path path = Path();
    for (final Offset direction in guide.directions) {
      final Offset start = guide.isFullLine ? center - direction * reach : center;
      final Offset end = center + direction * reach;
      path
        ..moveTo(start.dx, start.dy)
        ..lineTo(end.dx, end.dy);
    }
    canvas.drawPath(
      path,
      _linePaint(AppColors.black, AppDrawingAssist.symmetryGuideHaloOpacity, AppDrawingAssist.symmetryGuideHaloWidth),
    );
    canvas.drawPath(
      path,
      _linePaint(AppColors.accent, AppDrawingAssist.symmetryGuideLineOpacity, AppDrawingAssist.symmetryGuideLineWidth),
    );
    canvas.restore();
  }

  /// A stroke paint [screenWidth] pixels wide on screen at any zoom.
  Paint _linePaint(Color color, double opacity, double screenWidth) {
    return Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = screenWidth / viewport.scale;
  }

  @override
  bool shouldRepaint(covariant _SymmetryGuidePainter oldDelegate) {
    return oldDelegate.viewport != viewport ||
        oldDelegate.canvasSize != canvasSize ||
        oldDelegate.center != center ||
        oldDelegate.guide.isFullLine != guide.isFullLine ||
        !listEquals(oldDelegate.guide.directions, guide.directions);
  }
}
