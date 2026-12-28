import 'package:flutter/widgets.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/providers/hud_slot.dart';

/// The transient readouts drawn over the canvas while the user works.
///
/// They change at pointer-move frequency, so this notifies its own listeners
/// and never the whole app shell.
class CanvasHud extends ChangeNotifier {
  /// Creates a HUD showing nothing. [onTolerancePointerChanged] runs, before
  /// the repaint, when [tolerancePointer] is pinned, moved or released.
  CanvasHud({required this._onTolerancePointerChanged});

  final VoidCallback _onTolerancePointerChanged;

  /// Brush-size ring: its diameter (canvas units) and main-view anchor, or a
  /// null anchor to centre it while a size control is being changed.
  late final HudSlot<({double size, Offset? position})> brushSizePreview = HudSlot<({double size, Offset? position})>(
    repaint,
  );

  /// Top "Fill Tolerance" bar value while a paint-bucket tolerance drag runs.
  late final HudSlot<int> fillTolerance = HudSlot<int>(repaint);

  /// The in-progress smudge/blur stroke's points (canvas space), brush size
  /// and symmetry. The effect renders once on pointer-up; during the drag only
  /// this swept-band outline shows, so no move costs a rasterization.
  late final HudSlot<({List<Offset> points, double size, StrokeSymmetry? symmetry})> pixelBrushGesture =
      HudSlot<({List<Offset> points, double size, StrokeSymmetry? symmetry})>(repaint);

  /// Screen-space anchor a tolerance drag pins the pointer to.
  late final HudSlot<Offset> tolerancePointer = HudSlot<Offset>(() {
    _onTolerancePointerChanged();
    repaint();
  });

  /// Viewport angle readout during a rotate gesture, holding the angle shown.
  late final HudSlot<double> viewportRotation = HudSlot<double>(repaint);

  /// Edge Detection tolerance badge: the value (raw 1–100) and main-view
  /// anchor shown while dragging the wand tolerance.
  late final HudSlot<({int tolerance, Offset position})> wandTolerance = HudSlot<({int tolerance, Offset position})>(
    repaint,
  );

  bool _isPixelBrushCommitting = false;

  /// Whether the pointer-up smudge/blur commit is generating the image, so the
  /// affected region shows the processing shimmer.
  bool get isPixelBrushCommitting => _isPixelBrushCommitting;

  /// Marks the smudge/blur commit as running or finished. No-op when the state
  /// is unchanged.
  void setPixelBrushCommitting({required bool committing}) {
    if (_isPixelBrushCommitting == committing) {
      return;
    }
    _isPixelBrushCommitting = committing;
    repaint();
  }

  /// Clears the smudge/blur marquee and processing state (on commit or
  /// abandon).
  void clearPixelBrushGesture() {
    final bool wasCommitting = _isPixelBrushCommitting;
    _isPixelBrushCommitting = false;
    if (!pixelBrushGesture.hide() && wasCommitting) {
      repaint();
    }
  }

  /// Redraws the HUD.
  void repaint() => notifyListeners();

  @override
  void dispose() {
    for (final HudSlot<Object> slot in <HudSlot<Object>>[
      brushSizePreview,
      fillTolerance,
      pixelBrushGesture,
      tolerancePointer,
      viewportRotation,
      wandTolerance,
    ]) {
      slot.dispose();
    }
    super.dispose();
  }
}
