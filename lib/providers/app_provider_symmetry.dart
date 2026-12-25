part of 'app_provider.dart';

/// Symmetry painting: which strokes mirror right now, and the copies a stroke
/// starting now is drawn with.
///
/// Symmetry is a modifier like the selection: it changes how every stroke
/// tool and armed effect brush paints and gates none of them. The tap tools
/// (fill, text) and the selector never mirror, so the guide only shows while a
/// tool it applies to is active.
extension AppProviderSymmetry on AppProvider {
  /// Whether the active tool (or the armed effect brush) mirrors its strokes
  /// while symmetry is on.
  bool get toolHonorsSymmetry => effectBrushModel.isArmed || selectedTool.isSupported(ActionOptions.symmetry);

  /// Whether strokes are mirrored right now: symmetry is on and the active
  /// tool honours it.
  bool get isSymmetryActive => symmetryModel.enabled && toolHonorsSymmetry;

  /// The copies a stroke starting now must be drawn with, or null when it is
  /// drawn once.
  StrokeSymmetry? get activeStrokeSymmetry => isSymmetryActive ? symmetryModel.strokeSymmetryFor(layers.size) : null;

  /// The symmetry copies the in-progress smudge/blur/effect gesture marquee is
  /// drawn with, or null when it is drawn once.
  StrokeSymmetry? get pixelBrushGestureSymmetry => _pixelBrushGesture.value?.symmetry;
}
