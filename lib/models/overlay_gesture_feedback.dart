import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/transform_helper.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';

/// Which live readout an overlay toolbar drag is showing.
enum OverlayFeedbackKind {
  /// No readout.
  none,

  /// The cumulative scale percentage of a drag-to-scale gesture.
  scale,

  /// The cumulative rotation (degrees) of a drag-to-rotate gesture.
  rotate,
}

/// The live scale/rotation readout of a selection or transform toolbar drag.
///
/// Holds the value accumulated since the drag began and ticks a haptic each
/// time it crosses a snap interval. One readout shows at a time: starting a
/// scale ends a rotation and vice versa.
class OverlayGestureFeedback {
  OverlayFeedbackKind _kind = OverlayFeedbackKind.none;
  double _scalePercent = AppMath.percentScale;
  double _rotationDegrees = 0;

  /// The readout currently shown.
  OverlayFeedbackKind get kind => _kind;

  /// The cumulative scale percentage (100 when no scale drag is running).
  double get scalePercent => _scalePercent;

  /// The cumulative rotation in degrees (0 when no rotate drag is running).
  double get rotationDegrees => _rotationDegrees;

  /// Whether the scale readout is shown.
  bool get isScaleVisible => _kind == OverlayFeedbackKind.scale;

  /// Whether the rotation readout is shown.
  bool get isRotationVisible => _kind == OverlayFeedbackKind.rotate;

  /// Whether any readout is shown.
  bool get isVisible => _kind != OverlayFeedbackKind.none;

  /// Starts a fresh scale readout at 100%.
  void beginScale() => _restart(OverlayFeedbackKind.scale);

  /// Starts a fresh rotation readout at 0°.
  void beginRotate() => _restart(OverlayFeedbackKind.rotate);

  /// Multiplies the scale readout by [factor], starting one if none is shown.
  void addScale(double factor) {
    if (!isScaleVisible) {
      beginScale();
    }
    final double previous = _scalePercent;
    _scalePercent *= factor;
    triggerScaleSnapHaptic(previous, _scalePercent);
  }

  /// Adds [angleRadians] to the rotation readout, starting one if none is shown.
  void addRotation(double angleRadians) {
    if (!isRotationVisible) {
      beginRotate();
    }
    final double previous = _rotationDegrees;
    _rotationDegrees += radiansToDegrees(angleRadians);
    triggerRotationSnapHaptic(previous, _rotationDegrees);
  }

  /// Hides the readout and resets both values.
  void end() => _restart(OverlayFeedbackKind.none);

  void _restart(OverlayFeedbackKind kind) {
    _kind = kind;
    _scalePercent = AppMath.percentScale;
    _rotationDegrees = 0;
  }
}
