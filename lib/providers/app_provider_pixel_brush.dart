part of 'app_provider.dart';

/// Pixel-brush (smudge/blur) and paint-mode effect stroke lifecycle: start,
/// extend, cancel, and the one-shot commit pipeline. State lives in
/// [PixelBrushStrokeSession] ([AppProvider.pixelBrushSession]); the gesture
/// widget only routes pointer events here — the same shape as
/// [commitEffectBrushStroke], which this extension calls for effect strokes.
extension AppProviderPixelBrush on AppProvider {
  /// Starts tracking a pixel-brush stroke from [position] with the given [mode].
  ///
  /// Lightweight: it captures only the undo restore-state, the clip path, and the
  /// first point, then publishes the gesture marquee. No source readback, worker,
  /// or live rasterization happens during the drag — the whole effect is rendered
  /// once in [commitPixelBrushGesture] on pointer-up. This keeps the drag O(1) at
  /// any canvas size.
  void startPixelBrushStroke(Offset position, PixelBrushMode mode) {
    // A prior stroke whose pointer-up was cancelled or arrived with a mismatched
    // pointer id never ran cancelPixelBrushStroke; reclaim its state first.
    if (pixelBrushSession.layerRestoreState != null) {
      pixelBrushSession.clearStroke();
    }
    pixelBrushSession.generation++;
    pixelBrushSession.mode = mode;
    pixelBrushSession.intensity = brushIntensity;
    pixelBrushSession.layerRestoreState = layers.captureSelectedLayerRestoreState();
    pixelBrushSession.clipPath = selectorModel.copyActiveClipPath();
    pixelBrushSession.patchBounds = null;
    pixelBrushSession.symmetry = activeStrokeSymmetry;
    extendPixelBrushStroke(position);
  }

  /// Starts a paint-mode effect stroke. Reuses the pixel-brush gesture capture
  /// (points, bounds, marquee); the armed Adjust effect is committed on
  /// pointer-up by [commitPixelBrushGesture].
  void startEffectBrushStroke(Offset position) {
    pixelBrushSession.clearStroke();
    pixelBrushSession.isEffectBrushStroke = true;
    pixelBrushSession.clipPath = selectorModel.copyActiveClipPath();
    pixelBrushSession.symmetry = activeStrokeSymmetry;
    extendPixelBrushStroke(position);
  }

  /// Extends the active gesture with [position] and redraws the swept-band
  /// marquee. No live rasterization: the smudge/blur is rendered once on
  /// pointer-up, so the drag stays responsive at any canvas size.
  void extendPixelBrushStroke(Offset position) {
    pixelBrushSession.appendPoint(position, brushSize);
    showPixelBrushGesture(
      points: pixelBrushSession.strokePoints,
      size: brushSize,
      symmetry: pixelBrushSession.symmetry,
    );
  }

  /// Abandons the in-progress gesture, invalidating any in-flight commit render.
  void cancelPixelBrushStroke() {
    pixelBrushSession.clearStroke();
  }

  /// Commits the active gesture: the armed Adjust effect for an effect-brush
  /// stroke, otherwise the smudge/blur one-shot render.
  Future<void> commitPixelBrushGesture() async {
    if (pixelBrushSession.isEffectBrushStroke) {
      await _commitArmedEffectBrushStroke();
    } else {
      await _commitPixelBrushStroke();
    }
  }

  /// Commits the active paint-mode effect stroke through
  /// [commitEffectBrushStroke].
  Future<void> _commitArmedEffectBrushStroke() async {
    final ui.Rect? patchBounds = pixelBrushSession.patchBounds;
    final SelectionEffect? effect = effectBrushModel.effect;
    if (patchBounds == null || effect == null || pixelBrushSession.strokePoints.length < AppMath.one) {
      return;
    }
    await commitEffectBrushStroke(
      effect: effect,
      strength: effectBrushModel.strength,
      size: effectBrushModel.size,
      strokePoints: List<ui.Offset>.of(pixelBrushSession.strokePoints),
      strokeBounds: patchBounds,
      brushSize: brushSize,
      clipPath: pixelBrushSession.clipPath,
      symmetry: pixelBrushSession.symmetry,
    );
  }

  /// Renders the whole smudge/blur stroke in one pass and commits it as an
  /// undoable image action — one patch per symmetry copy, all in that one
  /// undo entry.
  ///
  /// The GPU→CPU readback of the composite backdrop is a fixed multi-second
  /// stall on this renderer, so it is done **once per session, not per stroke**:
  /// the session caches the composite pixels, each stroke crops its region from
  /// that cache (a CPU copy, no readback), and after rendering each copy we
  /// blit the result region back into the cache so it stays current (and the
  /// next copy smears what the previous one left). The cache is re-read only
  /// when [_currentSmudgeSignature] shows the composite changed (another edit,
  /// layer switch, undo) or the stroke's copies reach outside it.
  ///
  /// The in-progress generation is re-checked across each await so a stroke
  /// started mid-render is dropped rather than corrupting layer state.
  Future<void> _commitPixelBrushStroke() async {
    final PixelBrushStrokeSession session = pixelBrushSession;
    final ImagePlacementLayerRestoreState? layerRestoreState = session.layerRestoreState;
    final double strokeBrushSize = brushSize;
    final List<({List<Offset> points, ui.Rect bounds})> copies = session.paintedCopies(strokeBrushSize);
    if (layerRestoreState == null || copies.isEmpty) {
      return;
    }

    final int generation = session.generation;
    final _PixelBrushRender render = (
      generation: generation,
      mode: session.mode,
      intensity: session.intensity,
      brushSize: strokeBrushSize,
      radius: resolvePixelBrushRadius(strokeBrushSize),
      clipPath: session.clipPath,
      canvasSize: layers.size,
      alphaLocked: layers.get(layerRestoreState.layerIndex).preserveAlpha,
    );

    // Region each copy processes: its footprint inflated by one radius (so
    // every source pixel a dab samples is inside it), integer-aligned and
    // clamped. A copy mirrored entirely off the canvas has none.
    final List<({List<Offset> points, ui.Rect bounds, ui.Rect crop})> onCanvas =
        <({List<Offset> points, ui.Rect bounds, ui.Rect crop})>[
          for (final ({List<Offset> points, ui.Rect bounds}) copy in copies)
            if (inflateClampToCanvas(copy.bounds, render.radius, render.canvasSize) case final ui.Rect crop)
              (points: copy.points, bounds: copy.bounds, crop: crop),
        ];
    if (onCanvas.isEmpty) {
      return;
    }
    final ui.Rect cropUnion = onCanvas
        .map((({List<Offset> points, ui.Rect bounds, ui.Rect crop}) copy) => copy.crop)
        .reduce((ui.Rect a, ui.Rect b) => a.expandToInclude(b));
    if (!await _ensurePixelBrushSourceCache(render, cropUnion, layers.selectedLayerIndex)) {
      return;
    }

    final List<PixelBrushLayerPatch> patches = <PixelBrushLayerPatch>[];
    for (final ({List<Offset> points, ui.Rect bounds, ui.Rect crop}) copy in onCanvas) {
      final PixelBrushLayerPatch? patch = await _renderPixelBrushCopy(render, copy.points, copy.bounds, copy.crop);
      if (generation != session.generation) {
        // Earlier copies were already blitted into the source cache; it no
        // longer matches the layer.
        patch?.image.dispose();
        _abandonPixelBrushPatches(patches);
        return;
      }
      if (patch != null) {
        patches.add(patch);
      }
    }
    if (patches.isEmpty) {
      return;
    }

    // Fold each patch into the layer's display-resolution projection (a small,
    // display-res blit) so the commit shows immediately with NO full-canvas GPU
    // work — the fix for the multi-second commit stall. Full resolution is
    // rebuilt lazily on demand (export/sampling) by replaying the appended
    // actions; the live canvas never needs it.
    final LayerProvider targetLayer = layers.get(layerRestoreState.layerIndex);
    for (final PixelBrushLayerPatch patch in patches) {
      await targetLayer.updateDisplayCacheWithPatch(
        patchImage: patch.image,
        patchBounds: patch.bounds,
        alphaLocked: render.alphaLocked,
      );
      if (generation != session.generation) {
        _abandonPixelBrushPatches(patches);
        return;
      }
    }

    _applyCommittedPixelBrushPatches(
      mode: render.mode,
      layerRestoreState: layerRestoreState,
      committedPatches: patches,
      alphaLocked: render.alphaLocked,
    );

    // The source cache was kept current copy by copy; record the post-commit
    // signature so the next nearby stroke is a cache hit.
    session.setSourceSignature(_currentSmudgeSignature());
  }

  /// Drops [patches] rendered for a stroke that will not be committed, and the
  /// source cache their copies were already blitted into.
  void _abandonPixelBrushPatches(List<PixelBrushLayerPatch> patches) {
    for (final PixelBrushLayerPatch patch in patches) {
      patch.image.dispose();
    }
    pixelBrushSession.clearSourceCache();
  }

  /// Makes sure the session's source cache holds the selected layer over
  /// [cropRect], reading back just that region (plus a margin) when it does
  /// not. Returns false when the stroke was superseded meanwhile.
  Future<bool> _ensurePixelBrushSourceCache(_PixelBrushRender render, ui.Rect cropRect, int layerIndex) async {
    final PixelBrushStrokeSession session = pixelBrushSession;
    final bool cacheValid = session.isSourceCacheValidFor(
      signature: _currentSmudgeSignature(),
      cropLeft: cropRect.left.toInt(),
      cropTop: cropRect.top.toInt(),
      cropRight: cropRect.right.toInt(),
      cropBottom: cropRect.bottom.toInt(),
    );
    if (cacheValid) {
      return true;
    }
    // The cache holds only a region of the composite (not the whole 62 MP
    // canvas), so a cold/invalidated cache — or a stroke reaching outside the
    // cached region — reads back just the padded stroke region. The crop is
    // non-empty, so its margin-inflated region is too.
    final ui.Rect regionRect =
        inflateClampToCanvas(
          cropRect,
          AppInteraction.smudgeSourceCacheMargin.roundToDouble(),
          render.canvasSize,
        ) ??
        cropRect;

    // Sample only the SELECTED layer (colour + alpha), not the composite
    // through it. Smudge/blur then affect just this layer — preserving its
    // transparency and not pulling an opaque backdrop's colour into the smear
    // (which baked white over a white background and darkened a region when a
    // sparse layer sat over an opaque one). Standard "sample active layer".
    final ui.Image layerSource = await layers.captureLayerRegion(layerIndex, regionRect);
    if (render.generation != session.generation) {
      layerSource.dispose();
      return false;
    }
    final Uint8List? layerBytes = await extractImagePixels(layerSource, format: ui.ImageByteFormat.rawStraightRgba);
    layerSource.dispose();
    if (layerBytes == null || render.generation != session.generation) {
      return false;
    }
    session.storeSourceCache(
      bytes: layerBytes,
      regionLeft: regionRect.left.toInt(),
      regionTop: regionRect.top.toInt(),
      regionWidth: regionRect.width.toInt(),
      regionHeight: regionRect.height.toInt(),
    );
    return true;
  }

  /// Rasterizes one copy of the stroke through [points] over [cropRect] from
  /// the source cache, blits the result back into the cache, and returns the
  /// patch covering the copy's [footprint]; null when it misses the canvas or
  /// the stroke was superseded.
  Future<PixelBrushLayerPatch?> _renderPixelBrushCopy(
    _PixelBrushRender render,
    List<Offset> points,
    ui.Rect footprint,
    ui.Rect cropRect,
  ) async {
    final PixelBrushStrokeSession session = pixelBrushSession;
    final int cropLeft = cropRect.left.toInt();
    final int cropTop = cropRect.top.toInt();
    final int cropWidth = cropRect.right.toInt() - cropLeft;
    final int cropHeight = cropRect.bottom.toInt() - cropTop;
    final int regionLeft = session.sourceRegionLeft;
    final int regionTop = session.sourceRegionTop;

    // Crop the copy's region out of the cached region bytes (region-local
    // coordinates) and build the region-local clip mask if a selection is active.
    final Uint8List regionBytes = copyRgbaRect(
      pixels: session.sourceBytes!,
      imageWidth: session.sourceWidth,
      left: cropLeft - regionLeft,
      top: cropTop - regionTop,
      width: cropWidth,
      height: cropHeight,
    );
    final Uint8List? originalBytes = render.alphaLocked ? Uint8List.fromList(regionBytes) : null;
    final ui.Path? clipPath = render.clipPath;
    final Uint8List? clipMask = clipPath == null
        ? null
        : await createPixelBrushClipMask(
            width: cropWidth,
            height: cropHeight,
            clipPath: clipPath.shift(Offset(-cropLeft.toDouble(), -cropTop.toDouble())),
          );
    if (render.generation != session.generation) {
      return null;
    }

    // Rasterize the whole copy at full resolution, region-local (isolate).
    final PixelBrushSegmentResult? result = await rasterizePixelBrushSegment(
      livePixels: regionBytes,
      imageWidth: cropWidth,
      imageHeight: cropHeight,
      segmentPoints: <Offset>[
        for (final Offset point in points) Offset(point.dx - cropLeft, point.dy - cropTop),
      ],
      brushSize: render.brushSize,
      intensity: render.intensity,
      mode: render.mode,
      clipMask: clipMask,
      preferSynchronous: false,
    );
    final ui.Rect? footprintRect = inflateClampToCanvas(footprint, AppMath.zero.toDouble(), render.canvasSize);
    if (result == null || footprintRect == null || render.generation != session.generation) {
      return null;
    }
    if (originalBytes != null) {
      restoreAlphaInPlace(result.pixels, originalBytes);
    }

    // Keep the region cache current: the selected layer now equals the
    // smudged region, so blit it back in (region-local coords, CPU, no
    // readback). The next copy then works on top of this one.
    session.blitIntoSourceCache(
      region: result.pixels,
      regionWidth: cropWidth,
      regionHeight: cropHeight,
      destLeft: cropLeft - regionLeft,
      destTop: cropTop - regionTop,
    );

    final Uint8List footprintBytes = copyRgbaRect(
      pixels: result.pixels,
      imageWidth: cropWidth,
      left: footprintRect.left.toInt() - cropLeft,
      top: footprintRect.top.toInt() - cropTop,
      width: footprintRect.width.toInt(),
      height: footprintRect.height.toInt(),
    );
    if (render.alphaLocked) {
      makeVisiblePixelsOpaqueInPlace(footprintBytes);
    }
    final ui.Image patchImage = await _pixelBrushPatchImage(
      render,
      footprintBytes,
      footprintRect.width.toInt(),
      footprintRect.height.toInt(),
    );
    return PixelBrushLayerPatch(bounds: footprintRect, image: patchImage);
  }

  /// Uploads the straight-RGBA [footprintBytes] ([width]×[height]) as the
  /// committed patch image at full resolution (stored in the undoable action
  /// for export).
  ///
  /// A large footprint is downsampled before the CPU→GPU upload and
  /// GPU-upscaled back — smudge/blur are soft enough that the loss is
  /// invisible. The live display is served by the layer's display cache; this
  /// full-res patch is only materialized for on-demand full-res use.
  Future<ui.Image> _pixelBrushPatchImage(
    _PixelBrushRender render,
    Uint8List footprintBytes,
    int width,
    int height,
  ) async {
    final int patchDownsample = (render.radius / AppInteraction.smudgeCommitDownsampleRadiusPerLevel).ceil().clamp(
      AppMath.one,
      AppInteraction.smudgeCommitMaxDownsample,
    );
    // The pipeline works in straight (un-premultiplied) RGBA — the format the
    // source was read back in and the format the CPU step math expects — but
    // [imageFromPixelsDecode] uploads as `ui.PixelFormat.rgba8888`, which is
    // defined as PREMULTIPLIED. Handing it straight bytes makes the engine
    // divide the colour by alpha a second time, blowing every partially
    // transparent pixel toward white (a 50% mid grey arrives as 50% white).
    // That is exactly the feathered rim of every dab, so the stroke came back
    // with a white edge. Convert at the GPU boundary, the last possible moment.
    if (patchDownsample <= AppMath.one) {
      return imageFromPixelsDecode(premultiplyRgbaInPlace(footprintBytes), width, height);
    }
    final int lowWidth = max(AppMath.one, width ~/ patchDownsample);
    final int lowHeight = max(AppMath.one, height ~/ patchDownsample);
    // Downsample in straight space (alpha-weighted internally), then
    // premultiply the small buffer for upload.
    final Uint8List lowBytes = downsampleRgbaBox(footprintBytes, width, height, lowWidth, lowHeight);
    final ui.Image lowImage = await imageFromPixelsDecode(premultiplyRgbaInPlace(lowBytes), lowWidth, lowHeight);
    final ui.Image patchImage = await renderCanvasImage(
      width: width,
      height: height,
      draw: (ui.Canvas canvas) {
        canvas.drawImageRect(
          lowImage,
          ui.Rect.fromLTWH(0, 0, lowWidth.toDouble(), lowHeight.toDouble()),
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
      },
    );
    lowImage.dispose();
    return patchImage;
  }

  /// Runs a history-compaction [splice] without invalidating the smudge source
  /// cache: compaction keeps every pixel, but it changes the action count the
  /// signature tracks, which would make the next stroke re-read the layer from
  /// the GPU (a multi-second stall).
  void _compactKeepingSourceCache(void Function() splice) {
    final bool sourceCacheCurrent = isSmudgeSourceCacheCurrent;
    splice();
    if (sourceCacheCurrent) {
      pixelBrushSession.setSourceSignature(_currentSmudgeSignature());
    }
  }

  /// Whether the cached smudge/blur source still matches the document, so the
  /// next stroke skips the multi-second GPU→CPU readback.
  bool get isSmudgeSourceCacheCurrent => pixelBrushSession.matchesSourceSignature(_currentSmudgeSignature());

  /// A cheap fingerprint of the smudge source: the selected layer alone, which
  /// is all smudge and blur sample. Edits to other layers leave it (and the
  /// cached readback) intact; it is also stable across `clearCache`, so it
  /// holds over a run of smudge strokes.
  int _currentSmudgeSignature() => sampledLayersSignature(layers, allLayers: false);

  /// Commits [committedPatches] (one per symmetry copy) to the layer as one
  /// undoable pixel-brush action and trims the undo history.
  ///
  /// The committed patches have already been folded into the layer's
  /// display-resolution projection by the caller, so `forward` only appends the
  /// undoable actions, drops the (now-stale) full-res cache — rebuilt lazily on
  /// demand — and refreshes the thumbnail cheaply. No full-canvas GPU work.
  void _applyCommittedPixelBrushPatches({
    required PixelBrushMode mode,
    required ImagePlacementLayerRestoreState layerRestoreState,
    required List<PixelBrushLayerPatch> committedPatches,
    required bool alphaLocked,
  }) {
    // Textures this record can resurrect: the committed patch plus every image
    // its restore-state snapshots reintroduce on undo/redo. Listing them lets
    // the LayersProvider coordinator free them only once the record is dropped
    // (trim/compaction) and nothing else references them — fixing the per-stroke
    // full-canvas texture leak without risking a use-after-free.
    undoProvider.executeAction(
      name: mode.name,
      kind: UndoRecordKind.pixelBrushStroke,
      retainedImages: <ui.Image>[
        for (final PixelBrushLayerPatch patch in committedPatches) patch.image,
        ...layerRestoreState.layerState.images,
      ],
      forward: () {
        final LayerProvider targetLayer = layers.get(layerRestoreState.layerIndex);
        layers.selectedLayerIndex = layerRestoreState.layerIndex;
        targetLayer.clearLivePixelBrushPreview();
        // Append without clearing caches (that would schedule a full-canvas
        // thumbnail rebuild); the display projection already reflects these
        // patches.
        applyPixelBrushPatchToLayer(
          restoreState: layerRestoreState,
          targetLayer: targetLayer,
          patch: committedPatches.first,
          mirroredPatches: committedPatches.sublist(AppMath.one),
          mode: mode,
          retainCache: true,
          alphaLocked: alphaLocked,
        );
        // Full-res is now stale but the live display isn't served from it; drop
        // it so any on-demand full-res consumer replays the appended action.
        targetLayer.invalidateFullResCache();
        targetLayer.refreshThumbnailFromDisplayCache();
        unawaited(
          compactPixelBrushLayerHistory(
            targetLayer: targetLayer,
            maxGestureCount: AppInteraction.pixelBrushMaxUndoGestures,
            applyCompaction: _compactKeepingSourceCache,
          ),
        );
        // The canvas painter listens to the layers, not this provider: without
        // an explicit repaint it keeps showing the pre-stroke live preview until
        // some unrelated layer notification (the thumbnail debounce, seconds
        // later).
        layers.repaintCanvas();
        update();
      },
      backward: () {
        final LayerProvider targetLayer = layers.get(layerRestoreState.layerIndex);
        layers.selectedLayerIndex = layerRestoreState.layerIndex;
        targetLayer.restoreFromSnapshot(layerRestoreState.layerState);
        layers.repaintCanvas();
        update();
      },
    );

    undoProvider.trimUndoHistoryWhere(
      predicate: (RecordAction action) => action.kind == UndoRecordKind.pixelBrushStroke,
      maxKeep: AppInteraction.pixelBrushMaxUndoGestures,
    );
  }
}

/// What every copy of one smudge/blur stroke is rendered with, captured when
/// the commit starts.
typedef _PixelBrushRender = ({
  int generation,
  PixelBrushMode mode,
  double intensity,
  double brushSize,
  double radius,
  ui.Path? clipPath,
  ui.Size canvasSize,
  bool alphaLocked,
});
