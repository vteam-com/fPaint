import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/ruler_end.dart';
import 'package:fpaint/models/ruler_stroke_lock.dart';
import 'package:fpaint/models/stroke_modifier_toggle.dart';

/// The editor's ruler: a straightedge laid over the canvas that a stroke
/// started beside it follows.
///
/// Its centre and angle live in canvas space, so pan, zoom and view rotation
/// carry it with the artwork; its length and thickness are screen pixels, so it
/// stays the same easy size to grab at any zoom. Editor session state, never
/// persisted, like the symmetry settings.
///
/// The model cannot see the view, so turning the ruler on (or asking to
/// recentre it) only marks its placement as pending; the on-canvas guide, which
/// knows the view, settles it with [resolvePlacement].
class RulerModel extends ChangeNotifier implements StrokeModifierToggle {
  bool _enabled = AppDrawingAssist.rulerEnabledDefault;
  Offset? _center;
  double _angle = AppMath.zero.toDouble();
  double _lengthScreen = AppDrawingAssist.rulerLengthMinScreen;
  bool _placementPending = false;
  bool _recenterRequested = false;

  /// Whether the ruler is on.
  @override
  bool get enabled => _enabled;

  /// The ruler's centre in canvas coordinates, or null until it is first
  /// placed.
  Offset? get center => _center;

  /// The ruler's rotation in radians, clockwise from pointing right, in
  /// `0 ..< 2π`. The [RulerEnd.end] grip sits this way from the centre.
  double get angle => _angle;

  /// The ruler's length on screen, from one grip's centre to the other's.
  double get lengthScreen => _lengthScreen;

  /// Whether the ruler is on but waits for the guide to place it in the view.
  bool get isPlacementPending => _enabled && _placementPending;

  /// The unit direction from the [RulerEnd.start] grip to the [RulerEnd.end]
  /// grip, in canvas space.
  Offset get direction => Offset(math.cos(_angle), math.sin(_angle));

  /// The angle as a protractor reads it: degrees counterclockwise from level,
  /// in `0 ..< 180` (a ruler reads the same from either end).
  double get protractorDegrees => radiansToDegrees(-_angle) % AppMath.degreesPerHalfTurn;

  /// [protractorDegrees] rounded to whole degrees, still in `0 ..< 180`.
  int get protractorWholeDegrees => protractorDegrees.round() % AppMath.degreesPerHalfTurn.round();

  /// Turns the ruler on or off. Turning it on asks the guide to bring it into
  /// view if it is not on screen.
  @override
  void setEnabled(bool value) {
    if (_enabled == value) {
      return;
    }
    _enabled = value;
    _placementPending = value;
    notifyListeners();
  }

  /// Asks the guide to lay the ruler level across the middle of the view.
  void recenter() {
    _placementPending = true;
    _recenterRequested = true;
    notifyListeners();
  }

  /// Settles a pending placement for a view of [viewSize] seen through
  /// [viewport]: the ruler stays where it was while its centre is on screen,
  /// and is otherwise laid level across the middle of the view. The view starts
  /// at [viewOrigin], beside a panel that covers the rest of the canvas.
  void resolvePlacement({
    required Size viewSize,
    required ViewportTransform viewport,
    Offset viewOrigin = Offset.zero,
  }) {
    if (!_placementPending) {
      return;
    }
    final Offset? center = _center;
    final Rect view = viewOrigin & viewSize;
    final bool keep = center != null && !_recenterRequested && view.contains(viewport.toScreen(center));
    if (!keep) {
      _center = viewport.toCanvas(view.center);
      _angle = AppMath.zero.toDouble();
      _lengthScreen = (viewSize.shortestSide * AppDrawingAssist.rulerLengthViewFraction).clamp(
        AppDrawingAssist.rulerLengthMinScreen,
        AppDrawingAssist.rulerLengthMaxScreen,
      );
    }
    _placementPending = false;
    _recenterRequested = false;
    notifyListeners();
  }

  /// Moves the ruler's centre to [canvasPoint].
  void moveCenter(Offset canvasPoint) {
    if (_center == canvasPoint) {
      return;
    }
    _center = canvasPoint;
    notifyListeners();
  }

  /// Turns the ruler about its centre to [radians], normalized to one turn.
  void setAngle(double radians) {
    final double normalized = radians % AppMath.radiansPerFullTurn;
    if (normalized == _angle) {
      return;
    }
    _angle = normalized;
    notifyListeners();
  }

  /// Turns the ruler about its centre to read [degrees] on a protractor.
  void setProtractorDegrees(double degrees) => setAngle(degreesToRadians(-degrees));

  /// Makes the ruler level, or plumb when it already is level.
  void toggleLevel() {
    const double quarterTurn = AppMath.degreesPerHalfTurn / AppMath.pair;
    setProtractorDegrees(protractorWholeDegrees == AppMath.zero ? quarterTurn : AppMath.zero.toDouble());
  }

  /// Where [end] sits, in canvas coordinates, at the canvas zoom [scale].
  Offset? endOn(RulerEnd end, double scale) {
    final Offset? center = _center;
    if (center == null) {
      return null;
    }
    final Offset half = direction * _halfLength(scale);
    return end == RulerEnd.end ? center + half : center - half;
  }

  /// Turns the ruler about [pivot], the far end from the [grabbed] grip, so
  /// the grabbed end points toward [toward] (canvas space, at zoom [scale]).
  ///
  /// Snaps to the nearest [AppDrawingAssist.rulerAngleSnapDegrees] step when
  /// close. Swinging about the far end, rather than the centre, lets the
  /// ruler be laid through two points of the artwork: put one end on the first
  /// point, then swing the other onto the second.
  void turnAbout(Offset pivot, {required RulerEnd grabbed, required Offset toward, required double scale}) {
    final Offset reach = grabbed == RulerEnd.end ? toward - pivot : pivot - toward;
    if (_center == null || reach == Offset.zero) {
      return;
    }
    final double snapped = snapAngleToInterval(
      math.atan2(reach.dy, reach.dx),
      snapIntervalDegrees: AppDrawingAssist.rulerAngleSnapDegrees,
      snapToleranceDegrees: AppDrawingAssist.rulerAngleSnapToleranceDegrees,
    );
    final Offset half = Offset(math.cos(snapped), math.sin(snapped)) * _halfLength(scale);
    _center = grabbed == RulerEnd.end ? pivot + half : pivot - half;
    _angle = snapped % AppMath.radiansPerFullTurn;
    notifyListeners();
  }

  /// The ruler edge a stroke starting at [canvasPoint] locks onto at the
  /// canvas zoom [scale], or null when it starts too far from the ruler.
  ///
  /// A stroke locks when it starts alongside the ruler, within
  /// [AppDrawingAssist.rulerSnapDistanceScreen] of either long edge, and then
  /// follows the edge on the side it started on.
  RulerStrokeLock? strokeLockAt(Offset canvasPoint, {required double scale}) {
    final Offset? center = _center;
    if (!_enabled || _placementPending || center == null) {
      return null;
    }
    final Offset along = direction;
    final Offset across = Offset(-along.dy, along.dx);
    final Offset fromCenter = canvasPoint - center;
    final double alongDistance = fromCenter.dx * along.dx + fromCenter.dy * along.dy;
    final double acrossDistance = fromCenter.dx * across.dx + fromCenter.dy * across.dy;
    final double halfThickness = AppDrawingAssist.rulerThicknessScreen / AppMath.pair / scale;
    if (alongDistance.abs() > _halfLength(scale) + halfThickness ||
        acrossDistance.abs() > halfThickness + AppDrawingAssist.rulerSnapDistanceScreen / scale) {
      return null;
    }
    final double edgeOffset = acrossDistance < AppMath.zero ? -halfThickness : halfThickness;
    return RulerStrokeLock(origin: center + across * edgeOffset, direction: along);
  }

  /// Half the ruler's length in canvas pixels at the canvas zoom [scale].
  double _halfLength(double scale) => _lengthScreen / AppMath.pair / scale;
}
