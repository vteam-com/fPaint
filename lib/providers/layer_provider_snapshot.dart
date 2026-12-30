part of 'layer_provider.dart';

/// Snapshot capture/restore of a [LayerProvider]'s undoable content state.
///
/// Extracted into a `part of` extension to keep [LayerProvider] under fCheck's
/// per-class LOC limit (same rationale as [LayerTransform]). This is the single
/// authority for which fields a layer restore covers; undo flows must not
/// hand-roll their own field lists (the copies drift — a cancel path once
/// restored stacks but not blend mode/opacity).
extension LayerSnapshot on LayerProvider {
  /// A cheap fingerprint of everything that affects this layer's rendered
  /// pixels: its identity, content (both stacks and the newest action) and
  /// compositing (visibility, opacity, blend mode, clipping, background fill).
  ///
  /// It deliberately ignores render caches, so it stays stable across
  /// `clearCache`. The single source for source-cache invalidation (wand
  /// sampling, smudge/blur source): a field added here covers every cache.
  int get contentSignature => Object.hash(
    this,
    actionStack.length,
    redoStack.length,
    lastUserAction,
    isVisible,
    opacity,
    blendMode,
    isClippedToBelow,
    backgroundColor,
  );

  /// Captures every field [restoreFromSnapshot] puts back.
  LayerStateSnapshot captureSnapshot() {
    return LayerStateSnapshot(
      actions: List<UserActionDrawing>.from(actionStack),
      redoActions: List<UserActionDrawing>.from(redoStack),
      hasChanged: hasChanged,
      backgroundColor: backgroundColor,
      blendMode: blendMode,
      opacity: opacity,
    );
  }

  /// Restores the layer to [snapshot] and drops the stale render cache.
  void restoreFromSnapshot(LayerStateSnapshot snapshot) {
    actionStack
      ..clear()
      ..addAll(snapshot.actions);
    redoStack
      ..clear()
      ..addAll(snapshot.redoActions);
    backgroundColor = snapshot.backgroundColor;
    blendMode = snapshot.blendMode;
    opacity = snapshot.opacity;
    hasChanged = snapshot.hasChanged;
    clearCache();
  }

  /// Replaces the layer's whole content with [image] placed at [offset]: both
  /// stacks are cleared and any background fill dropped (the raster already
  /// carries it).
  void replaceContentWithImage(ui.Image image, {Offset offset = Offset.zero}) {
    actionStack.clear();
    redoStack.clear();
    backgroundColor = null;
    addImage(imageToAdd: image, offset: offset);
  }

  /// Rasterizes the layer as shown, opacity and blend mode included, at
  /// [canvasSize] into one full-canvas [ImageAction], to merge into another
  /// layer.
  ///
  /// The caller owns the new image (typically by placing the action on a stack
  /// whose undo record retains it).
  ImageAction flattenToImageAction(Size canvasSize) {
    return ImageAction.flattened(
      image: renderImageWH(canvasSize.width.toInt(), canvasSize.height.toInt(), asShown: true),
      canvasSize: canvasSize,
    );
  }

  /// Async, raw-content counterpart of [flattenToImageAction] for history
  /// compaction: renders the action stack (no layer opacity/blend baked in)
  /// with `toImage`, never a chained `toImageSync`.
  Future<ImageAction> flattenToImageActionAsync() async {
    final ui.Image image = await renderCanvasImage(
      width: size.width.toInt(),
      height: size.height.toInt(),
      draw: _renderActionStack,
    );
    return ImageAction.flattened(image: image, canvasSize: size);
  }

  /// Rasterizes the background plus the first [actionCount] actions inside
  /// [bounds] at native resolution — cost O(bounds), not O(canvas). [bounds]
  /// must lie on whole pixels.
  Future<ui.Image> renderActionsInRegion({required Rect bounds, required int actionCount}) {
    return renderCanvasImage(
      width: bounds.width.toInt(),
      height: bounds.height.toInt(),
      draw: (ui.Canvas canvas) {
        canvas.translate(-bounds.left, -bounds.top);
        _renderActionStack(canvas, actionCount: actionCount);
      },
    );
  }
}
