import 'dart:async';
import 'dart:ui';

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/drawing_assist_settings.dart';
import 'package:fpaint/helpers/quick_shape.dart';
import 'package:fpaint/helpers/stroke_stabilizer.dart';

/// The drawing assists of one freehand stroke: StreamLine stabilization and
/// the QuickShape rest-to-snap hold.
///
/// Framework-free state with no knowledge of layers or UI: it filters the
/// stroke's points, calls [onHold] once the pointer has rested at the end of
/// the stroke, and recognizes the shape the stroke was meant to be. The caller
/// decides whether a snap applies, writes it to the layer, and confirms it.
///
/// Distances are in screen pixels and converted with the caller's zoom
/// `scale`, so the assists feel the same at any zoom.
class FreehandAssistSession {
  /// Creates a session reading [settings] and calling [onHold] when the
  /// pointer rests at the end of a stroke.
  FreehandAssistSession({required this.settings, required this.onHold});

  /// The settings consulted on every sample.
  final DrawingAssistSettings settings;

  /// Called once the pointer has rested for
  /// [AppDrawingAssist.quickShapeHoldDuration] with QuickShape on.
  final VoidCallback onHold;

  final StrokeStabilizer _stabilizer = StrokeStabilizer();
  Timer? _holdTimer;
  Offset? _holdAnchor;

  /// Whether the stroke snapped to a shape; later samples are ignored so the
  /// clean shape stays clean.
  bool _isSnapped = false;

  /// Starts a stroke at [canvasPosition].
  void begin(Offset canvasPosition) {
    _stabilizer.begin(canvasPosition);
    _cancelHold();
    _isSnapped = false;
  }

  /// Feeds a pointer sample and returns the canvas point the stroke should
  /// extend to, or null when nothing should be appended (the pointer is still
  /// slack on the StreamLine string, or the stroke already snapped).
  ///
  /// [screenPosition] drives the hold; [scale] is the canvas zoom.
  Offset? follow({required Offset canvasPosition, required Offset screenPosition, required double scale}) {
    if (_isSnapped) {
      return null;
    }
    _trackHold(screenPosition);
    final double radius = settings.streamLine * AppDrawingAssist.streamLineMaxRadiusScreen / scale;
    return _stabilizer.follow(canvasPosition, radius: radius);
  }

  /// Recognizes the shape the stroke drawn through [strokePoints] was meant to
  /// be, including the stretch the stabilized tip still trails behind. On a
  /// match the session counts as snapped and the fit is returned for the
  /// caller to apply; otherwise the stroke carries on unchanged.
  QuickShapeFit? recognizeShape(List<Offset> strokePoints, {required double scale}) {
    final QuickShapeFit? fit = fitQuickShape(
      <Offset>[...strokePoints, ?_stabilizer.pendingCatchUp],
      minLength: AppDrawingAssist.quickShapeMinStrokeLengthScreen / scale,
    );
    if (fit != null) {
      _isSnapped = true;
      _stabilizer.reset();
    }
    return fit;
  }

  /// Ends the stroke on lift and returns the point it must still reach to end
  /// under the pointer, or null when it already does or snapped to a shape.
  Offset? finish() {
    final Offset? catchUp = _stabilizer.finish();
    _cancelHold();
    return _isSnapped ? null : catchUp;
  }

  /// Drops the stroke without catching up (pointer released or cancelled).
  /// Idempotent, so it is safe to call after every gesture.
  void end() {
    _stabilizer.reset();
    _cancelHold();
  }

  /// Cancels any pending hold; call when the owner is disposed.
  void dispose() => _cancelHold();

  /// Restarts the hold whenever the pointer moves past the hold slop, so it
  /// only completes once the pointer truly rests.
  void _trackHold(Offset screenPosition) {
    if (!settings.quickShape) {
      return;
    }
    final Offset? anchor = _holdAnchor;
    if (anchor != null && (screenPosition - anchor).distance <= AppDrawingAssist.quickShapeHoldSlopScreen) {
      return;
    }
    _holdAnchor = screenPosition;
    _holdTimer?.cancel();
    _holdTimer = Timer(AppDrawingAssist.quickShapeHoldDuration, () {
      _holdTimer = null;
      onHold();
    });
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _holdAnchor = null;
  }
}
