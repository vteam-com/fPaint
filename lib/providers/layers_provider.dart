// Imports
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/canvas_resize.dart';
import 'package:fpaint/models/image_placement_layer_restore_state.dart';
import 'package:fpaint/models/layer_state_snapshot.dart';
import 'package:fpaint/models/undo_record_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/layer_clip_group.dart';
import 'package:fpaint/providers/layer_provider.dart';
import 'package:fpaint/providers/recent_colors.dart';
import 'package:fpaint/providers/stroke_composite_controller.dart';
import 'package:fpaint/providers/top_colors_analyzer.dart';
import 'package:fpaint/providers/undo_provider.dart';
import 'package:logging/logging.dart';

// Exports
export 'package:fpaint/providers/layer_provider.dart';

part 'layers_provider_canvas_geometry.dart';
part 'layers_provider_document.dart';
part 'layers_provider_hit_test.dart';
part 'layers_provider_image_resize.dart';
part 'layers_provider_layer_commands.dart';
part 'layers_provider_raster_replacement.dart';

final Logger _log = Logger(logNameLayersProvider);

/// What one pick-from-canvas resolves at a pixel: the visible layer that owns
/// it (null when none does) and the composited color the artist sees there
/// (null when it cannot be read).
typedef LayerPixelPick = ({LayerProvider? owningLayer, Color? color});

/// Reads the RGBA pixel starting at byte [pixelIndex] of [rgba] as a [Color].
Color _colorAtPixelIndex(ByteData rgba, int pixelIndex) {
  return Color.fromARGB(
    rgba.getUint8(pixelIndex + AppMath.triple),
    rgba.getUint8(pixelIndex),
    rgba.getUint8(pixelIndex + 1),
    rgba.getUint8(pixelIndex + AppMath.pair),
  );
}

/// Manages a collection of [LayerProvider] objects, providing methods to interact with and manipulate the layers.
///
/// The [LayersProvider] class is responsible for maintaining the list of layers, providing methods to add, remove, and
/// access individual layers. It also includes utility methods for performing common operations on the layers,
/// such as clearing the layer list, checking for changes, and managing the visibility of layers.
///
/// The class also provides methods for performing transformations on the layers, such as offsetting and scaling
/// the layers, as well as a method to get the top color usage across all layers.
class LayersProvider extends ChangeNotifier {
  LayersProvider({UndoProvider? undoProvider}) : _undoProvider = undoProvider ?? UndoProvider() {
    // Own the disposal of committed GPU textures that undo records would
    // otherwise strand once they leave history (pixel-brush patches, merge
    // flattens). The reachability check keeps any still-restorable image alive.
    _undoProvider.onRecordsDropped = _disposeDroppedRecordImages;
    addWhiteBackgroundLayer();
    _setSelectedLayerIndex(index: 0, notify: false);
    clearHasChanged();
  }
  final UndoProvider _undoProvider;

  /// The undo history this document records into; editors working on the
  /// document share it so there is exactly one undo stack.
  UndoProvider get undoProvider => _undoProvider;
  final ChangeNotifier _canvasRepaintNotifier = ChangeNotifier();
  final ChangeNotifier _layerListStructureNotifier = ChangeNotifier();
  final ChangeNotifier _topColorsNotifier = ChangeNotifier();
  final Map<LayerProvider, double> _deferredDisplayCacheScales = <LayerProvider, double>{};
  bool _displayCacheRebuildsSuspended = false;

  /// Flattened above/below layers for the stroke in progress (see
  /// [StrokeCompositeController]); resolved by the canvas painter every frame.
  late final StrokeCompositeController strokeComposite = StrokeCompositeController(onReady: repaintCanvas);

  /// Whether a live pan or pinch should prioritize frame rate over sampling quality.
  bool get isInteractiveViewportChange => _displayCacheRebuildsSuspended;

  /// Stable repaint signal for the canvas painter, merged once to avoid repeated `Listenable.merge` subscriptions.
  late final Listenable canvasPainterRepaint = Listenable.merge(<Listenable>[
    this,
    _canvasRepaintNotifier,
  ]);

  /// Lightweight signal used when the layer-list structure changes.
  Listenable get layerListStructureListenable => _layerListStructureNotifier;

  /// Lightweight signal used when top-colors data or its refresh token changes.
  Listenable get topColorsListenable => _topColorsNotifier;

  /// Retrieves the [LayersProvider] instance from the given [BuildContext].
  ///
  /// The [listen] parameter determines whether the widget should rebuild when the
  /// [LayersProvider]'s state changes.
  static LayersProvider of(
    BuildContext context, {
    bool listen = false,
  }) => InheritedControllerScope.of<LayersProvider>(context, listen: listen);

  /// Returns the [LayersProvider] when one is in the tree, otherwise null.
  ///
  /// Lets chrome that merely reflects document state render outside a full
  /// editor scope instead of asserting.
  static LayersProvider? maybeOf(
    BuildContext context, {
    bool listen = false,
  }) => InheritedControllerScope.maybeOf<LayersProvider>(context, listen: listen);

  @override
  void dispose() {
    if (identical(_undoProvider.onRecordsDropped, _disposeDroppedRecordImages)) {
      _undoProvider.onRecordsDropped = null;
    }
    strokeComposite.release();
    _canvasRepaintNotifier.dispose();
    _layerListStructureNotifier.dispose();
    _topColorsNotifier.dispose();
    recentColors.dispose();
    // Dispose each layer so its debounce timer and cached textures are released.
    for (final LayerProvider layer in _list) {
      layer.dispose();
    }
    super.dispose();
  }

  /// Disposes the GPU textures retained by [dropped] undo records that no longer
  /// appear anywhere in the live document. Invoked by [UndoProvider] when records
  /// are trimmed, redo-cleared, or fully cleared.
  void _disposeDroppedRecordImages(List<RecordAction> dropped) {
    disposeCommittedImagesIfUnreferenced(
      dropped.expand((RecordAction record) => record.retainedImages),
    );
  }

  /// Disposes each candidate GPU texture that is not referenced by any layer's
  /// action/redo stack and is not resurrectable by any surviving undo/redo record.
  ///
  /// This is the single authority for freeing committed pixel-brush/merge/transform
  /// textures: the reachability check guarantees a still-restorable image is never
  /// disposed (no use-after-free), while orphaned textures are reclaimed promptly.
  void disposeCommittedImagesIfUnreferenced(Iterable<ui.Image> candidates) {
    final Set<ui.Image> unique = candidates.toSet();
    if (unique.isEmpty) {
      return;
    }
    final Set<ui.Image> live = _collectLiveCommittedImages();
    for (final ui.Image image in unique) {
      if (!live.contains(image)) {
        image.dispose();
      }
    }
  }

  /// Builds the set of committed GPU textures still reachable from the document:
  /// every layer's action and redo stacks plus every undo/redo record's retained
  /// images. Identity-based (`ui.Image` does not override `==`).
  Set<ui.Image> _collectLiveCommittedImages() {
    final Set<ui.Image> live = <ui.Image>{};
    for (final LayerProvider layer in _list) {
      for (final UserActionDrawing action in layer.actionStack) {
        final ui.Image? image = action.image;
        if (image != null) {
          live.add(image);
        }
      }
      for (final UserActionDrawing action in layer.redoStack) {
        final ui.Image? image = action.image;
        if (image != null) {
          live.add(image);
        }
      }
    }
    live.addAll(_undoProvider.liveRetainedImages);
    return live;
  }

  void _notifyLayerListStructureChanged() {
    _layerListStructureNotifier.notifyListeners();
  }

  void _notifyTopColorsChanged() {
    _topColorsNotifier.notifyListeners();
  }

  void _syncLayerIds() {
    for (int i = 0; i < length; i++) {
      get(i).id = (length - i).toString();
    }
  }

  /// Notifies listeners that the layers have been updated.
  void update() {
    _markTopColorsDirty();
    repaintCanvas();
    notifyListeners();
  }

  /// Repaints the canvas without notifying higher-level UI listeners.
  void repaintCanvas() {
    _canvasRepaintNotifier.notifyListeners();
  }

  int _topColorsRefreshRevision = 1;

  /// Tracks canvas changes that require recomputing the cached top colors.
  int get topColorsRefreshRevision => _topColorsRefreshRevision;

  void _markTopColorsDirty() {
    _topColorsRefreshRevision++;
    _notifyTopColorsChanged();
  }

  Size _size = const Size(AppLayout.canvasDefaultWidth, AppLayout.canvasDefaultHeight);

  /// Gets the size of the canvas.
  Size get size => _size;

  /// Sets the size of the canvas.
  set size(Size size) {
    _size = size;
    _list.forEach((LayerProvider layer) => layer.size = size);
    notifyListeners(); // Add this line
  }

  ///-------------------------------------------
  /// Default canvas size

  /// Gets the width of the canvas.
  double get width => this.size.width;

  /// Gets the height of the canvas.
  double get height => this.size.height;

  ///-------------------------------------------
  /// canvasResizeLockAspectRatio
  bool _resizeLockAspectRatio = true;

  /// Gets whether the canvas resize lock aspect ratio is enabled.
  bool get canvasResizeLockAspectRatio => _resizeLockAspectRatio;

  /// Sets whether the canvas resize lock aspect ratio is enabled.
  set canvasResizeLockAspectRatio(bool value) {
    _resizeLockAspectRatio = value;
    notifyListeners();
  }

  ///-------------------------------------------
  /// Scale
  /// Sets the scale of the canvas.
  ///
  /// The scale value is clamped between 10% and 400% to ensure a valid range.
  /// Viewport owners notify after updating scale and offset together, avoiding
  /// an intermediate canvas repaint with stale transform state.
  double _scale = 1;

  /// Gets the scale of the canvas.
  double get scale => _scale;

  /// Sets the scale of the canvas.
  set scale(double value) {
    final double clamped = value.clamp(AppInteraction.minCanvasScale, AppInteraction.maxCanvasScale);
    if (_scale != clamped) {
      _scale = clamped;
    }
  }

  ///-------------------------------------------
  /// Rotation
  /// The viewport rotation in radians, clockwise-positive.
  ///
  /// A pure *view* property, exactly like [scale]: it turns the canvas under the
  /// user's hand so an awkward stroke becomes comfortable. No pixel is altered
  /// and nothing enters the undo stack, which is what separates it from
  /// [LayersProviderCanvasGeometry.rotateCanvas90Clockwise].
  double _rotation = 0;

  /// Gets the viewport rotation in radians.
  double get rotation => _rotation;

  /// Sets the viewport rotation, normalized to (-pi, pi].
  set rotation(double value) {
    final double normalized = normalizeRadians(value);
    if (_rotation != normalized) {
      _rotation = normalized;
    }
  }

  /// Whether the viewport is rotated away from its upright orientation.
  bool get isRotated => _rotation != 0;

  /// Schedules an async (re)build of [layer]'s display-resolution cache for the
  /// current on-screen [requiredScale], then repaints the canvas so the painter
  /// takes the cheap cached path. Called by the live painter when a layer's
  /// display cache is missing/stale; the per-layer guard collapses duplicate
  /// requests, so calling it every frame during a rebuild is safe.
  void scheduleDisplayCacheRebuild(LayerProvider layer, double requiredScale) {
    if (_displayCacheRebuildsSuspended && layer.hasDisplayCache) {
      _deferredDisplayCacheScales[layer] = requiredScale;
      return;
    }
    unawaited(
      layer.buildDisplayCache(requiredScale).then((bool didBuild) {
        if (didBuild) {
          _canvasRepaintNotifier.notifyListeners();
        }
      }),
    );
  }

  /// Defers display-cache sharpening while a real-time viewport gesture runs.
  void beginInteractiveViewportChange() {
    _displayCacheRebuildsSuspended = true;
    repaintCanvas();
  }

  /// Rebuilds display caches once at the final gesture scale.
  void endInteractiveViewportChange() {
    if (!_displayCacheRebuildsSuspended) {
      return;
    }
    _displayCacheRebuildsSuspended = false;
    repaintCanvas();
    final Map<LayerProvider, double> deferredScales = Map<LayerProvider, double>.of(
      _deferredDisplayCacheScales,
    );
    _deferredDisplayCacheScales.clear();
    deferredScales.forEach(scheduleDisplayCacheRebuild);
  }

  /// The cached image of the canvas.
  ui.Image? cachedImage;

  //-------------------------------------------
  // Canvas Resize position
  CanvasResizePosition _canvasResizePosition = CanvasResizePosition.center;

  /// Gets the canvas resize position.
  CanvasResizePosition get canvasResizePosition => _canvasResizePosition;

  /// Sets the canvas resize position.
  set canvasResizePosition(CanvasResizePosition value) {
    _canvasResizePosition = value;
    notifyListeners();
  } // center

  /// Resizes the canvas and repositions content according to the anchor.
  void canvasResize(
    int newWidth,
    int newHeight,
    CanvasResizePosition position,
  ) {
    if (newWidth <= 0 || newHeight <= 0) {
      return;
    }

    final Size oldSize = this.size;
    final Size newCurrentSize = Size(newWidth.toDouble(), newHeight.toDouble());

    if (oldSize == newCurrentSize) {
      return;
    }

    _undoProvider.executeAction(
      name: UndoRecordNames.resizeCanvas,
      forward: () {
        // 1. Calculate the offset using old and new size
        final Offset forwardOffset = anchorTranslate(
          position,
          oldSize,
          newCurrentSize,
        );

        // 2. Apply the offset ONCE to all content
        for (final LayerProvider layer in _list) {
          layer.offset(forwardOffset);
        }

        // 3. Now update the canvas size
        this.size = newCurrentSize;

        this.update();
      },
      backward: () {
        // Calculate and apply reverse content offset BEFORE changing size back
        final Offset backwardOffset = anchorTranslate(
          position,
          newCurrentSize,
          oldSize,
        );
        for (final LayerProvider layer in _list) {
          layer.offset(backwardOffset);
        }

        // Revert to old size
        this.size = oldSize;

        this.update();
      },
    );
  }

  /// Adds a white background layer to the canvas.
  LayerProvider addWhiteBackgroundLayer([String? name]) {
    final LayerProvider firstLayer = newLayer(name ?? AppDefaults.backgroundLayerName);
    firstLayer.backgroundColor = AppColors.white;
    _list.add(firstLayer);
    _syncLayerIds();
    _notifyLayerListStructureChanged();
    return firstLayer;
  }

  final List<LayerProvider> _list = <LayerProvider>[];

  /// Clears all layers from the canvas.
  void clear() {
    for (final LayerProvider layer in _list) {
      layer.suspendThumbnailRebuild();
    }
    _list.clear();
    _notifyLayerListStructureChanged();
  }

  /// Replaces the entire layer stack with freshly-imported content.
  ///
  /// Clears existing layers, sets [size], invokes [addLayers] to populate
  /// the stack, selects the first layer, clears the dirty flag, and
  /// notifies listeners exactly once at the end.
  Future<void> replaceAll({
    required Size canvasSize,
    required Future<void> Function() addLayers,
  }) async {
    clear();
    _size = canvasSize;
    await addLayers();
    if (isNotEmpty) {
      _setSelectedLayerIndex(index: 0, notify: false);
    } else {
      _selectedLayerIndex = 0;
    }
    clearHasChanged();
    // clearHasChanged already calls notifyListeners
  }

  /// Gets the number of layers in the canvas.
  int get length => _list.length;

  /// Gets whether the canvas is empty.
  bool get isEmpty => _list.isEmpty;

  /// Gets whether the canvas is not empty.
  bool get isNotEmpty => _list.isNotEmpty;

  /// Gets whether any of the layers have changed.
  bool get hasChanged => _list.any((LayerProvider layer) => layer.hasChanged);

  int _selectedLayerIndex = 0;

  /// Gets the index of the selected layer.
  int get selectedLayerIndex => _selectedLayerIndex;

  /// Synchronizes the selected index, layer ids, and per-layer selection flags.
  void _setSelectedLayerIndex({
    required int index,
    bool notify = true,
  }) {
    for (int i = 0; i < length; i++) {
      get(i).isSelected = i == index;
    }
    _selectedLayerIndex = index;
    if (notify) {
      notifyListeners();
    }
  }

  /// Sets the index of the selected layer.
  set selectedLayerIndex(int index) {
    if (this.isIndexInRange(index)) {
      _setSelectedLayerIndex(index: index);
    }
  }

  /// Gets the selected layer.
  LayerProvider get selectedLayer => this.get(this.selectedLayerIndex);

  /// Toggles the visibility of a layer.
  void layersToggleVisibility(LayerProvider layer) {
    layer.isVisible = !layer.isVisible;
    notifyListeners();
  }

  /// Toggles the edit lock of a layer.
  void layersToggleLock(LayerProvider layer) {
    layer.isLocked = !layer.isLocked;
    notifyListeners();
  }

  /// Clears the hasChanged flag for all layers.
  void clearHasChanged() {
    for (final LayerProvider layer in _list) {
      layer.hasChanged = false;
    }
    notifyListeners();
  }

  /// Marks all layers as changed.
  void markAllChanged() {
    for (final LayerProvider layer in _list) {
      layer.hasChanged = true;
    }
    notifyListeners();
  }

  /// Checks if the given index is within the range of the layer list.
  bool isIndexInRange(int indexLayer) => indexLayer >= 0 && indexLayer < _list.length;

  /// Gets the index of the given layer.
  int getLayerIndex(LayerProvider layer) {
    return _list.indexOf(layer);
  }

  /// Gets the layer at the given index.
  LayerProvider get(int index) {
    ensureLayerAtIndex(index);
    return _list[index];
  }

  /// Creates a new layer with the given name.
  LayerProvider newLayer(String name) {
    return LayerProvider(
      name: name,
      size: _size,
      onThumbnailChanged: _onLayerThumbnailChanged,
      onDisplayInvalidated: repaintCanvas,
      isThumbnailVisible: () => _thumbnailsVisible,
    );
  }

  bool _thumbnailsVisible = true;

  /// Whether the layers panel is on screen.
  bool get thumbnailsVisible => _thumbnailsVisible;

  /// Sets whether the layers panel is on screen.
  ///
  /// While false, layers skip thumbnail rebuilds entirely; turning it back on
  /// flushes the ones that were deferred.
  set thumbnailsVisible(bool value) {
    if (_thumbnailsVisible == value) {
      return;
    }
    _thumbnailsVisible = value;
    if (!value) {
      return;
    }
    for (final LayerProvider layer in _list) {
      if (layer.thumbnailNeedsRebuild) {
        unawaited(layer.updateThumbnail());
      }
    }
  }

  /// Invoked when a layer finishes (re)building its cached raster/thumbnail.
  ///
  /// The cache rebuild is debounced and completes asynchronously, after which
  /// the layer's on-canvas appearance can differ from the last painted frame
  /// (e.g. a freshly committed text or stroke). The canvas painter listens only
  /// to [canvasPainterRepaint], so it must be explicitly repainted here —
  /// otherwise it keeps showing the layer mid-build.
  void _onLayerThumbnailChanged() {
    _notifyTopColorsChanged();
    repaintCanvas();
  }

  /// Ensures that a layer exists at the given index.
  void ensureLayerAtIndex(int index) {
    while (_list.length <= index) {
      _list.add(newLayer(AppDefaults.numberedLayerName(_list.length + 1)));
      _syncLayerIds();
      _notifyLayerListStructureChanged();
    }
  }

  /// Adds a layer to the top of the canvas.
  LayerProvider addTop({String? name}) => this.insertAt(0, name);

  /// Inserts a layer at the given index.
  void insert(int index, LayerProvider layerToInsert) {
    if (isIndexInRange(index)) {
      _list.insert(index, layerToInsert);
    } else {
      _list.add(layerToInsert);
    }
    layerToInsert.resumeThumbnailRebuild();
    _syncLayerIds();
    _notifyLayerListStructureChanged();
  }

  /// Inserts a new layer at the given index.
  LayerProvider insertAt(int index, [String? name]) {
    name ??= AppDefaults.numberedLayerName(this.length + 1);
    final LayerProvider layer = newLayer(name);
    // Between clipped layers and their base, a new layer joins them; an
    // ordinary one would become the base and hide everything above it.
    final int above = index - 1;
    layer.isClippedToBelow = isIndexInRange(above) && _list[above].isClippedToBelow;
    this.insert(index, layer);
    this.selectedLayerIndex = this.getLayerIndex(layer);
    update();
    return layer;
  }

  /// Removes a layer from the canvas. The selected layer stays selected; when
  /// it is the one removed, the selection goes to the layer above it.
  bool remove(LayerProvider layer) {
    final int index = this.getLayerIndex(layer);
    if (!isIndexInRange(index)) {
      return false;
    }
    _list.removeAt(index).suspendThumbnailRebuild();
    _syncLayerIds();
    _notifyLayerListStructureChanged();
    // Only the layers below the removed one move up a place.
    final int selected = this.selectedLayerIndex;
    this.selectedLayerIndex = index <= selected && selected > 0 ? selected - 1 : selected;
    return true;
  }

  /// Removes a layer from the canvas by its index.
  void removeByIndex(int index) {
    if (isIndexInRange(index)) {
      _list.removeAt(index).suspendThumbnailRebuild();
      _syncLayerIds();
      _notifyLayerListStructureChanged();
      if (isNotEmpty) {
        selectedLayerIndex = _selectedLayerIndex.clamp(0, length - 1);
      } else {
        _selectedLayerIndex = 0;
        notifyListeners();
      }
    }
  }

  /// Reorders a layer from [fromIndex] to [toIndex] within the layer stack.
  ///
  /// The drop target index is interpreted as the item being dropped onto.
  void reorderLayer({
    required int fromIndex,
    required int toIndex,
  }) {
    if (!isIndexInRange(fromIndex) || !isIndexInRange(toIndex)) {
      return;
    }

    if (fromIndex == toIndex) {
      selectedLayerIndex = toIndex;
      return;
    }

    final LayerProvider movedLayer = _list.removeAt(fromIndex);
    final int insertIndex = toIndex;
    _list.insert(insertIndex, movedLayer);
    _syncLayerIds();
    _notifyLayerListStructureChanged();
    selectedLayerIndex = insertIndex;
  }

  bool _sourceLayerRequiresRasterizedMerge(LayerProvider layer) {
    if (layer.backgroundColor != null || layer.blendMode != ui.BlendMode.srcOver || layer.opacity != AppVisual.full) {
      return true;
    }

    return layer.actionStack.any(
      (UserActionDrawing action) =>
          action.alphaLocked || action.action == ActionType.cut || action.action == ActionType.eraser,
    );
  }

  /// Builds the merged actions for a source layer when merging two layers.
  ///
  /// Returns the action stack directly if the [layer] doesn't require rasterized merge.
  /// Otherwise, returns a single image action containing the flattened layer image.
  ///
  /// This handles both simple layers that can be merged directly and complex layers
  /// that require rasterization due to special blend modes, opacity, background color,
  /// or actions that depend on the layer's own pixels (cut, eraser, alpha-locked paint).
  List<UserActionDrawing> _buildMergedActionsForSourceLayer(LayerProvider layer) {
    if (!_sourceLayerRequiresRasterizedMerge(layer)) {
      return List<UserActionDrawing>.from(layer.actionStack);
    }

    return <UserActionDrawing>[layer.flattenToImageAction(size)];
  }

  /// Merges two layers together. Merging a layer into the one it is clipped to
  /// keeps it inside that layer's pixels. The selection stays where it was, or
  /// moves to the merged result when it was on the layer that went into it.
  void mergeLayers(int indexFrom, int indexTo) {
    if (indexFrom == indexTo) {
      // nothing to merge
      return;
    }

    final LayerProvider layerSelected = this.selectedLayer;
    final LayerProvider layerFrom = this.get(indexFrom);

    final LayerProvider layerTo = this.get(indexTo);

    final List<UserActionDrawing> actionsToAppend = LayerClipGroup.baseOf(layerFrom, _list) == layerTo
        ? <UserActionDrawing>[layerFrom.flattenToImageAction(size)..alphaLocked = true]
        : _buildMergedActionsForSourceLayer(layerFrom);

    final int numberOfActionAdded = actionsToAppend.length;

    // Textures the merge record can resurrect on redo (notably the rasterized
    // flatten image). Listed so disposal waits until the record leaves history.
    final List<ui.Image> retainedImages = LayerStateSnapshot.imagesOf(actionsToAppend);

    _undoProvider.executeAction(
      name: UndoRecordNames.mergeLayer,
      retainedImages: retainedImages,
      forward: () {
        // Step 1 - Merge 2 layers
        layerTo.actionStack.addAll(actionsToAppend);
        layerTo.hasChanged = true;

        // Step 2 - Remove Layer
        this.remove(layerFrom);
        this.selectedLayerIndex = this.getLayerIndex(layerSelected == layerFrom ? layerTo : layerSelected);

        layerTo.clearCache();
      },
      backward: () {
        // Step 1 - restore the delete layer that was merged
        this.insert(indexFrom, layerFrom);

        // Step 2 -
        for (int i = 0; i < numberOfActionAdded; i++) {
          layerTo.actionStack.removeLast();
        }
        // Step 3 - restore original selected layer
        this.selectedLayerIndex = this.getLayerIndex(layerSelected);

        layerFrom.clearCache();
        layerFrom.hasChanged = true;

        layerTo.clearCache();
        layerTo.hasChanged = true;
      },
    );
  }

  /// Gets the list of layers.
  List<LayerProvider> get list => _list;

  /// Hides or shows all layers except the given layer.
  void hideShowAllExcept(LayerProvider exceptLayer, bool show) {
    for (final LayerProvider layer in _list) {
      if (layer == exceptLayer) {
        layer.isVisible = true;
      } else {
        layer.isVisible = show;
      }
    }
  }

  /// The list of top colors used in the canvas.
  List<ColorUsage> topColors = TopColorsAnalyzer.defaultColors;

  /// The most recently committed colors, including the neutral palette.
  final RecentColors recentColors = RecentColors();

  /// Aggregates the canvas palette. Composed so the analysis stays testable
  /// without a provider and this class keeps owning only the layer stack.
  final TopColorsAnalyzer _topColorsAnalyzer = const TopColorsAnalyzer();

  /// Evaluates the top colors used in the canvas.
  void evaluateTopColor() {
    this.getTopColorUsed().then((List<ColorUsage> topColorsFound) {
      topColors = topColorsFound;
      _notifyTopColorsChanged();
    });
  }

  /// Retrieves the top most used colors across all layers.
  ///
  /// Returns a list of [ColorUsage] objects representing the most used colors,
  /// capped at [AppLimits.topColorCount].
  Future<List<ColorUsage>> getTopColorUsed() async => _topColorsAnalyzer.analyze(_list);

  /// Captures the canvas panel to an image.
  Future<ui.Image> capturePainterToImage() async {
    // Prime per-layer caches in parallel before compositing. This ensures that
    // renderLayer() takes the fast drawImage path (one blit per layer) instead
    // of replaying the full action stack for any layer whose cache was cleared
    // by a recent stroke but whose debounced thumbnail update has not yet fired.
    await this.primeVisibleLayerCaches();

    final ui.Image compositeImage = await renderCanvasImage(
      width: this.size.width.toInt(),
      height: this.size.height.toInt(),
      draw: this.renderVisibleLayers,
    );
    // Free the previous composite texture before replacing it; otherwise every
    // capture (color sampling, export, top-colors refresh) leaks a full-canvas
    // image.
    this.cachedImage?.dispose();
    this.cachedImage = compositeImage;

    return this.cachedImage!;
  }

  /// Renders only [region] (canvas coordinates) of a *single* layer, into a
  /// region-sized image. Used to grab the selected layer's own pixels for the
  /// pixel and effect brushes, which write the result back to it: its opacity,
  /// blend mode and visibility are left out, as they apply when it is shown.
  Future<ui.Image> captureLayerRegion(int layerIndex, ui.Rect region) {
    final LayerProvider layer = get(layerIndex.clamp(0, length - 1));
    return this._renderRegion(
      region,
      (ui.Canvas canvas) => layer.renderLayer(canvas, compositeBounds: region, paint: ui.Paint()),
    );
  }

  /// Resolves the pick-from-canvas gesture at canvas [offset]: the topmost
  /// visible layer that visibly contributes to the composited pixel there (the
  /// layer that "owns" what the artist sees), plus that pixel's composited
  /// color. Both are null when [offset] is outside the canvas; the layer is
  /// also null when no visible layer changes that pixel.
  ///
  /// Contribution, not alpha, is the test. A layer can be fully opaque at a
  /// pixel and still be invisible there: a Multiply layer whose raster carries
  /// an opaque white backing (the comic-inking stack — Multiply ink over flat
  /// colour) multiplies to a no-op, so the artist sees the colour layer beneath
  /// and expects the pick to land there. Sampling the layer's own alpha would
  /// hand back the ink layer for every pixel on the canvas. The composite below
  /// the layer is therefore compared against the composite including it, and
  /// the layer owns the pixel only when the two differ.
  ///
  /// Every comparison is rendered into one strip image with a single readback
  /// (see `_pickPixelInOnePass`), and the color is the strip's last column —
  /// the full visible composite at that pixel.
  Future<LayerPixelPick> pickPixelAt(Offset offset) async {
    if (offset.dx < 0 || offset.dy < 0 || offset.dx >= size.width || offset.dy >= size.height) {
      return (owningLayer: null, color: null);
    }

    return this._pickPixelInOnePass(this._pixelRectAt(offset));
  }

  /// Captures the canvas panel to an image and returns the image bytes.
  Future<Uint8List> capturePainterToImageBytes() async {
    final ui.Image image = await capturePainterToImage();
    return (await encodeImageToPng(image))!;
  }

  /// Gets the composited color at canvas [offset], clamped into the canvas.
  ///
  /// Only that one pixel is composited and read back. Reading a full-canvas
  /// composite back to the Dart heap to sample one pixel — and rendering that
  /// composite first, which primed a full-res cache per layer — is what
  /// exhausted memory on large canvases during eyedropper use.
  Future<Color?> getColorAtOffset(Offset offset) async {
    final Offset clamped = Offset(
      offset.dx.clamp(AppMath.zero.toDouble(), size.width - AppMath.one),
      offset.dy.clamp(AppMath.zero.toDouble(), size.height - AppMath.one),
    );
    try {
      return await this._compositePixel(this._pixelRectAt(clamped));
    } catch (e, stackTrace) {
      _log.warning('Failed to read pixel color', e, stackTrace);
      return null;
    }
  }

  /// Composites every visible layer over [region] (canvas coordinates) into a
  /// region-sized image the caller owns and must dispose. This is what the
  /// on-canvas loupes magnify: a few pixels around the crosshair, never a
  /// full-canvas composite.
  Future<ui.Image> captureCompositeRegion(ui.Rect region) {
    return this._renderLayersInRegion(region, _list);
  }
}
