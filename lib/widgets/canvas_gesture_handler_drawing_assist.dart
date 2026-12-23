part of 'canvas_gesture_handler.dart';

/// Procreate/Sketchbook-style drawing assists layered over the freehand
/// gestures: StreamLine stabilization, QuickShape hold-to-snap, multi-finger
/// tap undo/redo, and the transient banner that confirms them.
///
/// Every assist works the same with a mouse, trackpad, pen or finger: the
/// stabilizer and the hold are measured in screen pixels, so they feel
/// identical at any zoom.
extension _CanvasGestureHandlerDrawingAssist on _CanvasGestureHandlerState {
  /// Resets the assists for a new pointer gesture starting at [canvasPosition].
  void _beginDrawingAssist(Offset canvasPosition) {
    _strokeStabilizer.begin(canvasPosition);
    _cancelQuickShapeHold();
    _isQuickShapeSnapped = false;
  }

  /// Drops the assists' per-gesture state (pointer released or cancelled).
  void _endDrawingAssist() {
    _strokeStabilizer.reset();
    _cancelQuickShapeHold();
  }

  /// Runs a freehand move through the assists and returns the canvas point the
  /// stroke should extend to, or null when nothing should be appended (the
  /// pointer is still slack on the StreamLine string, or the stroke already
  /// snapped to a shape).
  Offset? _assistFreehandPoint(AppProvider appProvider, Offset canvasPosition, Offset localPosition) {
    if (_isQuickShapeSnapped) {
      return null;
    }
    _trackQuickShapeHold(appProvider, localPosition);
    final double radius =
        AppPreferences.of(context).streamLine * AppDrawingAssist.streamLineMaxRadiusScreen / appProvider.layers.scale;
    return _strokeStabilizer.follow(canvasPosition, radius: radius);
  }

  /// Ends a freehand stroke's stabilization and returns the point the stroke
  /// must still reach so it ends under the pointer, or null when it already
  /// does (or snapped to a shape, which must stay clean).
  Offset? _finishFreehandAssist() {
    final Offset? catchUp = _strokeStabilizer.finish();
    _cancelQuickShapeHold();
    return _isQuickShapeSnapped ? null : catchUp;
  }

  /// Restarts the QuickShape hold whenever the pointer moves past the hold
  /// slop, so the timer only completes once the pointer truly rests.
  void _trackQuickShapeHold(AppProvider appProvider, Offset localPosition) {
    if (!AppPreferences.of(context).quickShape) {
      return;
    }
    final Offset? anchor = _quickShapeHoldAnchor;
    if (anchor != null && (localPosition - anchor).distance <= AppDrawingAssist.quickShapeHoldSlopScreen) {
      return;
    }
    _quickShapeHoldAnchor = localPosition;
    _quickShapeHoldTimer?.cancel();
    _quickShapeHoldTimer = Timer(AppDrawingAssist.quickShapeHoldDuration, () => _snapQuickShape(appProvider));
  }

  void _cancelQuickShapeHold() {
    _quickShapeHoldTimer?.cancel();
    _quickShapeHoldTimer = null;
    _quickShapeHoldAnchor = null;
  }

  /// Replaces the in-progress freehand stroke with the clean shape it was
  /// meant to be, when one is recognized.
  void _snapQuickShape(AppProvider appProvider) {
    _quickShapeHoldTimer = null;
    final LayerProvider layer = appProvider.layers.selectedLayer;
    if (!mounted || _activePointerId == -1 || !layer.isUserDrawing || appProvider.crossLayerEraser.isActive) {
      return;
    }
    final UserActionDrawing? stroke = layer.lastUserAction;
    if (stroke is! StrokeAction) {
      return;
    }
    final List<Offset> points = <Offset>[...stroke.positions, ?_strokeStabilizer.pendingCatchUp];
    final QuickShapeFit? fit = fitQuickShape(
      points,
      minLength: AppDrawingAssist.quickShapeMinStrokeLengthScreen / appProvider.layers.scale,
    );
    if (fit == null || !layer.replaceActiveStrokePoints(fit.points)) {
      return;
    }
    _isQuickShapeSnapped = true;
    _strokeStabilizer.reset();
    unawaited(HapticFeedback.mediumImpact());
    _showGestureFeedback(_quickShapeLabel(context.l10n, fit.kind));
    appProvider.layers.repaintCanvas();
  }

  /// Undoes on a two-finger tap and redoes on a three-finger tap.
  void _handleFingerTap(AppProvider appProvider, int fingers) {
    if (!AppPreferences.of(context).fingerTapGestures) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    if (fingers == AppDrawingAssist.undoTapFingers && appProvider.undoProvider.canUndo) {
      unawaited(appProvider.undoAction());
      _showGestureFeedback(l10n.gestureUndo);
    } else if (fingers == AppDrawingAssist.redoTapFingers && appProvider.undoProvider.canRedo) {
      unawaited(appProvider.redoAction());
      _showGestureFeedback(l10n.gestureRedo);
    } else {
      return;
    }
    unawaited(HapticFeedback.lightImpact());
  }

  /// Shows [label] in the gesture banner for a moment.
  void _showGestureFeedback(String label) {
    _gestureFeedback.value = label;
    _gestureFeedbackTimer?.cancel();
    _gestureFeedbackTimer = Timer(AppDrawingAssist.feedbackLinger, () => _gestureFeedback.value = null);
  }

  /// The banner overlaid at the top of the canvas.
  Widget _buildGestureFeedbackBanner() {
    return Positioned(
      top: AppSpacing.large,
      left: AppMath.zero.toDouble(),
      right: AppMath.zero.toDouble(),
      child: IgnorePointer(
        child: Center(
          child: ValueListenableBuilder<String?>(
            valueListenable: _gestureFeedback,
            builder: (BuildContext _, String? label, Widget? _) {
              return AnimatedSwitcher(
                duration: AppDefaults.toolPanelRevealAnimationDuration,
                child: label == null
                    ? const SizedBox.shrink()
                    : KeyedSubtree(
                        key: ValueKey<String>(label),
                        child: buildOverlayFeedbackBubble(label: label),
                      ),
              );
            },
          ),
        ),
      ),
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
