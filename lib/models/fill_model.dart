// ignore: fcheck_one_class_per_file
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/visible_model.dart';

// Exports
export 'package:fpaint/helpers/draw_path_helper.dart';

/// Defines the available fill modes for shapes in the paint application.
///
/// - [solid]: Single color fill
/// - [linear]: Linear gradient fill with two or more color stops
/// - [radial]: Radial gradient fill emanating from a center point
enum FillMode { solid, linear, radial }

/// Manages fill properties and gradient configuration for shapes.
///
/// This model extends [VisibleModel] to provide visibility control and manages
/// different fill modes including solid colors and gradients. It handles the
/// creation and manipulation of gradient points for linear and radial fills.
///
/// The model supports:
/// - Solid color fills
/// - Linear gradients with multiple color stops
/// - Radial gradients with configurable center points
/// - Dynamic gradient point management
class FillModel extends VisibleModel {
  ///-------------------------------------------
  /// Mode
  FillMode _mode = FillMode.solid;

  bool _halftoneEnabled = false;
  bool _hatchEnabled = false;

  /// Whether flood fill should render as a halftone pattern.
  bool get halftoneEnabled => _halftoneEnabled;

  /// Whether flood fill should render as a halftone pattern. Halftone and hatch
  /// are mutually exclusive patterns: enabling one disables the other.
  set halftoneEnabled(bool value) {
    _halftoneEnabled = value;
    if (value) {
      _hatchEnabled = false;
    }
  }

  /// Whether flood fill should render as a hatch pattern (see `HatchPattern`).
  bool get hatchEnabled => _hatchEnabled;

  /// Whether flood fill should render as a hatch pattern. Halftone and hatch
  /// are mutually exclusive patterns: enabling one disables the other.
  set hatchEnabled(bool value) {
    _hatchEnabled = value;
    if (value) {
      _halftoneEnabled = false;
    }
  }

  /// Whether the hatch fill pattern draws a second, perpendicular line set.
  bool hatchCrossed = false;

  /// Whether the active flood fill session samples all visible layers.
  bool sampleAllLayers = false;

  int _halftoneMaxDotSizePercent = AppHalftone.defaultDotSizePercent;

  /// Relative maximum dot size for halftone flood fill in percent.
  int get halftoneMaxDotSizePercent => _halftoneMaxDotSizePercent;

  /// Relative maximum dot size for halftone flood fill in percent.
  set halftoneMaxDotSizePercent(int value) {
    _halftoneMaxDotSizePercent = value.clamp(AppMath.zero, AppLimits.percentMax);
  }

  /// Relative maximum dot radius scale for halftone rendering.
  double get halftoneMaxDotSizeFactor => _halftoneMaxDotSizePercent / AppLimits.percentMax;

  /// Gets the current fill mode.
  FillMode get mode => _mode;

  /// Sets the fill mode.
  set mode(FillMode newMode) {
    _mode = newMode;
    if (_mode == FillMode.solid) {
      clear();
    }
  }

  List<GradientPoint> gradientPoints = <GradientPoint>[];

  /// The ordered list of color stops for the gradient (minimum 2).
  ///
  /// This is the authoritative color list used for rendering and the side-panel
  /// editor.  The first entry corresponds to the start handle color and the
  /// last entry corresponds to the end/outer handle color.  Intermediate entries
  /// produce additional color stops that are distributed evenly between the two
  /// handles.
  List<Color> gradientStopColors = <Color>[
    AppColors.gradientDefaultStart,
    AppColors.gradientDefaultEnd,
  ];

  /// The ordered list of stop positions for the gradient (values 0.0–1.0).
  ///
  /// Must have the same length as [gradientStopColors].  The first value is
  /// always `0.0` and the last is always `1.0`.  Inner values must be strictly
  /// between the surrounding values so the gradient always renders correctly.
  List<double> gradientStopPositions = <double>[0.0, 1.0];

  /// Minimum number of color stops for a gradient.
  static const int gradientStopMin = 2;

  /// Clears the gradient points and hides the fill.
  @override
  void clear() {
    this.gradientPoints.clear();
    sampleAllLayers = false;
    this.isVisible = false;
  }

  /// Sets the color of the stop at [index] and keeps the canvas endpoint
  /// handles in step with it (see [syncGradientHandleColors]).
  void setGradientStopColor(int index, Color color) {
    gradientStopColors[index] = color;
    syncGradientHandleColors();
  }

  /// Mirrors the first / last stop colors onto the start / end canvas handles
  /// once both exist, so a dragged handle shows the color it renders with.
  void syncGradientHandleColors() {
    if (gradientPoints.length < AppMath.pair) {
      return;
    }
    gradientPoints.first.color = gradientStopColors.first;
    gradientPoints.last.color = gradientStopColors.last;
  }

  /// Adds a gradient point to the list of gradient points.
  void addPoint(GradientPoint pointToAdd) {
    this.gradientPoints.add(pointToAdd);
  }

  /// Calculates the center point of the gradient based on the gradient points.
  Offset get centerPoint => Offset(
    gradientPoints.fold<double>(
          0.0,
          (double sum, GradientPoint point) => sum + point.offset.dx,
        ) /
        gradientPoints.length,
    gradientPoints.fold<double>(
          0.0,
          (double sum, GradientPoint point) => sum + point.offset.dy,
        ) /
        gradientPoints.length,
  );
}

/// Represents a point in a gradient with an offset and a color.
class GradientPoint {
  GradientPoint({
    required this.offset,
    required this.color,
  });

  /// The offset of the gradient point.
  Offset offset;

  /// The color of the gradient point.
  Color color;
}
