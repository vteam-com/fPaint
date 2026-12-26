part of 'canvas_gesture_handler.dart';

/// Wires the drawing assists into the canvas: applies a QuickShape snap that
/// the [FreehandAssistSession] recognized, dispatches multi-finger taps to
/// undo/redo, and confirms both in the [GestureFeedbackBanner].
///
/// The assist logic itself lives in the session and the controller; this
/// extension only owns what needs the layer, the localizations and haptics.
extension _CanvasGestureHandlerDrawingAssist on _CanvasGestureHandlerState {
  /// Called by the session once the pointer rests at the end of a freehand
  /// stroke: snaps the stroke when it is still live and a shape is recognized.
  void _onQuickShapeHold() {
    // A stroke on the ruler is already straight: resting on it never snaps.
    if (!mounted || _activePointerId == -1 || _rulerLock != null) {
      return;
    }
    final AppProvider appProvider = AppProvider.of(context);
    final LayerProvider layer = appProvider.layers.selectedLayer;
    if (!layer.isUserDrawing || appProvider.crossLayerEraser.isActive) {
      return;
    }
    final UserActionDrawing? stroke = layer.lastUserAction;
    if (stroke is! StrokeAction) {
      return;
    }
    final QuickShapeFit? fit = _freehandAssist.recognizeShape(stroke.positions, scale: appProvider.layers.scale);
    if (fit == null || !layer.replaceActiveStrokePoints(fit.points)) {
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    _gestureFeedback.show(_quickShapeLabel(context.l10n, fit.kind));
    appProvider.layers.repaintCanvas();
  }

  /// Undoes on a two-finger tap and redoes on a three-finger tap.
  void _handleFingerTap(AppProvider appProvider, int fingers) {
    if (!_assistSettings.fingerTapGestures) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    if (fingers == AppDrawingAssist.undoTapFingers && appProvider.undoProvider.canUndo) {
      unawaited(appProvider.undoAction());
      _gestureFeedback.show(l10n.gestureUndo);
    } else if (fingers == AppDrawingAssist.redoTapFingers && appProvider.undoProvider.canRedo) {
      unawaited(appProvider.redoAction());
      _gestureFeedback.show(l10n.gestureRedo);
    } else {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
  }

  /// The gesture banner, centered at the top of the canvas.
  Widget _buildGestureFeedbackBanner() {
    return Positioned(
      top: AppSpacing.large,
      left: AppMath.zero.toDouble(),
      right: AppMath.zero.toDouble(),
      child: Center(child: GestureFeedbackBanner(controller: _gestureFeedback)),
    );
  }
}

/// The localized name of a snapped [kind].
String _quickShapeLabel(AppLocalizations l10n, QuickShapeKind kind) {
  return switch (kind) {
    QuickShapeKind.line => l10n.toolLine,
    QuickShapeKind.arc => l10n.shapeArc,
    QuickShapeKind.polyline => l10n.shapePolyline,
    QuickShapeKind.ellipse => l10n.shapeEllipse,
    QuickShapeKind.polygon => l10n.shapePolygon,
    QuickShapeKind.rectangle => l10n.toolRectangle,
  };
}
