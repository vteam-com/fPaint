import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/reference_window_model.dart';

/// The picture inside the reference window.
///
/// Tap it to pick a color, or press and drag to look for one: a bubble shows
/// the color under the pointer, and lifting takes it. Two fingers, a trackpad
/// or the mouse wheel zoom, and dragging with the middle or the right mouse
/// button moves a zoomed picture.
class ReferencePictureView extends StatefulWidget {
  /// Creates the view of [model]'s picture.
  const ReferencePictureView({super.key, required this.model, required this.onColorPicked});

  /// The picture, and which part of it shows.
  final ReferenceWindowModel model;

  /// Called with the color the artist settled on.
  final ValueChanged<Color> onColorPicked;

  @override
  State<ReferencePictureView> createState() => _ReferencePictureViewState();
}

class _ReferencePictureViewState extends State<ReferencePictureView> {
  /// Whether the fingers on the picture have zoomed or moved it, so that the
  /// last one to lift does not also pick a color.
  bool _hasMovedPicture = false;

  /// The scale the pinch had at its last update.
  double _lastScale = AppVisual.full;

  /// Where the artist is looking for a color, or null.
  Offset? _pickPosition;

  /// How many pointers are down.
  int _pointerCount = 0;

  @override
  Widget build(BuildContext context) {
    final ReferenceWindowModel model = widget.model;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size viewport = constraints.biggest;
        final Offset? pickPosition = _pickPosition;
        final Color? pickedColor = pickPosition == null ? null : model.colorAt(pickPosition, viewport);

        return Semantics(
          image: true,
          label: context.l10n.referencePickHint,
          child: Listener(
            onPointerDown: (PointerDownEvent _) => _pointerCount++,
            onPointerUp: _onPointerGone,
            onPointerCancel: _onPointerGone,
            onPointerMove: (PointerMoveEvent event) => _onPointerMove(event, viewport),
            onPointerSignal: (PointerSignalEvent event) => _onPointerSignal(event, viewport),
            child: MouseRegion(
              cursor: SystemMouseCursors.precise,
              child: GestureDetector(
                key: Keys.referenceWindowPicture,
                behavior: HitTestBehavior.opaque,
                onTapDown: (TapDownDetails details) => _lookAt(details.localPosition),
                onTapUp: (TapUpDetails details) {
                  _lookAt(details.localPosition);
                  _pick(viewport);
                },
                onTapCancel: () => _lookAt(null),
                onScaleStart: (ScaleStartDetails _) => _lastScale = AppVisual.full,
                onScaleUpdate: (ScaleUpdateDetails details) => _onScaleUpdate(details, viewport),
                // Another finger landing ends the gesture too, to start a pinch.
                onScaleEnd: (ScaleEndDetails _) => _pointerCount == 0 ? _pick(viewport) : _lookAt(null),
                child: CustomPaint(
                  size: viewport,
                  painter: _ReferencePicturePainter(
                    picture: model.picture!,
                    shown: model.pictureRect(viewport),
                    pick: pickPosition,
                  ),
                  child: pickedColor == null ? null : _buildBubble(pickPosition!, pickedColor, viewport),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The bubble that shows [color], above the pointer at [position] or below it
  /// where there is no room.
  Widget _buildBubble(Offset position, Color color, Size viewport) {
    const double size = AppReferenceWindow.pickBubbleSize;
    const double gap = AppReferenceWindow.pickBubbleGap;
    final double above = position.dy - gap - size;
    final double left = position.dx - size / AppMath.pair;

    return Stack(
      children: <Widget>[
        Positioned(
          left: left.clamp(0, math.max(0, viewport.width - size)),
          top: above < 0 ? position.dy + gap : above,
          child: Container(
            key: Keys.referenceWindowPickBubble,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: AppStroke.emphasis),
            ),
          ),
        ),
      ],
    );
  }

  /// Looks for a color at [position], or stops looking when it is null.
  void _lookAt(Offset? position) {
    if (_pickPosition != position) {
      setState(() => _pickPosition = position);
    }
  }

  void _onPointerGone(PointerEvent _) {
    _pointerCount = math.max(_pointerCount - AppMath.one, AppMath.zero);
    if (_pointerCount == AppMath.zero) {
      _hasMovedPicture = false;
    }
  }

  /// Moves a zoomed picture with the middle or the right mouse button, which
  /// the gestures leave alone.
  void _onPointerMove(PointerMoveEvent event, Size viewport) {
    if (event.kind == PointerDeviceKind.mouse && event.buttons & (kMiddleMouseButton | kSecondaryButton) != 0) {
      widget.model.panBy(event.localDelta, viewport);
    }
  }

  /// Zooms around the pointer with the mouse wheel.
  void _onPointerSignal(PointerSignalEvent event, Size viewport) {
    if (event is PointerScrollEvent) {
      GestureBinding.instance.pointerSignalResolver.register(
        event,
        (PointerSignalEvent _) => widget.model.zoomBy(
          math.exp(-event.scrollDelta.dy / AppInteraction.mouseWheelZoomScrollPixels),
          event.localPosition,
          viewport,
        ),
      );
    }
  }

  /// One pointer looks for a color; two fingers, or a trackpad, move and zoom.
  void _onScaleUpdate(ScaleUpdateDetails details, Size viewport) {
    if (details.pointerCount < AppMath.pair) {
      if (!_hasMovedPicture) {
        _lookAt(details.localFocalPoint);
      }
      return;
    }
    _hasMovedPicture = _pointerCount > AppMath.zero;
    _lookAt(null);
    widget.model
      ..panBy(details.focalPointDelta, viewport)
      ..zoomBy(details.scale / _lastScale, details.localFocalPoint, viewport);
    _lastScale = details.scale;
  }

  /// Takes the color being looked at, if there is one.
  void _pick(Size viewport) {
    final Offset? position = _pickPosition;
    final Color? color = position == null ? null : widget.model.colorAt(position, viewport);
    _lookAt(null);
    if (color != null) {
      widget.onColorPicked(color);
    }
  }
}

/// Paints [picture] at [shown], and a ring around the point [pick]ed from.
class _ReferencePicturePainter extends CustomPainter {
  const _ReferencePicturePainter({required this.picture, required this.shown, required this.pick});

  final Offset? pick;
  final ui.Image picture;
  final Rect shown;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawImageRect(
      picture,
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
      shown,
      Paint()..filterQuality = FilterQuality.medium,
    );
    final Offset? point = pick;
    if (point != null) {
      final Paint ring = Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.black
        ..strokeWidth = AppStroke.emphasis;
      const double radius = AppReferenceWindow.pickRingSize / AppMath.pair;
      canvas.drawCircle(point, radius, ring);
      ring
        ..color = AppColors.white
        ..strokeWidth = AppStroke.thin;
      canvas.drawCircle(point, radius, ring);
    }
  }

  @override
  bool shouldRepaint(_ReferencePicturePainter oldDelegate) =>
      oldDelegate.picture != picture || oldDelegate.shown != shown || oldDelegate.pick != pick;
}
