part of 'app_provider.dart';

/// Returns the brush size for a horizontal drag of [screenDx] pixels from
/// [startSize], clamped to [minSize]..[maxSize].
///
/// Dragging right grows the brush, left shrinks it.
@visibleForTesting
double brushSizeForDrag({
  required double startSize,
  required double screenDx,
  required double minSize,
  required double maxSize,
}) {
  final double delta = screenDx / AppInteraction.brushSizeDragPixelsPerUnit;
  return (startSize + delta).clamp(minSize, maxSize);
}

/// Returns the brush size after scrolling the mouse wheel by [scrollDy]
/// pixels from [startSize], clamped to [minSize]..[maxSize].
///
/// Scrolling up (negative deltas) grows the brush, down (positive deltas)
/// shrinks it, mirroring the map-zoom convention where scrolling toward the
/// user zooms in.
@visibleForTesting
double brushSizeForWheelScroll({
  required double startSize,
  required double scrollDy,
  required double minSize,
  required double maxSize,
}) {
  final double delta = -scrollDy / AppInteraction.brushSizeWheelScrollPixelsPerUnit;
  return (startSize + delta).clamp(minSize, maxSize);
}

/// Returns the brush size after one `[` (shrink) or `]` ([increase]) key
/// press from [startSize], clamped to [minSize]..[maxSize].
///
/// Each press scales the size by [AppInteraction.brushSizeKeyStepRatio] but
/// always moves at least [AppInteraction.brushSizeKeyMinStep].
@visibleForTesting
double brushSizeForKeyStep({
  required double startSize,
  required bool increase,
  required double minSize,
  required double maxSize,
}) {
  final double scaled = increase
      ? startSize * AppInteraction.brushSizeKeyStepRatio
      : startSize / AppInteraction.brushSizeKeyStepRatio;
  final double stepped = increase
      ? max(scaled, startSize + AppInteraction.brushSizeKeyMinStep)
      : min(scaled, startSize - AppInteraction.brushSizeKeyMinStep);
  return stepped.clamp(minSize, maxSize);
}

/// Maps [size] to a 0..1 slider position on a logarithmic scale over
/// [minSize]..[maxSize], so small brushes get as much travel as large ones.
@visibleForTesting
double brushSizeToSliderFraction({
  required double size,
  required double minSize,
  required double maxSize,
}) {
  final double clamped = size.clamp(minSize, maxSize);
  return log(clamped / minSize) / log(maxSize / minSize);
}

/// Inverse of [brushSizeToSliderFraction]: maps a 0..1 slider [fraction] back
/// to a brush size in [minSize]..[maxSize].
@visibleForTesting
double brushSizeFromSliderFraction({
  required double fraction,
  required double minSize,
  required double maxSize,
}) {
  final double clamped = fraction.clamp(AppMath.zero.toDouble(), AppMath.one.toDouble());
  return (minSize * pow(maxSize / minSize, clamped)).clamp(minSize, maxSize);
}

/// Returns whether flood fill should use the active selection path as its region.
@visibleForTesting
bool shouldUseSelectionRegionFloodFill({
  required bool isSelectionVisible,
  required ui.Path? selectionPath,
  required bool isOriginFloodFillModifierPressed,
}) {
  return isSelectionVisible && selectionPath != null && !isOriginFloodFillModifierPressed;
}

/// Returns whether a solid flood-fill tap should first promote the tapped
/// region into the active selection instead of painting immediately.
@visibleForTesting
bool shouldCreateSelectionFromFloodFillTap({
  required ToolKind selectedTool,
  required SelectorMode selectorMode,
  required bool isSelectionVisible,
  required ui.Path? selectionPath,
}) {
  return selectedTool == ToolKind.selector &&
      selectorMode == SelectorMode.wand &&
      (!isSelectionVisible || selectionPath == null);
}

/// Tool state mutations, drawing actions, and flood-fill operations.
extension AppProviderTools on AppProvider {
  /// Whether Cmd+Option (macOS) / Ctrl+Alt (elsewhere) is held, arming the
  /// drag-to-resize-brush gesture.
  bool get isBrushSizeDragModifierPressed => CanvasModifierChords.current().brushSizeDrag;

  /// Whether Shift+Alt is held, arming the click-to-select-owning-layer gesture.
  bool get isLayerPickerModifierActive => CanvasModifierChords.current().layerPicker;

  /// The eraser's own brush size, whichever tool is active: the eraser end of
  /// a pen erases with it.
  double get eraserSize => preferences.brushSizeFor(const ToolDescriptor.gesture(ToolKind.eraser));

  /// A fresh [MyBrush] snapshot of the current brush settings (color, size,
  /// style and hatch geometry) for a new stroke of the active tool.
  MyBrush get currentBrush => _brushOfSize(brushSize);

  /// [currentBrush] at [eraserSize], for a new eraser stroke.
  MyBrush get eraserBrush => _brushOfSize(eraserSize);

  MyBrush _brushOfSize(double size) => MyBrush(
    color: brushColor,
    size: size,
    style: brushStyle,
    hatch: hatchPattern,
    marks: hatchMarks,
  );

  /// Activates the eyedropper via keyboard shortcut (Alt / Option).
  void activateEyeDropShortcut({Offset? position}) {
    isEyeDropShortcutActive = true;
    final Offset initialPos = position ?? lastPointerPosition ?? canvasCenter;
    if (activeToolPaintsWithFillColor) {
      eyeDropPositionForFill = initialPos;
    } else {
      eyeDropPositionForBrush = initialPos;
    }
  }

  /// Deactivates the keyboard shortcut eyedropper.
  void deactivateEyeDropShortcut() {
    isEyeDropShortcutActive = false;
    eyeDropPositionForBrush = null;
    eyeDropPositionForFill = null;
  }

  /// Moves the armed eyedropper loupe to [screenPosition]; the brush
  /// eyedropper wins when both are armed.
  ///
  /// Returns `true` when the brush eyedropper moved, `false` when the fill
  /// eyedropper moved, and `null` when no eyedropper is armed.
  bool? moveActiveEyeDrop(Offset screenPosition) {
    if (eyeDropPositionForBrush != null) {
      eyeDropPositionForBrush = screenPosition;
      return true;
    }
    if (eyeDropPositionForFill != null) {
      eyeDropPositionForFill = screenPosition;
      return false;
    }
    return null;
  }

  /// Whether the single-shot pick-layer mode is armed, either by the
  /// Shift+Alt chord or by the Layers panel toggle that drops an on-canvas
  /// puck for pen and touch input.
  bool get isLayerPickerActive => isLayerPickerModifierActive || layerPickerPosition != null;

  /// Arms the single-shot pick-layer mode, dropping its puck at [position]
  /// (defaulting to the last pointer position, then canvas center). Arming it
  /// disarms the eyedropper so only one pick-from-canvas gesture is live.
  void armLayerPicker({Offset? position}) {
    eyeDropPositionForBrush = null;
    eyeDropPositionForFill = null;
    isEyeDropShortcutActive = false;
    layerPickerPosition = position ?? lastPointerPosition ?? canvasCenter;
  }

  /// Disarms the pick-layer mode, removing its puck.
  void disarmLayerPicker() {
    layerPickerPosition = null;
  }

  /// The largest brush size the armed tool accepts. The smudge/blur pixel
  /// brushes and an armed effect brush work at much larger radii than the
  /// paint tools, matching the range their side-panel slider offers.
  double get activeBrushSizeMax => _activeBrushSizeRange.max;

  /// The smallest brush size the armed tool accepts, matching its slider. An
  /// armed effect brush overrides the underlying tool's range.
  double get activeBrushSizeMin => _activeBrushSizeRange.min;

  BrushSizeRange get _activeBrushSizeRange => selectedTool.brushSizeRange(effectArmed: effectBrushModel.isArmed);

  /// Applies a computed brush [size] to the armed tool if it differs from the
  /// current one. Returns the applied size.
  double _applyBrushSize(double size) {
    if (size != brushSize) {
      brushSize = size;
    }
    return size;
  }

  /// Applies a horizontal [screenDx] drag from [startSize] to the armed tool's
  /// brush size, clamped to that tool's range. Returns the applied size.
  double applyBrushSizeDrag({
    required double startSize,
    required double screenDx,
  }) {
    final double size = brushSizeForDrag(
      startSize: startSize,
      screenDx: screenDx,
      minSize: activeBrushSizeMin,
      maxSize: activeBrushSizeMax,
    );
    return _applyBrushSize(size);
  }

  /// Applies a vertical mouse-wheel [scrollDy] from [startSize] to the armed
  /// tool's brush size, clamped to that tool's range. Returns the applied size.
  double applyBrushSizeWheelScroll({
    required double startSize,
    required double scrollDy,
  }) {
    final double size = brushSizeForWheelScroll(
      startSize: startSize,
      scrollDy: scrollDy,
      minSize: activeBrushSizeMin,
      maxSize: activeBrushSizeMax,
    );
    return _applyBrushSize(size);
  }

  /// Whether the armed tool paints with [brushSize], so the `[` / `]` keys and
  /// the on-canvas size slider can adjust it: every brush-sized gesture tool
  /// (pencil, brush, eraser, smudge, blur, line, rectangle, circle) and any
  /// armed effect brush, whose strokes are [brushSize] wide. Text is excluded
  /// because it uses its own font size.
  bool get canAdjustBrushSize =>
      effectBrushModel.isArmed ||
      isSelectionBrushActive ||
      (selectedTool.isSupported(ActionOptions.brushSize) && selectedTool != ToolKind.text);

  /// Whether the selection tool is painting its selection with a brush, so
  /// the brush size (slider, `[` / `]`, size ring) sets the band width.
  bool get isSelectionBrushActive => selectedTool == ToolKind.selector && selectorModel.mode == SelectorMode.brush;

  /// Grows (`]`, [increase]) or shrinks (`[`) the armed tool's brush size by
  /// one keyboard step. The size HUD ring previews the result at the canvas
  /// centre. Returns the applied size, or null when the tool has no brush size.
  double? stepBrushSize({required bool increase}) {
    if (!canAdjustBrushSize) {
      return null;
    }
    final double size = brushSizeForKeyStep(
      startSize: brushSize,
      increase: increase,
      minSize: activeBrushSizeMin,
      maxSize: activeBrushSizeMax,
    );
    return _applyBrushSize(size);
  }

  /// The armed tool's brush size as a 0..1 logarithmic slider position.
  double get brushSizeSliderFraction => brushSizeToSliderFraction(
    size: brushSize,
    minSize: activeBrushSizeMin,
    maxSize: activeBrushSizeMax,
  );

  /// Sets the armed tool's brush size from a 0..1 logarithmic slider
  /// [fraction]. Returns the applied size.
  double applyBrushSizeSliderFraction(double fraction) {
    final double size = brushSizeFromSliderFraction(
      fraction: fraction,
      minSize: activeBrushSizeMin,
      maxSize: activeBrushSizeMax,
    );
    return _applyBrushSize(size);
  }

  /// Clones the active selection path when selection-wide fill should override
  /// origin-based flood-fill sampling.
  ui.Path? get _selectionRegionFloodFillOverridePath {
    final ui.Path? selectionPath = selectorModel.path1;
    final bool useSelectionRegionFloodFill = shouldUseSelectionRegionFloodFill(
      isSelectionVisible: selectorModel.isVisible,
      selectionPath: selectionPath,
      isOriginFloodFillModifierPressed: isPrimaryAltModifierPressed(),
    );
    if (!useSelectionRegionFloodFill || selectionPath == null) {
      return null;
    }
    return ui.Path.from(selectionPath);
  }

  /// Updates an action.
  void updateAction({
    Offset? start,
    required Offset end,
    ActionType? type,
    Color? colorFill,
    Color? colorBrush,
  }) {
    if (start != null && type != null && colorFill != null && colorBrush != null) {
      recordExecuteDrawingActionToSelectedLayer(
        action: StrokeAction(
          positions: <ui.Offset>[start, end],
          action: type,
          brush: MyBrush(
            color: colorBrush,
            size: brushSize,
          ),
          fillColor: colorFill,
          symmetry: activeStrokeSymmetry,
        ),
      );
    } else {
      updateActionEnd(end);
    }
  }

  /// Updates the end of an action.
  void updateActionEnd(Offset position) {
    if (layers.selectedLayer.lastUserAction != null) {
      layers.selectedLayer.lastUserAction!.positions.last = position;
    }
  }

  /// Appends a line from the last user action.
  void appendLineFromLastUserAction(Offset positionEndOfNewLine) {
    final UserActionDrawing? last = layers.selectedLayer.lastUserAction;
    if (last == null || last.positions.isEmpty) {
      return;
    }

    final bool canExtendActiveStroke =
        (last.action == ActionType.pencil || last.action == ActionType.eraser) &&
        last.action == selectedTool.recordType;
    if (canExtendActiveStroke) {
      layers.selectedLayer.lastActionAppendPosition(position: positionEndOfNewLine);
      layers.repaintCanvas();
      return;
    }

    recordExecuteDrawingActionToSelectedLayer(
      action: StrokeAction(
        positions: <ui.Offset>[
          last.positions.last,
          positionEndOfNewLine,
        ],
        action: last.action,
        brush: last.brush ?? MyBrush(color: brushColor, size: brushSize),
        symmetry: activeStrokeSymmetry,
        clipPath: selectorModel.activeClipPath,
      ),
    );
  }

  /// Creates a selection from the tapped flood-fill region when no active
  /// selection exists yet. Returns `true` when the tap was consumed by the new
  /// selection behavior.
  Future<bool> prepareFloodFillSelection(
    Offset position, {
    bool sampleAllLayers = false,
  }) async {
    if (!shouldCreateSelectionFromFloodFillTap(
      selectedTool: selectedTool,
      selectorMode: selectorModel.mode,
      isSelectionVisible: selectorModel.isVisible,
      selectionPath: selectorModel.path1,
    )) {
      return false;
    }

    final FillRegion region = await getRegionPathFromLayerImage(
      position,
      sampleAllLayers: sampleAllLayers,
    );
    if (region.path.getBounds().isEmpty) {
      return false;
    }

    selectorModel.replacePath(region.path.shift(region.offset));
    update();
    return true;
  }

  /// Performs a flood fill with a solid color, committed as one undoable action.
  void floodFillSolidAction(
    Offset position, {
    bool sampleAllLayers = false,
  }) async {
    if (await prepareFloodFillSelection(
      position,
      sampleAllLayers: sampleAllLayers,
    )) {
      return;
    }

    final UserActionDrawing? action = await _buildSolidFillAction(
      position,
      sampleAllLayers: sampleAllLayers,
      regionPathOverride: _selectionRegionFloodFillOverridePath,
    );
    if (action == null) {
      return;
    }
    recordExecuteDrawingActionToSelectedLayer(action: action);
  }

  /// Builds a solid flood-fill action at [position], resolving the region from
  /// the **cached** layer pixels (+ isolate) so repeated builds during a drag
  /// skip the full-canvas readback. Honours fill color, halftone / hatch
  /// pattern, and any selection clip. Returns null when the resolved region is
  /// empty.
  ///
  /// [regionPathOverride] is the [_selectionRegionFloodFillOverridePath] of the
  /// moment the fill was asked for: the origin modifier and the selection are
  /// the user's intent then, not whatever is held when the pixels arrive.
  Future<UserActionDrawing?> _buildSolidFillAction(
    Offset position, {
    required bool sampleAllLayers,
    required ui.Path? regionPathOverride,
  }) async {
    final FillImageData? imageData = await getSelectedLayerFillImageData(sampleAllLayers: sampleAllLayers);
    if (imageData == null) {
      return null;
    }
    final UserActionDrawing action = await fillService.createFloodFillSolidAction(
      imageData: imageData,
      position: position,
      fillColor: fillColor,
      halftoneDotColor: fillModel.halftoneEnabled ? fillColor : null,
      halftoneMaxDotSizeFactor: fillModel.halftoneMaxDotSizeFactor,
      hatchPattern: fillModel.hatchEnabled ? hatchPattern.copyWith(crossed: fillModel.hatchCrossed) : null,
      tolerance: tolerance,
      regionOptions: fillRegionOptions,
      clipPath: selectorModel.activeClipPath,
      regionPathOverride: regionPathOverride,
    );
    return (action.path?.getBounds().isEmpty ?? true) ? null : action;
  }

  /// Builds a gradient flood-fill action from [fillModel], resolving the region
  /// from the **cached** layer pixels (+ isolate). Returns null when the gradient
  /// config or resolved region is unusable (an empty, path-less action). See
  /// [_buildSolidFillAction] for [regionPathOverride].
  Future<UserActionDrawing?> _buildGradientFillAction(
    FillModel fillModel, {
    required ui.Path? regionPathOverride,
  }) async {
    final FillImageData? imageData = await getSelectedLayerFillImageData(sampleAllLayers: fillModel.sampleAllLayers);
    if (imageData == null) {
      return null;
    }
    final UserActionDrawing action = await fillService.createFloodFillGradientAction(
      imageData: imageData,
      fillModel: fillModel,
      tolerance: tolerance,
      regionOptions: fillRegionOptions,
      clipPath: selectorModel.activeClipPath,
      toCanvas: toCanvas,
      regionPathOverride: regionPathOverride,
    );
    return action.path == null ? null : action;
  }

  /// The layers whose pixels what is painted now will show within: the selected
  /// layer itself under its alpha lock, and the one it is clipped to.
  List<LayerProvider> get paintMasks => <LayerProvider>[
    if (layers.selectedLayer.preserveAlpha) layers.selectedLayer,
    ?LayerClipGroup.baseOf(layers.selectedLayer, layers.list),
  ];

  /// Rebuilds the live solid-fill preview at [position] as a **held** action the
  /// canvas overlay paints — never appended to the layer, so re-previewing while
  /// dragging the tolerance costs O(region path), not a full-canvas re-composite.
  /// The region resolve is cached + isolate-run, one at a time; see
  /// [FillPreviewSession.holdLatest]. Committed on pointer-up via
  /// [AppProvider.commitFillPreview].
  Future<void> updateSolidFillPreview(
    Offset position, {
    required bool sampleAllLayers,
  }) async {
    if (isSelectedLayerLocked) {
      return;
    }
    final ui.Path? regionPathOverride = _selectionRegionFloodFillOverridePath;
    final bool isHeld = await fillPreviewSession.holdLatest(
      () => _buildSolidFillAction(
        position,
        sampleAllLayers: sampleAllLayers,
        regionPathOverride: regionPathOverride,
      ),
    );
    if (isHeld) {
      repaintMainView();
    }
  }

  /// How the paint bucket treats the lines around the area it fills: the gaps it
  /// closes and how far it reaches under them. Selecting by color ignores both.
  FillRegionOptions get fillRegionOptions => preferences.fillRegionOptions;

  /// Sets [fillRegionOptions], within the [AppFloodFill] bounds.
  set fillRegionOptions(FillRegionOptions value) {
    preferences.setFillRegionOptions(value.clamped());
    updateWithFillOptions();
  }

  /// Rebuilds the tool options after a fill setting (tolerance, mode, halftone
  /// or hatch) changes and, while a gradient fill preview is open, re-previews
  /// it so its region and pattern follow the new setting at once.
  ///
  /// Every fill-option setter calls this, so no control can forget the
  /// refresh. [FillMode.solid] has no gradient to re-preview: switching to it
  /// ends the session, and the solid preview follows its own tap-and-drag.
  void updateWithFillOptions() {
    updateWithToolOptions();
    if (fillModel.mode != FillMode.solid) {
      unawaited(updateGradientPreview());
    }
  }

  /// Rebuilds the live gradient-fill preview as a **held** action the canvas
  /// overlay paints — never appended to the layer. Re-resolves the region from
  /// the current handles (cached + isolate) and repaints the overlay; see
  /// [FillPreviewSession.holdLatest]. Finalized via
  /// [AppProvider.applyGradientPreview] / [AppProvider.cancelGradientPreview].
  Future<void> updateGradientPreview() async {
    repaintToolOptions();
    if (!fillModel.isVisible || isSelectedLayerLocked) {
      return;
    }
    final ui.Path? regionPathOverride = _selectionRegionFloodFillOverridePath;
    final bool isHeld = await fillPreviewSession.holdLatest(() async {
      final UserActionDrawing? action = await _buildGradientFillAction(
        fillModel,
        regionPathOverride: regionPathOverride,
      );
      return fillModel.isVisible ? action : null;
    });
    if (isHeld) {
      repaintMainView();
    }
  }
}
