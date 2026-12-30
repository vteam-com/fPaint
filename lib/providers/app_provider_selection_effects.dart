part of 'app_provider.dart';

/// Effect-preview operations split from the main selection file to keep the
/// primary selection workflow under the repo's LOC quality gate.
extension AppProviderSelectionEffects on AppProvider {
  /// Returns a stable snapshot of the current effect preview state.
  ///
  /// When [fullResolution] is false the snapshot targets the downscaled proxy,
  /// which is what live preview renders from.
  SelectionEffectPreviewState? _currentEffectPreviewState({bool fullResolution = false}) {
    if (!effectPreviewModel.isVisible ||
        effectPreviewModel.effect == null ||
        effectPreviewModel.sourceImage == null ||
        effectPreviewModel.proxyImage == null ||
        effectPreviewModel.erasePath == null ||
        effectPreviewModel.bounds == null) {
      return null;
    }

    return SelectionEffectPreviewState(
      effect: effectPreviewModel.effect!,
      sourceImage: fullResolution ? effectPreviewModel.sourceImage! : effectPreviewModel.proxyImage!,
      pixelScale: fullResolution ? AppEffects.defaultPixelScale : effectPreviewModel.proxyScale,
      selectionPath: Path.from(effectPreviewModel.erasePath!),
      bounds: effectPreviewModel.bounds!,
      strength: effectPreviewModel.strength,
      size: effectPreviewModel.size,
      coversEntireLayer: effectPreviewModel.coversEntireLayer,
    );
  }

  /// Updates one or both effect preview controls and re-renders the preview.
  Future<void> _updateEffectPreviewControls({
    double? strength,
    double? size,
  }) async {
    if (!effectPreviewModel.isVisible) {
      return;
    }

    if (strength != null) {
      effectPreviewModel.strength = strength;
    }
    if (size != null) {
      effectPreviewModel.size = size;
    }

    await _renderEffectPreview();
  }

  /// Captures the effect source image, mask path, and bounds for the current
  /// target: the active selection when one is visible, otherwise the whole
  /// active layer (without leaving a lingering select-all region).
  ///
  /// Returns null when the source image could not be produced. Callers own the
  /// returned image and must dispose it.
  Future<({ui.Image image, Path path, Rect bounds, bool coversEntireLayer})?> _captureEffectTarget() async {
    final Path? selectionPath = selectorModel.copyActiveClipPath();

    if (selectionPath != null) {
      final ui.Image? clippedImage = await createSelectionImage();
      if (clippedImage == null) {
        return null;
      }
      return (
        image: clippedImage,
        path: selectionPath,
        bounds: selectionPath.getBounds(),
        coversEntireLayer: false,
      );
    }

    final Rect bounds = Offset.zero & layers.size;
    return (
      image: layers.selectedLayer.toImageForStorage(layers.size),
      path: Path()..addRect(bounds),
      bounds: bounds,
      coversEntireLayer: true,
    );
  }

  /// Starts live preview mode for the selected [effect], [strength], and [size].
  ///
  /// Targets the active selection when one is visible; otherwise the effect
  /// applies to the whole active layer. Used by the on-canvas overlay / bottom
  /// sheet flow (the Brush section applies effects by painting them, so it does
  /// not use this preview path).
  Future<void> startEffectPreview(
    SelectionEffect effect, {
    double strength = AppEffects.defaultIntensity,
    double? size,
  }) async {
    if (isSelectedLayerLocked) {
      return;
    }

    final LayerProvider targetLayer = layers.selectedLayer;
    final ({ui.Image image, Path path, Rect bounds, bool coversEntireLayer})? target = await _captureEffectTarget();
    if (target == null) {
      return;
    }

    final ({ui.Image image, double scale}) proxy = await effectRenderer.buildPreviewProxy(target.image);

    effectPreviewLayer = targetLayer;
    effectPreviewModel.start(
      selectedEffect: effect,
      selectionImage: target.image,
      selectionProxyImage: proxy.image,
      selectionProxyScale: proxy.scale,
      selectionCoversEntireLayer: target.coversEntireLayer,
      selectionPath: target.path,
      selectionBounds: target.bounds,
      initialStrength: strength,
      initialSize: size ?? effect.defaultSize,
    );

    repaintToolOptions();

    await _renderEffectPreview();
  }

  /// Updates the active preview intensity and re-renders the effect live.
  Future<void> updateEffectPreviewStrength(double strength) async {
    await _updateEffectPreviewControls(strength: strength);
  }

  /// Updates the active preview size and re-renders the effect live.
  Future<void> updateEffectPreviewSize(double size) async {
    await _updateEffectPreviewControls(size: size);
  }

  /// Commits the current effect preview as a single undoable action on the
  /// layer it was started on, or drops it when that layer is gone.
  Future<void> confirmEffectPreview() async {
    final SelectionEffectPreviewState? state = _currentEffectPreviewState(fullResolution: true);
    if (state == null) {
      return;
    }

    final ui.Image maskedImage = await effectRenderer.buildMaskedImage(state);
    final bool coversEntireLayer = effectPreviewModel.coversEntireLayer;
    final LayerProvider? targetLayer = effectPreviewLayer;

    effectPreviewModel.clear();
    effectPreviewLayer = null;
    repaintToolOptions();

    if (!layers.selectLayerIfPresent(targetLayer)) {
      maskedImage.dispose();
      update();
      return;
    }

    replaceRegion(
      name: state.effect.name,
      erasePath: state.selectionPath,
      replacement: maskedImage,
      offset: Offset(state.bounds.left, state.bounds.top),
      erasesEntireLayer: coversEntireLayer,
      isPainting: true,
    );

    if (coversEntireLayer) {
      _collapseWholeLayerEffectHistory();
    }

    update();
  }

  /// Bounds the cost of repeated whole-layer effects.
  ///
  /// Every such effect pins a full-canvas texture in the action stack and is
  /// replayed on each cache rebuild, so only the current and previous
  /// generations are kept. Undo history is cut at the same boundary first:
  /// the oldest surviving generation's record and everything older go, so no
  /// remaining record can pop an action the collapse removed. Trimming before
  /// collapsing keeps the dropped records' textures reachable until the
  /// single disposal pass below.
  void _collapseWholeLayerEffectHistory() {
    final LayerProvider layer = layers.selectedLayer;
    if (layer.fullyErasedActionCount == 0) {
      return;
    }

    undoProvider.trimUndoHistoryThroughBoundary(
      key: layer,
      keepBoundaries: AppLimits.fullLayerEffectUndoHistory,
    );

    final List<ui.Image> orphaned = layer.collapseFullyErasedActions();
    layers.disposeCommittedImagesIfUnreferenced(orphaned);
  }

  /// Renders the effect preview image and updates overlay listeners.
  Future<void> _renderEffectPreview() async {
    final SelectionEffectPreviewState? state = _currentEffectPreviewState();
    if (state == null) {
      return;
    }

    final int request = effectPreviewRequests.begin();
    final ui.Image previewImage = await effectRenderer.buildMaskedImage(state);

    if (!effectPreviewModel.isVisible || !effectPreviewRequests.isCurrent(request)) {
      previewImage.dispose();
      return;
    }

    effectPreviewModel.previewImage?.dispose();
    effectPreviewModel.previewImage = previewImage;
    update();
  }

  /// Drops a visible Apply preview and invalidates its in-flight renders.
  /// Returns whether a preview was discarded; repainting is the caller's job.
  bool _discardEffectPreview() {
    if (!effectPreviewModel.isVisible) {
      return false;
    }
    effectPreviewModel.clear();
    effectPreviewLayer = null;
    effectPreviewRequests.invalidate();
    return true;
  }

  /// Arms [effect] for painting onto the canvas, cancelling any Apply preview.
  void armEffectBrush(SelectionEffect effect) {
    this._discardEffectPreview();
    effectBrushModel.arm(effect);
    updateWithToolOptions();
  }

  /// Disarms the paint effect (e.g. tapping the armed effect again).
  void disarmEffectBrush() {
    effectBrushModel.disarm();
    updateWithToolOptions();
  }

  /// Updates the strength used by painted effect strokes.
  void setEffectBrushStrength(double strength) {
    effectBrushModel.strength = strength;
    repaintToolOptions();
  }

  /// Commits one painted effect stroke: applies [effect] to the brushed region
  /// of the selected layer, masks it to the stroke band (and the active
  /// selection, if any), and overlays the result as one undoable action.
  ///
  /// With a [symmetry], every mirrored copy of the stroke gets its own patch,
  /// each read from the layer as it was before the stroke, so the effect never
  /// applies twice where copies overlap; all patches land as the one undo
  /// entry.
  ///
  /// Cost scales with the brushed region, not the whole canvas, so this avoids
  /// the full-canvas readback stall a layer-wide filter would incur.
  Future<void> commitEffectBrushStroke({
    required SelectionEffect effect,
    required double strength,
    required double size,
    required List<Offset> strokePoints,
    required Rect strokeBounds,
    required double brushSize,
    required Path? clipPath,
    StrokeSymmetry? symmetry,
  }) async {
    if (isSelectedLayerLocked || strokePoints.isEmpty) {
      return;
    }

    final List<UserActionDrawing> patches = <UserActionDrawing>[];
    final List<List<Offset>> copies = symmetry?.pointsForEachCopy(strokePoints) ?? <List<Offset>>[strokePoints];
    for (int index = AppMath.zero; index < copies.length; index++) {
      final ImageAction? patch = await _renderEffectBrushPatch(
        effect: effect,
        strength: strength,
        size: size,
        strokePoints: copies[index],
        strokeBounds: index == AppMath.zero ? strokeBounds : pixelBrushPatchBounds(copies[index], brushSize),
        brushSize: brushSize,
        clipPath: clipPath,
      );
      if (patch != null) {
        patches.add(patch..alphaLocked = layers.selectedLayer.preserveAlpha);
      }
    }
    if (patches.isEmpty) {
      return;
    }

    this._executeLayerAppend(
      name: effect.name,
      targets: <LayerProvider>[layers.selectedLayer],
      buildActions: (_) => List<UserActionDrawing>.of(patches),
    );
    update();
  }

  /// Renders the patch [effect] paints along [strokePoints]: the effect applied
  /// to the brushed region of the selected layer, masked to the stroke band
  /// and [clipPath]. Null when the stroke misses the canvas or the effect is a
  /// no-op at [strength].
  Future<ImageAction?> _renderEffectBrushPatch({
    required SelectionEffect effect,
    required double strength,
    required double size,
    required List<Offset> strokePoints,
    required Rect strokeBounds,
    required double brushSize,
    required Path? clipPath,
  }) async {
    final double radius = resolvePixelBrushRadius(brushSize);
    final Rect? regionRect = inflateClampToCanvas(strokeBounds, radius, layers.size);
    if (regionRect == null) {
      return null;
    }
    final ui.Image layerImage = await layers.captureLayerRegion(layers.selectedLayerIndex, regionRect);
    final ui.Image processed = await effect.apply(layerImage, strength: strength, size: size);
    if (identical(processed, layerImage)) {
      // The effect is a no-op at this strength (e.g. a bipolar effect at its
      // centre): apply() returned the source image untouched, so there is
      // nothing to paint. Dispose the single image and bail — disposing it and
      // then drawing it would crash with "non-genuine Image".
      layerImage.dispose();
      return null;
    }
    layerImage.dispose();

    final Offset regionOrigin = regionRect.topLeft;
    final Path bandPath = _effectBrushBandPath(strokePoints, regionOrigin, radius);

    // Clip the processed region to the brushed band (and the active selection):
    // clipPath on a fillable path is the same masking idiom the Apply flow uses.
    final ui.Image patch = await renderCanvasImage(
      width: regionRect.width.toInt(),
      height: regionRect.height.toInt(),
      draw: (ui.Canvas canvas) {
        canvas.save();
        if (clipPath != null) {
          canvas.clipPath(clipPath.shift(-regionOrigin), doAntiAlias: true);
        }
        canvas.clipPath(bandPath, doAntiAlias: true);
        canvas.drawImage(processed, Offset.zero, ui.Paint());
        canvas.restore();
      },
    );
    processed.dispose();
    return ImageAction.placedAt(image: patch, offset: regionOrigin);
  }

  /// Builds a fillable "capsule chain" path covering the brushed stroke, in
  /// region-local coordinates: a disc of [radius] at every point plus a
  /// [radius]-wide quad between consecutive points. Used to clip a painted
  /// effect to the stroke footprint (a stroked polyline is not a fill region).
  ///
  /// Winding matters: the path is filled with the default non-zero rule, so
  /// every sub-shape must wind the SAME direction or overlaps cancel to a hole.
  /// [Path.addOval] always winds clockwise; the bridging quads must be emitted
  /// in the matching order or the lens where each quad overlaps its end discs
  /// cancels out — carving a gap ring at every joint and breaking a fast /
  /// small-brush stroke (whose sampled points are spaced apart) into a string
  /// of separated beads. So the quad below winds `a-n → b-n → b+n → a+n` to
  /// match the ovals, NOT the geometrically-natural `a+n → b+n → b-n → a-n`.
  Path _effectBrushBandPath(
    List<Offset> strokePoints,
    Offset regionOrigin,
    double radius,
  ) {
    final Path band = Path();
    for (final Offset point in strokePoints) {
      band.addOval(Rect.fromCircle(center: point - regionOrigin, radius: radius));
    }
    for (int i = AppMath.zero; i < strokePoints.length - AppMath.one; i++) {
      final Offset a = strokePoints[i] - regionOrigin;
      final Offset b = strokePoints[i + AppMath.one] - regionOrigin;
      final Offset delta = b - a;
      final double length = delta.distance;
      if (length <= AppMath.zero) {
        continue;
      }
      final Offset normal = Offset(-delta.dy, delta.dx) / length * radius;
      band.addPolygon(<Offset>[a - normal, b - normal, b + normal, a + normal], true);
    }
    return band;
  }
}
