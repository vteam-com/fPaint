import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/stroke_modifier_toggle.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/symmetry_mode.dart';

/// The symmetry-painting settings of the editor: whether strokes are
/// mirrored, how, and where the symmetry guide sits.
///
/// Editor session state rather than a stored preference, so a fresh session
/// never mirrors strokes the artist did not ask for. The guide's centre is
/// kept as a fraction of the canvas, so it stays put relative to the artwork
/// when the canvas is resized, rotated or swapped for another document.
class SymmetryModel extends ChangeNotifier implements StrokeModifierToggle {
  bool _enabled = AppDrawingAssist.symmetryEnabledDefault;
  SymmetryMode _mode = SymmetryMode.vertical;
  int _radialSegments = AppDrawingAssist.symmetryRadialSegmentsDefault;
  bool _radialMirror = AppDrawingAssist.symmetryRadialMirrorDefault;
  Offset _centerFraction = _defaultCenterFraction;
  double _angle = AppMath.zero.toDouble();

  static const Offset _defaultCenterFraction = Offset(
    AppDrawingAssist.symmetryCenterFractionDefault,
    AppDrawingAssist.symmetryCenterFractionDefault,
  );

  /// Whether new strokes are mirrored.
  @override
  bool get enabled => _enabled;

  /// How strokes are mirrored while [enabled]; kept while symmetry is off so
  /// turning it back on restores it.
  SymmetryMode get mode => _mode;

  /// How many segments a radial symmetry repeats a stroke into.
  int get radialSegments => _radialSegments;

  /// Whether a radial symmetry also mirrors each segment (kaleidoscope).
  bool get radialMirror => _radialMirror;

  /// The guide's rotation from upright, in radians (clockwise on screen).
  double get angle => _angle;

  /// Turns symmetry painting on or off.
  @override
  void setEnabled(bool value) {
    if (_enabled == value) {
      return;
    }
    _enabled = value;
    notifyListeners();
  }

  /// Picks [value] as the symmetry mode and turns symmetry on.
  void setMode(SymmetryMode value) {
    if (_enabled && _mode == value) {
      return;
    }
    _mode = value;
    _enabled = true;
    notifyListeners();
  }

  /// Sets how many segments a radial symmetry uses, clamped to the supported
  /// range.
  void setRadialSegments(int value) {
    final int clamped = value.clamp(
      AppDrawingAssist.symmetryRadialSegmentsMin,
      AppDrawingAssist.symmetryRadialSegmentsMax,
    );
    if (_radialSegments == clamped) {
      return;
    }
    _radialSegments = clamped;
    notifyListeners();
  }

  /// Sets whether a radial symmetry mirrors each segment.
  void setRadialMirror(bool value) {
    if (_radialMirror == value) {
      return;
    }
    _radialMirror = value;
    notifyListeners();
  }

  /// The guide centre in canvas coordinates, for a canvas of [canvasSize].
  Offset centerOn(Size canvasSize) {
    return Offset(_centerFraction.dx * canvasSize.width, _centerFraction.dy * canvasSize.height);
  }

  /// Moves the guide centre to [canvasPoint], kept inside a canvas of
  /// [canvasSize].
  void moveCenter(Offset canvasPoint, Size canvasSize) {
    if (canvasSize.isEmpty) {
      return;
    }
    final Offset fraction = Offset(
      (canvasPoint.dx / canvasSize.width).clamp(AppVisual.none, AppVisual.full),
      (canvasPoint.dy / canvasSize.height).clamp(AppVisual.none, AppVisual.full),
    );
    if (fraction == _centerFraction) {
      return;
    }
    _centerFraction = fraction;
    notifyListeners();
  }

  /// Turns the guide to [radians] from upright, normalized to one turn.
  void setAngle(double radians) {
    final double normalized = radians % AppMath.radiansPerFullTurn;
    if (normalized == _angle) {
      return;
    }
    _angle = normalized;
    notifyListeners();
  }

  /// Puts the guide back in the middle of the canvas, upright.
  void resetAxis() {
    if (_centerFraction == _defaultCenterFraction && _angle == AppMath.zero) {
      return;
    }
    _centerFraction = _defaultCenterFraction;
    _angle = AppMath.zero.toDouble();
    notifyListeners();
  }

  /// The copies a stroke started now must be drawn with on a canvas of
  /// [canvasSize], or null while symmetry is off.
  StrokeSymmetry? strokeSymmetryFor(Size canvasSize) {
    if (!_enabled) {
      return null;
    }
    return StrokeSymmetry.around(
      mode: _mode,
      center: centerOn(canvasSize),
      angle: _angle,
      radialSegments: _radialSegments,
      radialMirror: _radialMirror,
    );
  }
}

/// Snaps [radians] to the nearest multiple of
/// [AppDrawingAssist.symmetryAngleSnapDegrees] when it is within
/// [AppDrawingAssist.symmetryAngleSnapToleranceDegrees] of it.
double snapSymmetryAngle(double radians) {
  final double degrees = radians * AppMath.degreesPerHalfTurn / math.pi;
  final double nearest =
      (degrees / AppDrawingAssist.symmetryAngleSnapDegrees).roundToDouble() * AppDrawingAssist.symmetryAngleSnapDegrees;
  if ((degrees - nearest).abs() > AppDrawingAssist.symmetryAngleSnapToleranceDegrees) {
    return radians;
  }
  return nearest * math.pi / AppMath.degreesPerHalfTurn;
}
