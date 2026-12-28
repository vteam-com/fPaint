// ignore: fcheck_dead_code
// Host apps use this public API; repaintHudOverlay has no caller in lib/.
part of 'app_provider.dart';

/// The canvas HUD readouts as this provider's own members; the state itself is
/// [AppProvider.hud].
extension AppProviderHud on AppProvider {
  /// Gets whether the live brush-size preview overlay is visible.
  bool get isBrushSizePreviewVisible => hud.brushSizePreview.isVisible;

  /// Gets the current live brush-size preview diameter in canvas units.
  double? get brushSizePreviewSize => hud.brushSizePreview.value?.size;

  /// Gets the current live brush-size preview position in main-view space.
  Offset? get brushSizePreviewPosition => hud.brushSizePreview.value?.position;

  /// Gets an inverse of the active brush color for preview visibility.
  Color get brushSizePreviewColor => brushColor;

  /// Whether an in-progress smudge/blur gesture marquee should be drawn.
  bool get isPixelBrushGestureVisible => hud.pixelBrushGesture.isVisible;

  /// The in-progress smudge/blur gesture points, in canvas space.
  List<Offset>? get pixelBrushGesturePoints => hud.pixelBrushGesture.value?.points;

  /// The brush size (canvas units) of the in-progress smudge/blur gesture.
  double get pixelBrushGestureSize => hud.pixelBrushGesture.value?.size ?? 0.0;

  /// Whether the pointer-up smudge/blur commit is currently generating the
  /// image, so the main view should show the processing shimmer.
  bool get isPixelBrushCommitting => hud.isPixelBrushCommitting;

  /// Marks the smudge/blur commit as running or finished; see
  /// [CanvasHud.setPixelBrushCommitting].
  void setPixelBrushCommitting({required bool committing}) => hud.setPixelBrushCommitting(committing: committing);

  /// Publishes the in-progress smudge/blur gesture so the main view can draw its
  /// swept-band marquee, once per [symmetry] copy. Snapshots [points] so later
  /// mutation of the stroke list can't tear a frame mid-paint.
  void showPixelBrushGesture({
    required List<Offset> points,
    required double size,
    StrokeSymmetry? symmetry,
  }) {
    hud.pixelBrushGesture.show((points: List<Offset>.of(points), size: size, symmetry: symmetry));
  }

  /// Clears the smudge/blur gesture marquee and processing state (on commit or
  /// abandon).
  void clearPixelBrushGesture() => hud.clearPixelBrushGesture();

  void _showBrushSizePreview(double value) {
    hud.brushSizePreview.show((size: value, position: null), linger: AppDefaults.brushSizePreviewDuration);
  }

  /// Shows the brush-size preview at the current pointer position while the user draws.
  void showDrawingToolPreviewAt({
    required double size,
    required Offset position,
  }) {
    hud.brushSizePreview.show((size: size, position: position));
  }

  /// Hides any active drawing-time brush-size preview immediately.
  void hideDrawingToolPreview() => hud.brushSizePreview.hide();

  /// Whether the live Edge Detection tolerance HUD should be shown.
  bool get isWandToleranceHudVisible => hud.wandTolerance.isVisible;

  /// The tolerance shown in the live wand HUD (raw 1–100, read as a percentage).
  int? get wandToleranceHudTolerance => hud.wandTolerance.value?.tolerance;

  /// The main-view-space position the wand HUD is anchored to.
  Offset? get wandToleranceHudPosition => hud.wandTolerance.value?.position;

  /// Shows or updates the live Edge Detection tolerance HUD at [position].
  void showWandToleranceHud({required int tolerance, required Offset position}) =>
      hud.wandTolerance.show((tolerance: tolerance, position: position));

  /// Hides the live Edge Detection tolerance HUD.
  void hideWandToleranceHud() => hud.wandTolerance.hide();

  /// The tolerance shown in the top "Fill Tolerance" bar while a paint-bucket
  /// tolerance drag is active, or null when the bar is hidden.
  int? get fillTolerancePreview => hud.fillTolerance.value;

  /// Shows/updates the top "Fill Tolerance" bar with [value].
  void showFillTolerancePreview(int value) => hud.fillTolerance.show(value);

  /// Hides the top "Fill Tolerance" bar.
  void hideFillTolerancePreview() => hud.fillTolerance.hide();

  /// Screen-space start point of an active horizontal tolerance drag (wand or
  /// paint bucket), or null when no such drag is active. While set, the OS
  /// cursor is hidden and a fixed marker is pinned here, so the tolerance scrub
  /// reads as adjusting a value in place rather than dragging across the canvas.
  Offset? get tolerancePointerAnchor => hud.tolerancePointer.value;

  /// Whether a horizontal tolerance drag is holding the pointer at its start.
  bool get isTolerancePointerLocked => hud.tolerancePointer.isVisible;

  /// Pins the tolerance drag to [screenAnchor]: hides the cursor and shows the
  /// fixed anchor marker.
  void beginTolerancePointerLock(Offset screenAnchor) => hud.tolerancePointer.show(screenAnchor);

  /// Releases the tolerance pointer lock, restoring the cursor.
  void endTolerancePointerLock() => hud.tolerancePointer.hide();

  /// Whether the live viewport-rotation angle readout should be shown.
  bool get isViewportRotationFeedbackVisible => hud.viewportRotation.isVisible;

  /// Shows the live viewport-angle readout for the current rotation.
  void showViewportRotationFeedback() => hud.viewportRotation.show(canvasRotation);

  /// Hides the live viewport-angle readout.
  void hideViewportRotationFeedback() => hud.viewportRotation.hide();

  /// The symmetry copies the in-progress smudge/blur/effect gesture marquee is
  /// drawn with, or null when it is drawn once.
  StrokeSymmetry? get pixelBrushGestureSymmetry => hud.pixelBrushGesture.value?.symmetry;

  /// Rebuilds only the gesture HUD overlays (see [hudOverlayRepaintListenable]).
  void repaintHudOverlay() {
    hud.repaint();
  }
}
