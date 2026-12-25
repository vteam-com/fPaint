// Imports
import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/stale_request_guard.dart';
import 'package:fpaint/helpers/stylus_pressure.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/layer_state_snapshot.dart';
import 'package:fpaint/models/render_helper.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/text_object.dart';
import 'package:fpaint/models/user_action_drawing.dart';

part 'layer_provider_display_cache.dart';
part 'layer_provider_live_preview.dart';
part 'layer_provider_snapshot.dart';
part 'layer_provider_stroke_fold.dart';
part 'layer_provider_transform.dart';

/// Represents a layer in the painting application.
///
/// A layer contains a stack of user actions, such as drawing, erasing, or adding images.
/// Layers can be made visible or invisible, and their opacity can be adjusted.
/// The layer also provides methods for rendering the layer to an image, managing the undo/redo stack,
/// and merging layers.
class LayerProvider extends ChangeNotifier {
  LayerProvider({
    required this._name,
    required Size size,
    required this.onThumbnailChanged,
    this.onDisplayInvalidated,
    this.isThumbnailVisible,
    this.parentGroupName = '',
    this.id = '',
    bool isSelected = false,
    bool isVisible = true,
    bool isLocked = false,
    double opacity = 1.0,
  }) {
    _size = size;
    _isSelected = isSelected;
    _isVisible = isVisible;
    _isLocked = isLocked;
    _opacity = opacity;
  }

  /// Notifies listeners that the layer has been updated.
  void update() {
    notifyListeners();
  }

  //-----------------------------------------------
  // name
  String _name;

  /// Gets the name of the layer.
  String get name => _name;

  /// Sets the name of the layer.
  set name(String value) {
    _name = value;
    notifyListeners();
  }

  /// The parent group name of the layer.
  String parentGroupName;

  /// The ID of the layer.
  String id;

  /// The stack of user actions performed on the layer.
  final List<UserActionDrawing> actionStack = <UserActionDrawing>[];

  /// The stack of user actions that have been undone.
  final List<UserActionDrawing> redoStack = <UserActionDrawing>[];

  bool _isSelected = false;

  /// Gets whether the layer is selected.
  bool get isSelected => _isSelected;

  /// Sets whether the layer is selected.
  set isSelected(bool value) {
    if (_isSelected == value) {
      return;
    }
    _isSelected = value;
    notifyListeners();
  }

  ///---------------------------------------
  // Edit lock
  bool _isLocked = false;

  /// Gets whether the layer is locked against direct edits.
  bool get isLocked => _isLocked;

  /// Sets whether the layer is locked against direct edits.
  set isLocked(bool value) {
    _isLocked = value;
    notifyListeners();
  }

  /// Whether to preserve the alpha channel when rendering the layer.
  bool preserveAlpha = true;

  /// The background color of the layer.
  Color? backgroundColor;

  /// The blend mode to use when rendering the layer.
  ui.BlendMode blendMode = ui.BlendMode.srcOver;

  ///-------------------------------------------
  /// Modified state

  /// Whether the layer has been modified.
  bool hasChanged = false;

  /// Whether the user is currently drawing on the layer.
  bool isUserDrawing = false;

  /// A debouncer to prevent excessive thumbnail updates.
  final Debouncer _debounceTimer = Debouncer(AppDefaults.thumbnailDebounceDuration);

  /// A callback function that is called when the thumbnail image changes.
  final void Function() onThumbnailChanged;

  /// Called when the layer's on-screen projection is dropped because its
  /// content changed. The canvas sits behind its own repaint boundary and
  /// repaints only on an explicit signal, so without this an edit that only
  /// notifies the app shell (e.g. a painted effect) stays invisible until the
  /// next unrelated canvas repaint.
  final void Function()? onDisplayInvalidated;

  /// Whether the layers panel is on screen. When it is not, thumbnail rebuilds
  /// are deferred (see [thumbnailNeedsRebuild]) instead of run. Null means
  /// always visible.
  final bool Function()? isThumbnailVisible;

  /// Set when a thumbnail rebuild was skipped because the panel was hidden.
  bool thumbnailNeedsRebuild = false;
  //---------------------------------------------
  // Size
  Size _size = const Size(0, 0);

  /// Gets the size of the layer.
  Size get size => _size;

  /// Sets the size of the layer.
  set size(Size value) {
    _size = value;
    clearCache();
  }

  /// The list of top colors used in the layer.
  List<ColorUsage> topColorsUsed = <ColorUsage>[];

  /// Incremented per `_cacheTopColorsUsed` run so a slower, superseded
  /// analysis never overwrites the result of a newer thumbnail.
  int _topColorsGeneration = 0;

  ///---------------------------------------
  // Visibility
  //
  bool _isVisible = true;

  /// Gets whether the layer is visible.
  bool get isVisible => _isVisible;

  /// Sets whether the layer is visible.
  set isVisible(bool value) {
    // Visibility is a compositing flag, not content: the painter already skips
    // hidden layers and the caches hold this layer's own pixels, which a
    // hide/show does not change. Going through clearCache here cost a
    // full-canvas thumbnail re-render *and* dropped the display projection, so
    // the next paint replayed the whole action stack at full resolution —
    // seconds of stall on a large canvas before the eye icon could repaint.
    if (_isVisible == value) {
      return;
    }
    _isVisible = value;
    // The layers panel rebuilds each row from a ListenableBuilder on the layer
    // itself, so the eye icon only repaints when *this* notifier fires.
    // clearCache used to do it as a side effect of its debounced thumbnail
    // rebuild, which is why the icon lagged by seconds instead of never.
    notifyListeners();
  }

  ///---------------------------------------
  // Opacity
  //
  double _opacity = 1; // 0.0 to 1.0=100%

  /// Gets the opacity of the layer.
  double get opacity => _opacity;

  /// Sets the opacity of the layer.
  set opacity(double value) {
    // Guard against no-op writes: the pixel-brush commit re-assigns the layer's
    // original (unchanged) opacity every stroke, and an unconditional clearCache
    // here would null the incrementally-composited cache and schedule a
    // full-canvas thumbnail rebuild on every commit.
    if (_opacity == value) {
      return;
    }
    _opacity = value;
    // Opacity is applied at composite time ([compositePaint]); every cache holds
    // raw content and stays valid. Only the thumbnail shows the opacity, so
    // refresh it from the small projection instead of dropping the caches (which
    // forced a full-canvas replay per slider tick on large canvases).
    if (hasDisplayCache) {
      refreshThumbnailFromDisplayCache();
    } else {
      clearCache();
    }
  }

  /// Gets the number of actions in the action stack.
  int get count => actionStack.length;

  /// Gets whether the action stack is empty.
  bool get isEmpty => actionStack.isEmpty;

  /// Offsets all actions in the layer by the given offset.
  void offset(Offset offset) {
    for (int index = 0; index < actionStack.length; index++) {
      final UserActionDrawing action = actionStack[index];
      for (int i = 0; i < action.positions.length; i++) {
        action.positions[i] = action.positions[i].translate(
          offset.dx,
          offset.dy,
        );
      }
      if (action is StrokeAction) {
        action.mapSymmetry(Matrix4.translationValues(offset.dx, offset.dy, 0));
      }

      if (action.textObject != null) {
        action.textObject!.position = action.textObject!.position.translate(
          offset.dx,
          offset.dy,
        );
      }

      // Geometry lives on the concrete variant, so shifted paths are applied
      // through copyWith rather than mutated in place.
      final ui.Path? shiftedPath = action.path?.shift(offset);
      final ui.Path? shiftedClipPath = action.clipPath?.shift(offset);
      if (shiftedPath != null || shiftedClipPath != null) {
        actionStack[index] = action.copyWith(
          path: shiftedPath,
          clipPath: shiftedClipPath,
        );
      }
    }
    clearCache();
  }

  /// Scales all actions in the layer by the given scale factor.
  void scale(double scale) {
    for (final UserActionDrawing action in actionStack) {
      for (int i = 0; i < action.positions.length; i++) {
        action.positions[i] = Offset(
          action.positions[i].dx * scale,
          action.positions[i].dy * scale,
        );
      }
      if (action is StrokeAction) {
        action.mapSymmetry(Matrix4.diagonal3Values(scale, scale, 1));
      }
    }
    clearCache();
  }

  /// Gets the last user action performed on the layer.
  UserActionDrawing? get lastUserAction => actionStack.isEmpty ? null : actionStack.last;

  /// Appends a drawing action to the action stack.
  void appendDrawingAction(UserActionDrawing userAction) {
    actionStack.add(userAction);
    hasChanged = true;
    clearCache();
  }

  /// Appends [userAction] without invalidating the render cache.
  ///
  /// For callers that keep the cache valid themselves — the pixel-brush commit
  /// composites its patch straight into [_cachedImage] (see
  /// [composePixelBrushLayerCache]/[installPixelBrushLayerCache]) rather than
  /// paying [clearCache]'s full-stack replay + thumbnail rebuild.
  void appendDrawingActionRetainingCache(UserActionDrawing userAction) {
    actionStack.add(userAction);
    hasChanged = true;
  }

  /// Inserts [userAction] at [index] in the action stack (used to restore an
  /// action removed from the middle of the stack).
  void insertDrawingAction(int index, UserActionDrawing userAction) {
    actionStack.insert(index, userAction);
    hasChanged = true;
    clearCache();
  }

  /// Removes the action at [index] from the action stack.
  void removeDrawingActionAt(int index) {
    actionStack.removeAt(index);
    hasChanged = true;
    clearCache();
  }

  /// Adds an image to the layer.
  UserActionDrawing addImage({
    required ui.Image imageToAdd,
    ui.Offset offset = Offset.zero,
    ActionType tool = ActionType.image,
  }) {
    final UserActionDrawing newAction = ImageAction.placedAt(
      action: tool,
      offset: offset,
      image: imageToAdd,
    );

    this.appendDrawingAction(newAction);

    return newAction;
  }

  /// Appends a position to the last action, with its stylus [pressure] when
  /// that action records pressure (aligned by [alignPressureSamples]).
  void lastActionAppendPosition({required Offset position, double? pressure}) {
    final UserActionDrawing last = actionStack.last;
    last.positions.add(position);
    if (last is StrokeAction) {
      alignPressureSamples(last.pressures, last.positions.length, pressure);
    }
  }

  /// On pen lift, tapers the tip of the last action when it is a pressure
  /// Brush stroke that was fading out (see [taperPressureTip]). The caller
  /// clears the cache afterwards, so the committed render shows the fine tip.
  void taperLastPressureStrokeTip() {
    if (actionStack.isEmpty) {
      return;
    }
    final UserActionDrawing last = actionStack.last;
    if (last is StrokeAction && last.action == ActionType.brush) {
      final List<double>? pressures = last.pressures;
      if (pressures != null) {
        taperPressureTip(pressures);
      }
    }
  }

  /// Undoes the last action performed on the layer.
  void undo() {
    if (actionStack.isNotEmpty) {
      redoStack.add(actionStack.removeLast());
      hasChanged = true;
      clearCache();
    }
  }

  /// Redoes the last action that was undone.
  void redo() {
    if (redoStack.isNotEmpty) {
      actionStack.add(this.redoStack.removeLast());
      hasChanged = true;
      clearCache();
    }
  }

  //------------------------------------------------------
  // Live pixel-brush preview
  //
  // During a smudge/blur stroke the layer bypasses the action stack and renders
  // from a pre-captured baseline + an incrementally updated patch instead.
  // This avoids clearCache(), action-stack manipulation, and full action replay
  // on every pointer-move event.
  //
  // [clearLivePixelBrushPreview] (in the `LayerLivePreview` extension,
  // layer_provider_live_preview.dart) releases the baseline and patch images and
  // returns [renderLayer] to its normal path.
  ui.Image? _livePreviewBaseline;
  ui.Image? _livePreviewPatchImage;
  ui.Rect? _livePreviewPatchBounds;

  //------------------------------------------------------
  // Freehand-stroke preview (brush / pencil / eraser)
  //
  // During a freehand stroke the layer composites a baseline captured once at
  // stroke start (all committed actions) plus only the in-progress action(s),
  // instead of replaying the whole action stack on every pointer-move frame.
  // This keeps committed history out of the per-frame live preview.
  ui.Image? _strokeBaseline;
  ui.Image? _strokeBaselineDisplay;
  ui.Picture? _strokeBaselinePicture;
  int _strokeBaselineActionCount = 0;

  // Fold cursor for the in-progress stroke: tracks how much of the live stroke
  // has already been baked into [_strokeBaselineDisplay] (see the
  // `LayerStrokeFold` extension). Each frame only the segments past this cursor
  // are composited in, so per-frame cost stays O(threshold) instead of
  // replaying the whole growing stroke (O(stroke) per frame -> O(stroke^2) over
  // a long drag). [_strokeFoldedActionIndex] is the action currently being
  // folded; [_strokeFoldedPointCount] is how many of its points are baked.
  int _strokeFoldedActionIndex = 0;
  int _strokeFoldedPointCount = 0;

  /// Guards against overlapping mid-stroke folds.
  bool _liveStrokeFoldInFlight = false;

  /// Invalidated when the in-progress stroke is rewritten (QuickShape), so a
  /// mid-stroke fold still rendering the old points is discarded.
  final StaleRequestGuard _liveStrokeFolds = StaleRequestGuard();

  /// The display baseline captured at stroke start, kept while mid-stroke folds
  /// replace [_strokeBaselineDisplay] so the pen-up fold renders the whole
  /// stroke once, exactly, without any mid-stroke fold seams.
  ui.Image? _strokeBaselineDisplayOrigin;

  // Finished-stroke fold in flight (see the `LayerStrokeFold` extension,
  // layer_provider_stroke_fold.dart): the action stack it covers, or null when
  // no fold is pending.
  ({int actionCount, UserActionDrawing lastAction})? _strokeFold;

  //------------------------------------------------------
  // Thumbnail image
  //
  ui.Image? _cachedImage;

  /// Invalidated on every install into [_cachedImage] (an edit installs none),
  /// so a full-res render that started before an edit is discarded.
  final StaleRequestGuard _fullResRenders = StaleRequestGuard();

  /// The cached thumbnail image of the layer.
  ui.Image? _cachedThumbnailImage;

  /// Gets the cached full-resolution image of the layer.
  ui.Image? get cachedImage => _cachedImage;

  /// Gets the thumbnail image of the layer.
  ui.Image? get thumbnailImage => _cachedThumbnailImage;

  //------------------------------------------------------
  // Display-resolution projection cache
  //
  // The on-screen canvas is shown far smaller than its native size (a 62 MP
  // canvas fits a viewport at ~15%). Sampling the full-res [_cachedImage] every
  // frame — and rebuilding it per edit — is the dominant cost on large canvases.
  // [_displayCache] is a downscaled copy of this layer's committed content at
  // roughly the on-screen resolution; the live painter draws it (a small blit)
  // instead of the full-res cache. Full resolution is materialized only on
  // demand (export/transform/sampling) via [renderLayer]/[renderImageWH], which
  // never touch this cache. This is the Flutter analog of Krita's "Instant
  // Preview" / Level-of-Detail projection.
  ui.Image? _displayCache;

  /// The scale [_displayCache] was rendered at (displayCache size / canvas size).
  double _displayCacheScale = 0.0;

  /// Guards against overlapping async rebuilds of [_displayCache]. The display
  /// cache's read/write API lives in the `LayerDisplayCache` extension
  /// (layer_provider_display_cache.dart).
  bool _displayCacheBuilding = false;

  /// Invalidated whenever the display cache is, so a build that was rendering
  /// stale content (an edit landed mid-build) is discarded.
  final StaleRequestGuard _displayCacheBuilds = StaleRequestGuard();

  /// Clears the cached image and refreshes the thumbnail.
  void clearCache() {
    // Free the full-res render cache now — it is only read inside renderLayer,
    // which null-checks it every paint, so dropping it here can't be drawn stale.
    this._installFullResCache(null);
    // A finished stroke is being folded into the display projection, and the
    // stack is exactly what that fold draws: the fold installs the projection
    // and refreshes the thumbnail itself, so skip the full-history replay.
    if (_isStrokeFoldCurrent) {
      return;
    }
    // Anything else invalidates an in-flight fold; drop its baseline now so no
    // frame shows the pre-edit stroke.
    if (_strokeFold != null) {
      clearStrokePreview();
    }
    // The live-display projection is derived from the same content, so a general
    // edit invalidates it too; the painter rebuilds it on the next frame. (The
    // pixel-brush commit does NOT go through clearCache — it updates the display
    // cache incrementally instead.)
    invalidateDisplayCache();
    // Do NOT dispose _cachedThumbnailImage here. The layers panel holds it in a
    // live ImagePainter, and clearCache only *schedules* the rebuild (debounced),
    // so freeing it now leaves that painter drawing a released image for the
    // frames until then — the "Canvas.drawImageRect called with non-genuine
    // Image" flood. updateThumbnail disposes the old thumbnail and swaps in the
    // new one in one synchronous step, then notifies, so the panel rebuilds
    // before the old texture is freed.
    _debounceTimer.run(() async {
      await updateThumbnail();
      notifyListeners();
    });
  }

  /// Cancels any pending thumbnail rebuilds.
  void cancelPendingThumbnailRebuild() => _debounceTimer.cancel();

  /// Called when the layer leaves the document (deleted, or its creation
  /// undone): defers a pending thumbnail rebuild, which would otherwise
  /// render images that may be freed once the layer's undo record leaves
  /// history, until [resumeThumbnailRebuild].
  void suspendThumbnailRebuild() => _debounceTimer.suspend();

  /// Called when the layer rejoins the document (redo, undo of a delete):
  /// reschedules a rebuild that [suspendThumbnailRebuild] deferred.
  void resumeThumbnailRebuild() => _debounceTimer.resume();

  @override
  void dispose() {
    // Cancel the pending thumbnail-rebuild debounce so no timer outlives this
    // layer (e.g. a headless render that never mounts a UI to consume it).
    cancelPendingThumbnailRebuild();
    this._installFullResCache(null);
    _cachedThumbnailImage?.dispose();
    _cachedThumbnailImage = null;
    _disposeStrokeBaselines();
    super.dispose();
  }

  /// Captures the current committed composite as the baseline for a freehand
  /// stroke (brush/pencil/eraser).
  ///
  /// Call once at stroke start, *before* the active action is appended. During
  /// the stroke [renderLayer] then draws this baseline plus only the in-progress
  /// action(s), avoiding a full action-stack replay on every pointer-move frame.
  /// The baseline is full-opacity content (it mirrors [_renderActionStack], not
  /// [renderLayer]) because the layer opacity/blend is applied by the group
  /// `saveLayer` when the baseline is composited.
  void beginStrokePreview() {
    _disposeStrokeBaselines();
    _strokeFold = null;

    _strokeBaselineActionCount = actionStack.length;
    _strokeFoldedActionIndex = _strokeBaselineActionCount;
    _strokeFoldedPointCount = 0;

    // Prefer the small on-screen projection, else the committed raster. Taking
    // ownership keeps appendDrawingAction/clearCache from disposing it
    // immediately afterwards.
    final ui.Image? display = this._takeDisplayCache();
    if (display != null) {
      _strokeBaselineDisplay = display;
      _strokeBaselineDisplayOrigin = display;
      return;
    }
    _strokeBaseline = this._takeFullResCache();
    if (_strokeBaseline != null) {
      return;
    }

    // Recording the committed actions avoids allocating and rasterizing a
    // full-canvas texture on pointer-down. The raster thread replays this
    // picture behind the small active tail until the stroke is committed.
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    _renderActionStack(canvas);
    _strokeBaselinePicture = recorder.endRecording();
  }

  /// Releases every freehand-stroke baseline form (full-res raster, display
  /// projection, recorded picture) this layer owns.
  void _disposeStrokeBaselines() {
    _strokeBaseline?.dispose();
    _strokeBaseline = null;
    if (!identical(_strokeBaselineDisplayOrigin, _strokeBaselineDisplay)) {
      _strokeBaselineDisplayOrigin?.dispose();
    }
    _strokeBaselineDisplayOrigin = null;
    _strokeBaselineDisplay?.dispose();
    _strokeBaselineDisplay = null;
    _strokeBaselinePicture?.dispose();
    _strokeBaselinePicture = null;
  }

  /// Clears the freehand-stroke baseline, returning [renderLayer] to its normal
  /// path. Call at stroke end (when `isUserDrawing` becomes false).
  ///
  /// Note: [clearCache] deliberately does *not* touch the baseline, because it
  /// fires at stroke start (via [appendDrawingAction]) right after the baseline
  /// is captured.
  void clearStrokePreview() {
    _disposeStrokeBaselines();
    _strokeFold = null;
    _strokeBaselineActionCount = 0;
    _strokeFoldedActionIndex = 0;
    _strokeFoldedPointCount = 0;
  }

  /// Converts the layer to an image for storage.
  ui.Image toImageForStorage(Size size) {
    return renderImageWH(size.width.toInt(), size.height.toInt());
  }

  /// Renders the layer to an image with the given width and height.
  ui.Image renderImageWH(int width, int height) {
    final Rect bounds = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
    return renderCanvasImageSync(
      width: width,
      height: height,
      draw: (ui.Canvas canvas) => renderLayer(canvas, compositeBounds: bounds),
    );
  }

  /// Applies an action to the canvas, clipping it if necessary.
  void applyAction(
    Canvas canvas,
    ui.Path? clipPath,
    void Function(Canvas) actionFunction,
  ) {
    if (clipPath != null) {
      canvas.save();
      // Apply the clip path to restrict rendering to this area
      canvas.clipPath(clipPath, doAntiAlias: true);
    }

    actionFunction(canvas);

    if (clipPath != null) {
      canvas.restore();
    }
  }

  /// Renders the layer to the given canvas.
  ///
  /// Orchestrates the three rendering paths: a fast live-preview composite, the
  /// cached raster, or a full replay of the action stack. The per-action drawing
  /// lives in [_renderAction] so this method stays a thin dispatcher.
  void renderLayer(
    Canvas canvas, {
    Rect? compositeBounds,
  }) {
    final Paint layerPaint = compositePaint();

    // Fast path: when the layer is just its cached raster (not mid-stroke, no
    // live preview), draw it directly with opacity/blend baked into the paint.
    // This avoids an offscreen `saveLayer` per layer every frame — the dominant
    // composite cost with many layers (e.g. an 8-layer document during a
    // smudge/blur stroke repaints all layers each frame).
    if (_livePreviewBaseline == null && _cachedImage != null && !isUserDrawing) {
      canvas.drawImage(_cachedImage!, Offset.zero, layerPaint);
      return;
    }

    // Past the cached fast path we either replay the action stack or run the
    // live-preview composite directly onto the *shared* canvas. Both can contain
    // destination-clearing blends (a committed `cut`/eraser action, or the
    // live-preview region erase), which would punch straight through the layers
    // already drawn beneath this one. A group `saveLayer` is therefore always
    // required here to contain those blends to this layer (it also applies the
    // opacity/blend mode to the composited result).
    //
    // Use the current local clip rather than null bounds. At high zoom the full
    // document can transform to tens of thousands of device pixels; null bounds
    // made Impeller allocate that entire offscreen target even though the outer
    // viewport clips almost all of it. Explicit visible bounds keep the texture
    // viewport-sized and below the GPU's maximum texture dimension.
    final Rect visibleLayerBounds = (compositeBounds ?? canvas.getLocalClipBounds()).intersect(Offset.zero & size);
    if (visibleLayerBounds.isEmpty) {
      return;
    }
    canvas.saveLayer(visibleLayerBounds, layerPaint);
    _renderLayerContents(canvas);
    canvas.restore();
  }

  /// Renders this layer into a viewport-sized target before applying document
  /// pan and zoom. This keeps Impeller's offscreen allocation bounded by the
  /// window even when the document is zoomed far beyond GPU texture limits.
  void renderLayerInViewport(
    Canvas canvas, {
    required Rect viewportBounds,
    required ViewportTransform viewport,
    required Rect visibleCanvasBounds,
  }) {
    canvas.saveLayer(viewportBounds, compositePaint());
    canvas.transform(viewport.matrix.storage);
    canvas.clipRect(visibleCanvasBounds, doAntiAlias: false);
    _renderLayerContents(canvas);
    canvas.restore();
  }

  /// Draws layer-local content without opening an isolation group.
  void _renderLayerContents(Canvas canvas) {
    if (_tryRenderLivePreview(canvas)) {
      return;
    }

    // Fast freehand-stroke path: draw committed content from a frozen cache or
    // recorded picture, then replay only the active stroke. This avoids any
    // synchronous full-canvas rasterization while pointer events are arriving.
    if ((_strokeBaseline != null || _strokeBaselineDisplay != null || _strokeBaselinePicture != null) &&
        isUserDrawing) {
      _renderStrokeBaselineAndTail(canvas);
      return;
    }

    if (_cachedImage != null && isUserDrawing == false) {
      canvas.drawImage(_cachedImage!, Offset.zero, Paint());
    } else {
      _renderActionStack(canvas);
    }
  }

  /// Draws the frozen stroke baseline (whichever form was captured) plus the
  /// strokes not yet folded into it.
  void _renderStrokeBaselineAndTail(Canvas canvas) {
    final ui.Image? baseline = _strokeBaseline;
    final ui.Image? displayBaseline = _strokeBaselineDisplay;
    if (baseline != null) {
      canvas.drawImage(baseline, Offset.zero, Paint());
    } else if (displayBaseline != null) {
      canvas.drawImageRect(
        displayBaseline,
        Rect.fromLTWH(0, 0, displayBaseline.width.toDouble(), displayBaseline.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      canvas.drawPicture(_strokeBaselinePicture!);
    }
    _renderInProgressTail(canvas);
    if (displayBaseline != null && isUserDrawing) {
      _foldLiveStrokeIfTailLarge(displayBaseline);
    }
  }

  /// Fast live-preview path: composites the captured baseline plus the current
  /// patch without replaying the action stack or touching the cache.
  ///
  /// Returns whether the live-preview path handled rendering.
  bool _tryRenderLivePreview(Canvas canvas) {
    final ui.Image? baseline = _livePreviewBaseline;
    if (baseline == null) {
      return false;
    }

    canvas.drawImage(baseline, Offset.zero, Paint());
    final ui.Image? patch = _livePreviewPatchImage;
    final ui.Rect? patchBounds = _livePreviewPatchBounds;
    if (patch != null && patchBounds != null) {
      renderRegionErase(canvas, Path()..addRect(patchBounds));
      canvas.drawImage(patch, patchBounds.topLeft, Paint());
    }
    return true;
  }

  /// Replays the full action stack onto [canvas], first painting the optional
  /// background fill.
  void _renderActionStack(Canvas canvas, {int? actionCount}) {
    if (backgroundColor != null) {
      final Paint bgPaint = Paint();
      bgPaint.color = backgroundColor!;
      canvas.drawRect(
        Rect.fromPoints(const Offset(0, 0), Offset(size.width, size.height)),
        bgPaint,
      );
    }

    final int count = actionCount ?? actionStack.length;
    for (int index = AppMath.zero; index < count; index++) {
      _renderAction(canvas, actionStack[index]);
    }
  }

  /// Renders a single [userAction] onto [canvas] using the matching draw helper.
  ///
  /// Dispatches on the sealed action variant, so each branch reads exactly the
  /// payload its variant guarantees — no nullable re-checks, and the compiler
  /// flags any new variant that is not handled here.
  void _renderAction(Canvas canvas, UserActionDrawing userAction) {
    switch (userAction) {
      case StrokeAction():
        _renderStrokeAction(canvas, userAction, userAction.positions, userAction.pressures);

      case RegionAction():
        applyAction(
          canvas,
          userAction.clipPath,
          (Canvas theCanvasToUse) => renderRegion(
            theCanvasToUse,
            userAction.path,
            userAction.fillColor,
            userAction.gradient,
            userAction.halftoneFill,
            hatchPattern: userAction.hatchPattern,
          ),
        );

      case CutAction():
        renderRegionErase(canvas, userAction.path);

      case ImageAction():
        _renderImageAction(canvas, userAction);

      case TextAction():
        applyAction(
          canvas,
          userAction.clipPath,
          (Canvas theCanvasToUse) => renderText(theCanvasToUse, userAction.textObject),
        );

      case NonRenderingAction():
        // Paint bucket commits as a RegionAction; the selector renders through
        // the selection overlay. Nothing to draw here.
        break;
    }
  }

  /// Renders a [StrokeAction] over [points], which is the whole stroke or the
  /// unrendered tail of one, once per symmetry copy. [pressures] are the
  /// per-point pressures of [points] for a Brush stroke (null for none).
  void _renderStrokeAction(Canvas canvas, StrokeAction action, List<Offset> points, [List<double>? pressures]) {
    final void Function(Canvas)? draw = _strokeDrawer(action, points, pressures);
    if (draw == null) {
      return;
    }
    // The selection clip stays in canvas space: every copy is clipped by it.
    applyAction(canvas, action.clipPath, (Canvas target) => paintWithSymmetry(target, action.symmetry, draw));
  }

  /// The draw call that renders [action] over [points], or null for record
  /// types that are not stroke-rendered (they arrive as their own variants).
  void Function(Canvas)? _strokeDrawer(StrokeAction action, List<Offset> points, List<double>? pressures) {
    final MyBrush brush = action.brush;
    // Shape strokes are always constructed with a fill; falling back to the
    // brush color keeps a malformed action from crashing a whole-stack replay.
    final Color fillColor = action.fillColor ?? brush.color;
    return switch (action.action) {
      ActionType.pencil => (Canvas target) => renderPencilStroke(target, points, brush),
      ActionType.eraser => (Canvas target) => renderPencilEraserStroke(target, points, brush),
      ActionType.brush => (Canvas target) => renderPath(target, points, brush, pressures: pressures),
      ActionType.line => (Canvas target) => renderLine(target, points.first, points.last, brush),
      ActionType.circle => (Canvas target) => renderCircle(target, points.first, points.last, brush, fillColor),
      ActionType.rectangle => (Canvas target) => renderRectangle(target, points.first, points.last, brush, fillColor),
      ActionType.smudge ||
      ActionType.blurBrush ||
      ActionType.fill ||
      ActionType.region ||
      ActionType.cut ||
      ActionType.image ||
      ActionType.text => null,
    };
  }

  /// Draws an [ImageAction]: a stamped image, or a committed smudge/blur patch.
  void _renderImageAction(Canvas canvas, ImageAction userAction) {
    if (userAction.action.isPixelBrush) {
      applyAction(
        canvas,
        userAction.clipPath,
        // Draw the committed patch with BlendMode.src (replace), not srcOver.
        // The patch already holds the final content for its region, so it must
        // REPLACE (including alpha, for smudge that thins transparency) rather
        // than composite. src also keeps edges opaque at any scale: replaying
        // this action under the display cache's fractional canvas.scale, a
        // clear-then-srcOver pair leaves alpha c+(1-c)² < 1 at anti-aliased
        // edges — the transparent ring that showed as a white rectangle around
        // the stroke. src gives c·1+(1-c)·1 = 1, so no seam and no separate cut.
        (Canvas theCanvasToUse) => theCanvasToUse.drawImage(
          userAction.image,
          userAction.positions.first,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..blendMode = ui.BlendMode.src,
        ),
      );
      return;
    }

    renderImage(canvas, userAction.positions.first, userAction.image);
  }
}
