part of 'app_provider.dart';

/// Owns the state of an in-progress pixel-brush (smudge/blur) or paint-mode
/// effect stroke, plus the per-session smudge source cache.
///
/// Follows the [WandSelectionManager] pattern: a plain state owner living on
/// [AppProvider], so the gesture widget only routes pointer events while the
/// stroke lifecycle and the commit pipeline live in the provider layer (see
/// [AppProviderPixelBrush]).
class PixelBrushStrokeSession {
  /// Canvas clip path active when the stroke began (may be null).
  ui.Path? clipPath;

  /// Monotonic token that invalidates a stale one-shot commit render when a
  /// new stroke starts (or this one is cleared) while it is still rasterizing.
  int generation = 0;

  /// Intensity captured when the current stroke started.
  double intensity = AppEffects.defaultIntensity;

  /// Whether the active gesture is a paint-mode effect stroke: it reuses the
  /// pixel-brush gesture capture but commits the armed Adjust effect on
  /// pointer-up instead of a smudge/blur dab.
  bool isEffectBrushStroke = false;

  /// Layer state captured before the stroke so it can be restored on undo.
  ImagePlacementLayerRestoreState? layerRestoreState;

  /// Which pixel-manipulation mode is active for the current stroke.
  PixelBrushMode mode = PixelBrushMode.smudge;

  /// Bounds enclosing the stroke's dab footprints; the committed patch's
  /// preferred bounds.
  ui.Rect? patchBounds;

  /// All accumulated stroke points since the stroke began (canvas space).
  final List<Offset> strokePoints = <Offset>[];

  /// The symmetry copies captured when the stroke began, or null when the
  /// stroke paints once.
  StrokeSymmetry? symmetry;

  // Smudge source cache: CPU pixels of a region of the selected layer, read
  // back once per session (the GPU→CPU readback is the fixed multi-second
  // stall) and kept current by blitting committed strokes back in.
  Uint8List? _sourceBytes;
  int _sourceHeight = 0;
  int _sourceRegionLeft = 0;
  int _sourceRegionTop = 0;
  List<int>? _sourceSignature;
  int _sourceWidth = 0;

  /// Whether a stroke gesture (pixel brush or effect brush) is being tracked.
  bool get isStrokeActive => layerRestoreState != null || isEffectBrushStroke;

  /// The cached source bytes, or null when the cache is cold.
  Uint8List? get sourceBytes => _sourceBytes;

  /// Left edge (canvas space) of the cached source region.
  int get sourceRegionLeft => _sourceRegionLeft;

  /// Top edge (canvas space) of the cached source region.
  int get sourceRegionTop => _sourceRegionTop;

  /// Width in pixels (and row stride) of the cached source region.
  int get sourceWidth => _sourceWidth;

  /// Appends a sampled pointer position to the active stroke, expanding the
  /// patch bounds by the dab footprint. Points closer than the resolved step
  /// spacing are skipped.
  void appendPoint(Offset position, double brushSize) {
    final double spacing = resolvePixelBrushStepSpacing(brushSize);
    if (strokePoints.isNotEmpty && (strokePoints.last - position).distance < spacing) {
      return;
    }
    strokePoints.add(position);

    final ui.Rect pointBounds = _pixelBrushDabBounds(position, brushSize);
    patchBounds = patchBounds == null ? pointBounds : patchBounds!.expandToInclude(pointBounds);
  }

  /// The stroke as painted: the original points and [patchBounds] first, then
  /// each symmetry copy's points and the bounds of their dab footprints.
  /// Empty until the stroke has a point.
  List<({List<Offset> points, ui.Rect bounds})> paintedCopies(double brushSize) {
    final ui.Rect? bounds = patchBounds;
    if (bounds == null || strokePoints.isEmpty) {
      return const <({List<Offset> points, ui.Rect bounds})>[];
    }
    final List<List<Offset>> copies =
        symmetry?.pointsForEachCopy(List<Offset>.of(strokePoints)) ?? <List<Offset>>[List<Offset>.of(strokePoints)];
    return <({List<Offset> points, ui.Rect bounds})>[
      (points: copies.first, bounds: bounds),
      for (final List<Offset> copy in copies.skip(AppMath.one))
        (points: copy, bounds: pixelBrushPatchBounds(copy, brushSize)),
    ];
  }

  /// Clears the in-progress stroke state, invalidating any in-flight commit
  /// render via the generation token. The source cache is kept (see
  /// [clearSourceCache]).
  void clearStroke() {
    generation++;
    strokePoints.clear();
    layerRestoreState = null;
    clipPath = null;
    patchBounds = null;
    symmetry = null;
    isEffectBrushStroke = false;
  }

  /// Frees the smudge source region cache (a large CPU buffer) — on tool
  /// change or teardown.
  void clearSourceCache() {
    _sourceBytes = null;
    _sourceRegionLeft = 0;
    _sourceRegionTop = 0;
    _sourceWidth = 0;
    _sourceHeight = 0;
    _sourceSignature = null;
  }

  /// Whether the cached source region is valid for [signature] and fully
  /// covers the crop rectangle.
  bool isSourceCacheValidFor({
    required List<int> signature,
    required int cropLeft,
    required int cropTop,
    required int cropRight,
    required int cropBottom,
  }) {
    return _sourceBytes != null &&
        listEquals(_sourceSignature, signature) &&
        cropLeft >= _sourceRegionLeft &&
        cropTop >= _sourceRegionTop &&
        cropRight <= _sourceRegionLeft + _sourceWidth &&
        cropBottom <= _sourceRegionTop + _sourceHeight;
  }

  /// Stores freshly read-back source [bytes] covering the given region.
  void storeSourceCache({
    required Uint8List bytes,
    required int regionLeft,
    required int regionTop,
    required int regionWidth,
    required int regionHeight,
  }) {
    _sourceBytes = bytes;
    _sourceRegionLeft = regionLeft;
    _sourceRegionTop = regionTop;
    _sourceWidth = regionWidth;
    _sourceHeight = regionHeight;
  }

  /// Whether the cached source bytes were recorded for [signature].
  bool matchesSourceSignature(List<int> signature) => listEquals(_sourceSignature, signature);

  /// Records the signature the cached source bytes correspond to.
  void setSourceSignature(List<int> signature) {
    _sourceSignature = signature;
  }

  /// Blits a patch's pixels back into the cached source region (destination in
  /// region-local coordinates, stride [sourceWidth]).
  void blitIntoSourceCache({
    required Uint8List region,
    required int regionWidth,
    required int regionHeight,
    required int destLeft,
    required int destTop,
  }) {
    final Uint8List? dest = _sourceBytes;
    if (dest == null) {
      return;
    }
    blitRgbaRect(
      source: region,
      destination: dest,
      imageWidth: _sourceWidth,
      left: destLeft,
      top: destTop,
      width: regionWidth,
      height: regionHeight,
    );
  }
}

/// The bounds of one pixel-brush dab at [position] for [brushSize]: the dab
/// radius plus the brush's sampling padding.
ui.Rect _pixelBrushDabBounds(Offset position, double brushSize) {
  final double padding = resolvePixelBrushPadding(resolvePixelBrushRadius(brushSize)).toDouble();
  return ui.Rect.fromLTRB(
    position.dx - padding,
    position.dy - padding,
    position.dx + padding + AppMath.one.toDouble(),
    position.dy + padding + AppMath.one.toDouble(),
  );
}

/// The bounds enclosing the dab footprints of a pixel-brush stroke through the
/// non-empty [points] at [brushSize].
ui.Rect pixelBrushPatchBounds(List<Offset> points, double brushSize) {
  ui.Rect bounds = _pixelBrushDabBounds(points.first, brushSize);
  for (final Offset point in points.skip(AppMath.one)) {
    bounds = bounds.expandToInclude(_pixelBrushDabBounds(point, brushSize));
  }
  return bounds;
}
