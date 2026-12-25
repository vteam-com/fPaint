part of 'app_provider.dart';

/// The ruler: whether strokes follow it right now, and the edge a stroke
/// starting at a given point locks onto.
///
/// Like symmetry, the ruler is a stroke modifier: it changes how the freehand
/// tools, the line and every armed effect brush lay their strokes down and
/// gates none of them. The rectangle, circle, tap tools and selector never
/// follow it, so its guide only shows while a tool that does is active.
extension AppProviderRuler on AppProvider {
  /// Whether the active tool (or the armed effect brush) follows the ruler
  /// while it is on.
  bool get toolHonorsRuler => toolHonors(ActionOptions.ruler);

  /// Whether strokes follow the ruler right now: it is on and the active tool
  /// honours it.
  bool get isRulerActive => rulerModel.enabled && toolHonorsRuler;

  /// The ruler edge a stroke starting at [canvasPoint] follows, or null when
  /// the stroke is drawn freely (ruler off or out of reach).
  RulerStrokeLock? rulerStrokeLockAt(Offset canvasPoint) =>
      isRulerActive ? rulerModel.strokeLockAt(canvasPoint, scale: layers.scale) : null;
}
