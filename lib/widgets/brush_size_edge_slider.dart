import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/haptics.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';
import 'package:fpaint/widgets/toolbar_icon_button.dart';

/// Procreate-style brush-size slider on the canvas: upright at a canvas [edge],
/// or lying across the bottom of a narrow one.
///
/// Works the same for touch, pen, mouse and trackpad: drag up, or right when it
/// lies flat, to grow the brush, and back to shrink it. The scale is logarithmic so small brushes get as
/// much travel as large ones, and sliding the finger sideways away from the
/// track while dragging slows the change for fine control. While dragging, a
/// numeric readout rides beside the thumb and the canvas shows the brush-size
/// ring at the true zoomed diameter.
class BrushSizeEdgeSlider extends StatefulWidget {
  /// Creates a [BrushSizeEdgeSlider] driving [appProvider]'s brush size, sized
  /// for the active [interactionProfile].
  const BrushSizeEdgeSlider({
    super.key,
    required this.appProvider,
    required this.interactionProfile,
    this.edge = CanvasEdge.left,
    this.axis = Axis.vertical,
  });

  /// The provider whose armed tool's brush size the slider reads and writes.
  final AppProvider appProvider;

  /// The way the slider runs: upright, or flat and as wide as it is given.
  final Axis axis;

  /// The canvas edge an upright slider sits on; the readout rides on the canvas
  /// side of the thumb. A flat one has its readout above the thumb.
  final CanvasEdge edge;

  /// Sizing for the dominant input modality (bigger for touch).
  final InteractionLayoutProfile interactionProfile;
  @override
  State<BrushSizeEdgeSlider> createState() => _BrushSizeEdgeSliderState();
}

class _BrushSizeEdgeSliderState extends State<BrushSizeEdgeSlider> {
  /// The continuous slider position while a drag is in progress, or null when
  /// idle (the position is then read from the brush size).
  double? _dragFraction;

  /// Pointer position across the track where the drag started, the origin of
  /// the fine-scrub distance.
  double _dragStartAcross = AppMath.zero.toDouble();
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double thickness = widget.interactionProfile.toolbarSurfaceHeight;
        final double thumbSize = widget.interactionProfile.dragHandleSize;
        final double trackLength = math.min(
          _isFlat ? constraints.maxWidth : constraints.maxHeight * AppLayout.brushSizeEdgeSliderHeightFraction,
          AppLayout.brushSizeEdgeSliderMaxLength,
        );
        // The thumb keeps as far from the ends as from the sides.
        final double travel = trackLength - thickness;
        if (travel <= AppMath.zero) {
          return const SizedBox.shrink();
        }

        final double fraction = _dragFraction ?? widget.appProvider.brushSizeSliderFraction;
        final String sizeLabel = widget.appProvider.brushSize.toStringAsFixed(AppMath.one);

        return Align(
          alignment: widget.edge == CanvasEdge.left ? Alignment.centerLeft : Alignment.centerRight,
          // Only as tall as the slider when it lies in a row of controls.
          heightFactor: _isFlat ? AppMath.one.toDouble() : null,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Semantics(
                slider: true,
                label: context.l10n.brushSize,
                value: sizeLabel,
                child: MouseRegion(
                  cursor: _isFlat ? SystemMouseCursors.resizeLeftRight : SystemMouseCursors.resizeUpDown,
                  child: GestureDetector(
                    key: Keys.brushSizeEdgeSlider,
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (DragStartDetails details) => _onDragStart(details, fraction),
                    onPanUpdate: (DragUpdateDetails details) => _onDragUpdate(details, travel),
                    onPanEnd: (DragEndDetails _) => _onDragEnd(),
                    onPanCancel: _onDragEnd,
                    child: SizedBox(
                      width: _isFlat ? trackLength : thickness,
                      height: _isFlat ? thickness : trackLength,
                      child: DecoratedBox(
                        decoration: overlayControlSurfaceDecoration,
                        child: CustomPaint(
                          painter: _BrushSizeEdgeSliderPainter(
                            fraction: fraction,
                            thumbSize: thumbSize,
                            isDragging: _dragFraction != null,
                            axis: widget.axis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_dragFraction != null)
                _buildReadout(
                  label: sizeLabel,
                  inset: thickness + AppSpacing.medium,
                  thumbOffset: thickness / AppMath.pair + travel * (_isFlat ? fraction : AppMath.one - fraction),
                ),
            ],
          ),
        );
      },
    );
  }

  /// The part of [position] across the track.
  double _across(Offset position) => _isFlat ? position.dy : position.dx;

  /// The size [label] riding [inset] pixels off the track, [thumbOffset] along
  /// it from the left or top end.
  Widget _buildReadout({required String label, required double inset, required double thumbOffset}) {
    final bool onLeft = widget.edge == CanvasEdge.left;

    return Positioned(
      left: _isFlat ? thumbOffset : (onLeft ? inset : null),
      right: _isFlat || onLeft ? null : inset,
      top: _isFlat ? null : thumbOffset,
      bottom: _isFlat ? inset : null,
      child: IgnorePointer(
        child: FractionalTranslation(
          translation: _isFlat ? const Offset(-AppVisual.half, 0) : const Offset(0, -AppVisual.half),
          child: KeyedSubtree(
            key: Keys.brushSizeEdgeSliderReadout,
            child: buildOverlayFeedbackBubble(label: label),
          ),
        ),
      ),
    );
  }

  bool get _isFlat => widget.axis == Axis.horizontal;
  void _onDragEnd() {
    if (_dragFraction == null) {
      return;
    }
    setState(() {
      _dragFraction = null;
    });
  }

  void _onDragStart(DragStartDetails details, double fraction) {
    setState(() {
      _dragFraction = fraction;
      _dragStartAcross = _across(details.localPosition);
    });
  }

  /// Moves the slider by the drag [details] along it over a track of [travel]
  /// pixels, slowed by how far the pointer has strayed sideways from where the
  /// drag started.
  void _onDragUpdate(DragUpdateDetails details, double travel) {
    final double? current = _dragFraction;
    if (current == null) {
      return;
    }
    final double strayDistance = (_across(details.localPosition) - _dragStartAcross).abs();
    final double sensitivity =
        AppMath.one / (AppMath.one + strayDistance / AppInteraction.brushSizeEdgeSliderFineScrubPixels);
    final double growth = _isFlat ? details.delta.dx : -details.delta.dy;
    final double next = (current + growth / travel * sensitivity).clamp(
      AppMath.zero.toDouble(),
      AppMath.one.toDouble(),
    );
    if (next != current && (next == AppMath.zero || next == AppMath.one)) {
      performHaptic(HapticStrength.light);
    }
    setState(() {
      _dragFraction = next;
    });
    widget.appProvider.applyBrushSizeSliderFraction(next);
  }
}

/// Paints the slider: a groove filled from the small end up to the current
/// size, and a round thumb.
class _BrushSizeEdgeSliderPainter extends CustomPainter {
  const _BrushSizeEdgeSliderPainter({
    required this.fraction,
    required this.thumbSize,
    required this.isDragging,
    required this.axis,
  });

  /// The way the slider runs.
  final Axis axis;

  /// Slider position, 0 (smallest brush, bottom or left) to 1
  /// (largest, top or right).
  final double fraction;

  /// Diameter of the round thumb.
  final double thumbSize;

  /// Whether a drag is in progress, which highlights the thumb.
  final bool isDragging;

  @override
  void paint(Canvas canvas, Size size) {
    final double halfThumb = thumbSize / AppMath.pair;
    final double endInset = size.shortestSide / AppMath.pair;
    final Offset smallEnd;
    final Offset largeEnd;
    if (axis == Axis.horizontal) {
      final double centerY = size.height / AppMath.pair;
      smallEnd = Offset(endInset, centerY);
      largeEnd = Offset(size.width - endInset, centerY);
    } else {
      final double centerX = size.width / AppMath.pair;
      smallEnd = Offset(centerX, size.height - endInset);
      largeEnd = Offset(centerX, endInset);
    }
    final Offset thumbCenter = Offset.lerp(smallEnd, largeEnd, fraction)!;
    final Paint groove = Paint()
      ..strokeWidth = AppLayout.brushSizeEdgeSliderTrackWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(smallEnd, largeEnd, groove..color = AppColors.overlayBorder);
    canvas.drawLine(smallEnd, thumbCenter, groove..color = AppColors.activeFill);

    canvas.drawCircle(
      thumbCenter,
      halfThumb,
      Paint()..color = isDragging ? AppColors.accent : AppColors.white,
    );
    canvas.drawCircle(
      thumbCenter,
      halfThumb,
      Paint()
        ..color = AppColors.overlayDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppStroke.thin,
    );
  }

  @override
  bool shouldRepaint(covariant _BrushSizeEdgeSliderPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.thumbSize != thumbSize ||
        oldDelegate.isDragging != isDragging ||
        oldDelegate.axis != axis;
  }
}
