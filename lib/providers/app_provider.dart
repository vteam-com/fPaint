// Imports

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/alpha_lock_pixels.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/platform_modifiers.dart';
import 'package:fpaint/helpers/smudge_helper.dart';
import 'package:fpaint/helpers/stale_request_guard.dart';
import 'package:fpaint/helpers/transform_helper.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/brush_grain.dart';
import 'package:fpaint/models/brush_hatch.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/models/effect_brush_model.dart';
import 'package:fpaint/models/effect_preview_model.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/models/fill_region_options.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/models/hatch_pattern.dart';
import 'package:fpaint/models/image_placement_layer_restore_state.dart';
import 'package:fpaint/models/image_placement_model.dart';
import 'package:fpaint/models/layer_state_snapshot.dart';
import 'package:fpaint/models/quick_menu_model.dart';
import 'package:fpaint/models/quick_menu_slot.dart';
import 'package:fpaint/models/reference_window_model.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/models/ruler_stroke_lock.dart';
import 'package:fpaint/models/saved_brush.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/selector_model.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/models/text_object.dart';
import 'package:fpaint/models/text_tool_state.dart';
import 'package:fpaint/models/tool_descriptor.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/tool_scope.dart';
import 'package:fpaint/models/transform_model.dart';
import 'package:fpaint/models/undo_record_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/canvas_hud.dart';
import 'package:fpaint/providers/canvas_view_commands.dart';
import 'package:fpaint/providers/cross_layer_lift_entry.dart';
import 'package:fpaint/providers/fill_service.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/layer_clip_group.dart';
import 'package:fpaint/providers/layer_crop_state.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/pixel_brush_commit.dart';
import 'package:fpaint/providers/sampled_layers_signature.dart';
import 'package:fpaint/providers/selection_effect_preview_state.dart';
import 'package:fpaint/providers/selection_effect_renderer.dart';
import 'package:fpaint/providers/selector_geometry_controller.dart';
import 'package:fpaint/providers/selector_geometry_host.dart';
import 'package:fpaint/providers/tool_rail_port.dart';
import 'package:fpaint/providers/transform_session.dart';
import 'package:fpaint/providers/transform_session_controller.dart';
import 'package:fpaint/providers/transform_session_host.dart';
import 'package:fpaint/providers/undo_provider.dart';
import 'package:fpaint/providers/wand_selection_manager_cache.dart';
import 'package:fpaint/providers/wand_source_sampler.dart';

// Exports
export 'package:fpaint/providers/layers_provider.dart';

part 'app_provider_canvas.dart';
part 'app_provider_cross_layer_eraser.dart';
part 'app_provider_hatch.dart';
part 'app_provider_hud.dart';
part 'app_provider_layer_append.dart';
part 'app_provider_palettes.dart';
part 'app_provider_pixel_brush.dart';
part 'app_provider_quick_menu.dart';
part 'app_provider_ruler.dart';
part 'app_provider_saved_brushes.dart';
part 'app_provider_selection.dart';
part 'app_provider_selection_commit.dart';
part 'app_provider_selection_crop.dart';
part 'app_provider_selection_cross_layer.dart';
part 'app_provider_selection_effects.dart';
part 'app_provider_symmetry.dart';
part 'app_provider_text_edit.dart';
part 'app_provider_tool_rail.dart';
part 'app_provider_tools.dart';
part 'app_provider_transform_host.dart';
part 'app_provider_view_commands.dart';
part 'fill_preview_session.dart';
part 'pixel_brush_session.dart';
part 'wand_selection_manager.dart';
part 'wand_selection_request.dart';

/// The `AppProvider` class is a `ChangeNotifier` that manages the state of the application,
/// including the canvas, layers, and selection tools. It provides methods for interacting
/// with the canvas, such as clearing the canvas, converting between canvas and screen
/// coordinates, and performing region-based operations like erasing and cutting.
class AppProvider extends ChangeNotifier implements SelectorGeometryHost {
  /// The undo history is the one [layersProvider] records into, so document
  /// operations (resize, merge, flip) and editor operations always share one
  /// stack.
  AppProvider({
    AppPreferences? preferences,
    LayersProvider? layersProvider,
  }) : preferences = preferences ?? AppPreferences(),
       layers = layersProvider ?? LayersProvider() {
    this.preferences.addListener(_handlePreferencesChanged);
    layers.layerListStructureListenable.addListener(_handleLayerStructureChanged);
    _initCanvas();
    // Build the grain ("pencil") brush texture ahead of first use. Fire-and-forget
    // with no completion callback: it populates a shared singleton tile, and must
    // not touch this provider afterwards (the future can outlive it — e.g. across
    // tests — and notifying a disposed ChangeNotifier throws).
    unawaited(BrushGrain.instance.prewarm());
    this._prewarmHatchTiles();
  }

  /// The application preferences.
  final AppPreferences preferences;

  final ChangeNotifier _mainViewRepaintNotifier = ChangeNotifier();
  final ChangeNotifier _layerModifyModeNotifier = ChangeNotifier();
  final ChangeNotifier _toolOptionsNotifier = ChangeNotifier();
  final ChangeNotifier _viewportRepaintNotifier = ChangeNotifier();
  final ChangeNotifier _selectedActionNotifier = ChangeNotifier();

  /// The transient readouts drawn over the canvas: the brush-size ring, the
  /// smudge marquee, the tolerance badges and the rotation angle.
  ///
  /// Releasing or taking the tolerance pointer also rebuilds the tool options,
  /// whose cursor region hides the OS cursor while it is pinned.
  late final CanvasHud hud = CanvasHud(onTolerancePointerChanged: repaintToolOptions);

  void _initCanvas() {
    layers.clear();
    layers.size = layers.size;
    layers.addWhiteBackgroundLayer();
    layers.selectedLayerIndex = 0;
    canvasOffset = Offset.zero;
    layers.scale = 1;
    layers.rotation = 0;
  }

  /// Preferred app locale, or null to follow system locale.
  Locale? get preferredLocale => preferences.preferredLocale;

  /// Preferred app language code, or null to follow system locale.
  String? get languageCode => preferences.languageCode;

  /// Sets the preferred app language code and notifies listeners.
  Future<void> setLanguageCode(String? value) async {
    await preferences.setLanguageCode(value);
    update();
  }

  /// Gets the undo provider (shared with [layers]).
  UndoProvider get undoProvider => layers.undoProvider;

  UndoProvider get _undoProvider => layers.undoProvider;

  final FillService _fillService = FillService();

  /// Gets the fill service.
  FillService get fillService => _fillService;

  /// Gets the [AppProvider] instance from the provided [BuildContext].
  ///
  /// If [listen] is true, the returned [AppProvider] instance will notify listeners
  /// when its state changes. Otherwise, the returned instance will not notify
  /// listeners.
  static AppProvider of(
    BuildContext context, {
    bool listen = false,
  }) => InheritedControllerScope.of<AppProvider>(context, listen: listen);

  /// Listenable used to repaint the main canvas and overlay surface only.
  Listenable get mainViewRepaintListenable => _mainViewRepaintNotifier;

  /// Listenable used to repaint only the lightweight gesture HUD overlays
  /// (brush-size ring, smudge marquee, tolerance HUDs). These update at
  /// pointer-move frequency, so they get their own channel instead of
  /// rebuilding the entire main-view overlay stack per input sample.
  Listenable get hudOverlayRepaintListenable => hud;

  /// Listenable used to rebuild tool-option affordance without waking the full app shell.
  Listenable get toolOptionsRepaintListenable => _toolOptionsNotifier;

  /// Listenable used to rebuild side-panel mode chrome only when layer-modify mode changes.
  Listenable get layerModifyModeListenable => _layerModifyModeNotifier;

  /// Listenable used to repaint viewport-driven UI such as zoom and pan affordance.
  Listenable get viewportRepaintListenable => _viewportRepaintNotifier;

  /// Listenable used to rebuild tool-selection affordance only when the tool changes.
  Listenable get selectedActionRepaintListenable => _selectedActionNotifier;

  late final Listenable _mainViewCompositeListenable = Listenable.merge(<Listenable>[
    this,
    viewportRepaintListenable,
    mainViewRepaintListenable,
  ]);

  /// Stable merged listenable for the main view (app state + viewport + main-view repaints).
  ///
  /// Built once so widgets do not allocate a fresh `Listenable.merge` and
  /// re-subscribe on every rebuild, which would add per-frame churn while drawing.
  Listenable get mainViewCompositeListenable => _mainViewCompositeListenable;

  late final Listenable _toolbarActionsListenable = Listenable.merge(<Listenable>[
    _viewportRepaintNotifier,
    this,
    _undoProvider,
  ]);

  /// Stable merged listenable for the top toolbar actions (viewport + app state + undo).
  Listenable get toolbarActionsListenable => _toolbarActionsListenable;

  /// Gets whether layer replacement modify mode is active.
  bool get isLayerModifyMode => transformSession.isLayerModifyMode;

  @override
  void dispose() {
    preferences.removeListener(_handlePreferencesChanged);
    layers.layerListStructureListenable.removeListener(_handleLayerStructureChanged);
    _mainViewRepaintNotifier.dispose();
    hud.dispose();
    _layerModifyModeNotifier.dispose();
    _toolOptionsNotifier.dispose();
    _viewportRepaintNotifier.dispose();
    _selectedActionNotifier.dispose();
    quickMenuModel.dispose();
    symmetryModel.dispose();
    rulerModel.dispose();
    referenceWindow.dispose();
    super.dispose();
  }

  /// Stored settings arrive here once loaded, so the hatch tiles they need are
  /// generated too (a no-op for tiles that exist).
  void _handlePreferencesChanged() {
    this._prewarmHatchTiles();
    updateWithToolOptions();
  }

  /// Layer-list structural changes (document load/new, add/remove/reorder)
  /// orphan any in-flight pixel-brush commit (its captured layer index may now
  /// point at a different layer) and the smudge source cache (its bytes came
  /// from the old stack, and the count-based signature carries no document
  /// identity), so both are dropped.
  void _handleLayerStructureChanged() {
    pixelBrushSession.clearStroke();
    pixelBrushSession.clearSourceCache();
  }

  /// Rebuilds the main canvas and overlay surface without notifying the full app shell.
  @override
  void repaintMainView() {
    _mainViewRepaintNotifier.notifyListeners();
  }

  /// Rebuilds tool-option UI without notifying the full app shell.
  @override
  void repaintToolOptions() {
    _toolOptionsNotifier.notifyListeners();
  }

  /// Rebuilds side-panel mode chrome without notifying the full app shell.
  void repaintLayerModifyMode() {
    _layerModifyModeNotifier.notifyListeners();
  }

  /// Rebuilds side-panel mode chrome only when layer-modify mode toggles.
  void notifyLayerModifyModeChanged({required bool wasActive}) {
    if (wasActive != isLayerModifyMode) {
      repaintLayerModifyMode();
    }
  }

  /// Rebuilds viewport-dependent UI without notifying the full app shell.
  void repaintViewport() {
    _viewportRepaintNotifier.notifyListeners();
  }

  //=============================================================================
  // All things Canvas

  /// The offset of the canvas.
  Offset canvasOffset = Offset.zero;

  /// Memoized [AppProviderCanvas.viewportTransform], invalidated by comparing
  /// the viewport fields rather than by every mutation site remembering to
  /// clear it.
  @visibleForTesting
  ViewportTransform? cachedViewportTransform;

  //=============================================================================
  // All things Layers

  /// The layers provider.
  final LayersProvider layers;

  /// Gets whether the currently selected layer is locked against edits.
  bool get isSelectedLayerLocked => layers.selectedLayer.isLocked;

  /// Records and executes a drawing action to the selected layer.
  bool recordExecuteDrawingActionToSelectedLayer({
    required UserActionDrawing action,
  }) {
    // A stroke landing while an async undo/redo replay (canvas rotate/flip) is
    // still re-rasterizing would clear the redo stack — disposing the very
    // record being replayed — and interleave mutations; drop it instead.
    if (isSelectedLayerLocked || _undoProvider.isReplaying) {
      return false;
    }

    if (selectorModel.isVisible) {
      action.clipPath = selectorModel.path1;
    }
    // Deleting a selection is a command, not painting, so the lock allows it.
    action.alphaLocked = layers.selectedLayer.preserveAlpha && action is! CutAction;

    this._executeLayerAppend(
      name: action.action.name,
      targets: <LayerProvider>[layers.selectedLayer],
      buildActions: (_) => <UserActionDrawing>[action],
      notifyAfterReplay: false,
    );

    layers.update();
    return true;
  }

  /// Undoes an action.
  ///
  /// Awaits the replay so an asynchronous record (canvas rotate/flip) is fully
  /// reverted before dependent UI updates run.
  Future<void> undoAction() => _replayHistory(_undoProvider.undo);

  /// Redoes an action; see [undoAction] for the async replay contract.
  Future<void> redoAction() => _replayHistory(_undoProvider.redo);

  /// Runs one history step ([replay] is undo or redo) and refreshes the UI.
  Future<void> _replayHistory(Future<void> Function() replay) async {
    // Finalize any live gradient-fill session first so the transient preview
    // (which is not on the undo stack) never participates in history.
    if (isGradientPreviewActive) {
      applyGradientPreview();
    }
    // A pixel-brush commit still rendering must not land after this step and
    // resurrect the state the user just left; drop the in-flight stroke.
    pixelBrushSession.clearStroke();
    await replay();
    layers.update();
    update();
  }

  //=============================================================================
  // All things Tools/UserActions

  //-------------------------
  // Selected Tool
  ToolKind _selectedTool = ToolKind.brush;
  ToolKind _lastNonSelectorTool = ToolKind.brush;

  /// Activates the selector action while remembering the previous non-selector tool.
  void activateSelectionAction() {
    selectedTool = ToolKind.selector;
  }

  /// Clears the current selection UI state and returns to the previous tool.
  void clearSelectionAndRestorePreviousTool() {
    selectorModel.clear();
    selectedTool = _lastNonSelectorTool;
  }

  /// Tool-bound transient state, released when a tool outside its scope is
  /// selected; see [ToolScope].
  late final List<ToolScope> _toolScopes = <ToolScope>[
    ToolScope(
      tools: const <ToolKind>{ToolKind.selector},
      release: () {
        this._discardEffectPreview();
        wandSelection.reset();
      },
    ),
    ToolScope(
      tools: const <ToolKind>{ToolKind.fill},
      // Leaving the fill tool finalizes any live gradient-fill session
      // (implicit Apply — commit exactly one undo entry and clear), otherwise
      // just drops any lingering fill config.
      release: () => isGradientPreviewActive ? applyGradientPreview() : fillModel.clear(),
      // Start the GPU readback before the first canvas tap.
      enter: () => unawaited(getSelectedLayerFillImageData(sampleAllLayers: selectorModel.allLayers)),
    ),
    ToolScope(
      tools: const <ToolKind>{ToolKind.smudge, ToolKind.blurBrush},
      // The smudge source cache is a large CPU buffer, rebuilt on the next
      // stroke's first commit.
      release: pixelBrushSession.clearSourceCache,
    ),
  ];

  /// Sets the selected action.
  set selectedTool(ToolKind value) {
    final bool selectedActionChanged = value != _selectedTool;

    // Picking any tool cancels an armed paint-mode effect brush, so only one
    // gesture tool is ever active — a stroke is never ambiguous.
    final bool wasEffectBrushArmed = effectBrushModel.effect != null;
    if (wasEffectBrushArmed) {
      effectBrushModel.disarm();
    }

    // Switching tools exits eyedropper and layer-picker mode so pointer
    // interactions follow the new tool.
    if (selectedActionChanged) {
      isEyeDropShortcutActive = false;
      eyeDropPositionForBrush = null;
      eyeDropPositionForFill = null;
      layerPickerPosition = null;
    }

    if (value != ToolKind.selector) {
      _lastNonSelectorTool = value;
    }

    _selectedTool = value;

    for (final ToolScope scope in _toolScopes) {
      scope.apply(value);
    }

    if (selectedActionChanged || wasEffectBrushArmed) {
      _selectedActionNotifier.notifyListeners();
      repaintToolOptions();
    }

    update();
  }

  /// Gets the selected action.
  ToolKind get selectedTool => _selectedTool;

  //-------------------------
  // Line Weight

  /// Gets the active tool's brush size. Part of [SelectorGeometryHost].
  @override
  double get brushSize => preferences.brushSizeFor(this.activeTool);

  /// Sets the active tool's brush size; every other tool keeps its own.
  set brushSize(double value) {
    preferences.setBrushSizeFor(this.activeTool, value);
    this._showBrushSizePreview(value);
    updateWithToolOptions();
  }

  /// Gets the active pixel-brush intensity for the selected tool.
  double get brushIntensity {
    switch (_selectedTool) {
      case ToolKind.smudge:
        return preferences.smudgeIntensity;
      case ToolKind.blurBrush:
        return preferences.blurBrushIntensity;
      default:
        return AppEffects.defaultIntensity;
    }
  }

  /// Sets the active pixel-brush intensity for the selected tool.
  set brushIntensity(double value) {
    switch (_selectedTool) {
      case ToolKind.smudge:
        preferences.setSmudgeIntensity(value);
        break;
      case ToolKind.blurBrush:
        preferences.setBlurBrushIntensity(value);
        break;
      default:
        return;
    }
    updateWithToolOptions();
  }

  //-------------------------
  // Brush Style

  /// Gets the brush style.
  BrushStyle get brushStyle => preferences.brushStyle;

  /// Sets the brush style.
  set brushStyle(BrushStyle value) {
    preferences.setBrushStyle(value);
    if (value.isHatch) {
      this._prewarmHatchTiles();
    }
    updateWithToolOptions();
  }

  //-------------------------
  // Brush Color

  /// Gets the brush color.
  Color get brushColor => preferences.brushColor;

  /// Sets the brush color.
  set brushColor(Color value) {
    preferences.setBrushColor(value);
    layers.recentColors.record(value);
    updateWithToolOptions();
  }

  //-------------------------
  // Color for Fill

  /// Gets the fill color.
  Color get fillColor => preferences.fillColor;

  /// Sets the fill color.
  set fillColor(Color value) {
    preferences.setFillColor(value);
    layers.recentColors.record(value);
    updateWithToolOptions();
  }

  //-------------------------
  // Tolerance
  int _tolerance = AppDefaults.tolerance;

  /// Gets the tolerance.
  int get tolerance => _tolerance;

  /// Sets the tolerance.
  @override
  set tolerance(int value) {
    _tolerance = max(1, min(AppLimits.percentMax, value));
    updateWithFillOptions();
  }

  //-------------------------
  // Fill Widget

  /// Owns the live paint-bucket fill preview session (fill config, held
  /// preview action, render version). See [FillPreviewSession].
  final FillPreviewSession fillPreviewSession = FillPreviewSession();

  /// The fill model.
  FillModel get fillModel => fillPreviewSession.fillModel;

  /// The **held** fill preview action; owned by [FillPreviewSession]. See
  /// `updateSolidFillPreview` / `updateGradientPreview` / `commitFillPreview`.
  UserActionDrawing? get fillPreviewAction => fillPreviewSession.heldAction;

  /// Whether a live gradient-fill preview session is active. Only
  /// [FillModel.isVisible] gradient sessions set this; solid fills preview only
  /// during the pointer press and commit on release.
  bool get isGradientPreviewActive => fillPreviewSession.isGradientPreviewActive;

  /// Commits the held fill preview action (if any) as exactly one undoable
  /// action, then clears it. What is committed is exactly what the overlay shows
  /// (WYSIWYG); if nothing has been previewed yet, nothing is committed. Stays on
  /// the base class so the tool-switch setter, undo/redo, and the gesture handler
  /// can finalize without depending on the tools extension.
  void commitFillPreview() {
    final UserActionDrawing? rendered = fillPreviewSession.takeHeldAction();
    if (rendered != null) {
      recordExecuteDrawingActionToSelectedLayer(action: rendered);
    }
    repaintMainView();
  }

  /// Drops the held fill preview without recording anything.
  void clearFillPreview() {
    fillPreviewSession.clearHeldAction();
    repaintMainView();
  }

  /// Applies the live gradient-fill preview session, committing its held action
  /// and ending the session. Safe to call with no active session.
  void applyGradientPreview() {
    if (!fillModel.isVisible) {
      return;
    }
    commitFillPreview();
    fillModel.clear();
    update();
  }

  /// Discards the live gradient-fill preview session without recording any undo
  /// entry. Safe to call with no active session.
  void cancelGradientPreview() {
    if (!fillModel.isVisible && fillPreviewAction == null) {
      return;
    }
    clearFillPreview();
    fillModel.clear();
    update();
  }

  /// The shared style state for the text tool.
  late final TextToolState textToolState = TextToolState(
    size: preferences.brushSize,
    color: preferences.brushColor,
  );

  /// Applies a complete text-tool style snapshot and notifies listeners.
  void applyTextToolState(TextToolState value) {
    textToolState.size = value.size;
    textToolState.color = value.color;
    textToolState.fontFamily = value.fontFamily;
    textToolState.fontWeight = value.fontWeight;
    textToolState.fontStyle = value.fontStyle;
    textToolState.textAlign = value.textAlign;
    updateWithToolOptions();
  }

  /// Copies the style of [textObject] into the shared text tool state.
  void adoptTextToolStateFromObject(TextObject textObject) {
    applyTextToolState(TextToolState.fromTextObject(textObject));
  }

  //-------------------------
  bool isEyeDropShortcutActive = false;

  Offset? _lastPointerPosition;

  /// Gets the last known main-view pointer position.
  // ignore: unnecessary_getters_setters
  Offset? get lastPointerPosition => _lastPointerPosition;

  /// Sets the last known main-view pointer position.
  set lastPointerPosition(Offset? value) {
    _lastPointerPosition = value;
  }

  //-------------------------
  /// Screen position of the armed layer-picker puck, or null when the
  /// single-shot pick-layer mode is disarmed. See [armLayerPicker].
  Offset? _layerPickerPosition;

  /// Gets the armed layer-picker puck position.
  Offset? get layerPickerPosition => _layerPickerPosition;

  /// Sets the armed layer-picker puck position.
  set layerPickerPosition(Offset? value) {
    _repaintForPickPositionChange(_layerPickerPosition, value);
    _layerPickerPosition = value;
  }

  /// Schedules the repaints a pick-from-canvas position change needs: the tool
  /// options only when the gesture arms or disarms, the main view whenever the
  /// on-canvas loupe has to move.
  void _repaintForPickPositionChange(Offset? previous, Offset? next) {
    if ((previous == null) != (next == null)) {
      repaintToolOptions();
    }
    if (previous != next) {
      repaintMainView();
    }
  }

  //-------------------------
  Offset? _eyeDropPositionForBrush;

  /// The eye drop position for the brush.
  Offset? get eyeDropPositionForBrush => _eyeDropPositionForBrush;

  /// Sets the eye drop position for the brush.
  set eyeDropPositionForBrush(Offset? value) {
    _repaintForPickPositionChange(_eyeDropPositionForBrush, value);
    _eyeDropPositionForBrush = value;
  }

  //-------------------------
  /// The eye drop position for the fill.
  Offset? _eyeDropPositionForFill;

  /// Gets the eye drop position for the fill.
  Offset? get eyeDropPositionForFill => _eyeDropPositionForFill;

  /// Sets the eye drop position for the fill.
  set eyeDropPositionForFill(Offset? value) {
    _repaintForPickPositionChange(_eyeDropPositionForFill, value);
    _eyeDropPositionForFill = value;
  }

  //-------------------------
  // Selector

  /// The selector model.
  @override
  SelectorModel selectorModel = SelectorModel();

  /// Shapes the active selection (create, move, scale, resize, rotate).
  ///
  /// Composed rather than mixed in, so selection geometry stays testable
  /// against [SelectorGeometryHost] without building the whole provider.
  late final SelectorGeometryController selectorGeometry = SelectorGeometryController(this);

  /// Current canvas zoom. Part of [SelectorGeometryHost].
  @override
  double get canvasScale => layers.scale;

  /// Current viewport rotation in radians, clockwise-positive.
  double get canvasRotation => layers.rotation;

  /// Converts a screen-space drag delta into canvas space.
  /// Part of [SelectorGeometryHost].
  @override
  Offset canvasDeltaFromScreen(Offset screenDelta) => deltaToCanvas(screenDelta);

  /// Canvas width in pixels. Part of [SelectorGeometryHost].
  @override
  double get canvasWidth => layers.width;

  /// Canvas height in pixels. Part of [SelectorGeometryHost].
  @override
  double get canvasHeight => layers.height;

  /// Cancels any live effect preview, discarding the pending result.
  ///
  /// Declared on the class (not the effects extension) because
  /// [SelectorGeometryHost] requires it: selection changes must drop a preview
  /// that was captured against the old region.
  @override
  void cancelEffectPreview() {
    if (this._discardEffectPreview()) {
      updateWithToolOptions();
    }
  }

  /// Drops a queued magic-wand sample. Part of [SelectorGeometryHost].
  @override
  void cancelPendingWandRequest() => wandSelection.cancelPendingRequest();

  /// Queues a magic-wand sample. Part of [SelectorGeometryHost].
  @override
  void queueWandRequest({required Offset position, required bool sampleAllLayers}) {
    wandSelection.queueRequest(position: position, sampleAllLayers: sampleAllLayers);
    unawaited(_processPendingWandSelectionRequests());
  }

  /// Owns the floating transform/placement session state (transform overlay,
  /// prepared image placement, cross-layer lift). See [TransformSession].
  final TransformSession transformSession = TransformSession();

  /// The tool rail's role view of this provider.
  late final ToolRailPort toolRail = _AppToolRail(this);

  /// The top bar's viewport and whole-canvas commands.
  late final CanvasViewCommands viewCommands = _AppCanvasViewCommands(this);

  /// Runs duplicate, paste, layer-modify and transform sessions over
  /// [transformSession].
  late final TransformSessionController transformController = TransformSessionController(
    _AppTransformSessionHost(this),
    transformSession,
  );

  /// The prepared image placement state used by duplicate, paste, and layer modify sessions.
  ImagePlacementModel get imagePlacementModel => transformSession.imagePlacementModel;

  /// The transform model for perspective/skew operations.
  TransformModel get transformModel => transformSession.transformModel;

  /// Whether an interactive transform overlay is currently active.
  bool get hasActiveTransformOverlay => transformModel.isVisible;

  /// The effect preview model for live selection-effect intensity updates.
  final EffectPreviewModel effectPreviewModel = EffectPreviewModel();

  /// The layer the effect preview was started on, which it commits onto even
  /// when another one is selected meanwhile.
  LayerProvider? effectPreviewLayer;

  /// Pure image pipeline behind effect preview and commit.
  ///
  /// Composed rather than inherited so the effect maths stays testable on its
  /// own and this provider keeps only the session lifecycle.
  final SelectionEffectRenderer effectRenderer = const SelectionEffectRenderer();

  /// The paint-mode state for brushing an Adjust effect onto the canvas.
  final EffectBrushModel effectBrushModel = EffectBrushModel();

  /// The on-canvas quick menu (recent tools, colors, size puck).
  final QuickMenuModel quickMenuModel = QuickMenuModel();

  /// Symmetry painting: whether and how strokes are mirrored.
  final SymmetryModel symmetryModel = SymmetryModel();

  /// The ruler: a straightedge on the canvas that strokes started beside it
  /// follow.
  final RulerModel rulerModel = RulerModel();

  /// The floating picture to look at and pick colors from while painting.
  final ReferenceWindowModel referenceWindow = ReferenceWindowModel();

  /// Invalidates stale async effect preview renders.
  final StaleRequestGuard effectPreviewRequests = StaleRequestGuard();

  /// Owns the magic-wand selection request queue and rasterized source cache.
  final WandSelectionManager wandSelection = WandSelectionManager();

  /// Rasterizes the pixels the wand and paint bucket sample from.
  ///
  /// Composed over [wandSelection]'s cache so sampling stays independent of the
  /// selection state it eventually feeds.
  late final WandSourceSampler wandSourceSampler = WandSourceSampler(wandSelection);

  /// Owns the in-progress pixel-brush/effect stroke and smudge source cache.
  final PixelBrushStrokeSession pixelBrushSession = PixelBrushStrokeSession();

  /// Owns the in-progress "All layers" eraser stroke.
  final CrossLayerEraserStroke crossLayerEraser = CrossLayerEraserStroke();

  /// The selected text object.
  TextObject? selectedTextObject;

  /// Sets the active fill mode and rebuilds tool options.
  void setFillMode(FillMode value) {
    fillModel.mode = value;
    updateWithFillOptions();
  }

  /// Sets whether flood fill should render as a halftone pattern.
  void setFillHalftoneEnabled(bool value) {
    fillModel.halftoneEnabled = value;
    updateWithFillOptions();
  }

  /// Sets the maximum halftone dot size percentage.
  void setFillHalftoneMaxDotSizePercent(int value) {
    fillModel.halftoneMaxDotSizePercent = value;
    updateWithFillOptions();
  }

  /// Sets the active selector mode and rebuilds tool options.
  void setSelectorMode(SelectorMode value) {
    selectorModel.mode = value;
    updateWithToolOptions();
  }

  /// Whether the Edge Detection (magic wand) selector is the active tool.
  ///
  /// Gates wand-only affordances such as the canvas tolerance control and the
  /// crosshair cursor.
  bool get isWandSelectionActive => selectedTool == ToolKind.selector && selectorModel.mode == SelectorMode.wand;

  /// Sets the active selector math mode and rebuilds tool options.
  void setSelectorMath(SelectorMath value) {
    selectorModel.math = value;
    updateWithToolOptions();
  }

  /// Sets the shared text-tool font size.
  void setTextToolSize(double value) {
    textToolState.size = value;
    updateWithToolOptions();
  }

  /// Sets the shared text-tool color.
  void setTextToolColor(Color value) {
    textToolState.color = value;
    updateWithToolOptions();
  }

  //=============================================================================
  /// Notifies all listeners that the model has been updated.
  /// This method should be called whenever the state of the model changes
  /// to ensure that any UI components observing the model are updated.
  @override
  void update() {
    notifyListeners();
  }

  /// Repaints the tool-options chrome, then notifies the full app shell.
  void updateWithToolOptions() {
    repaintToolOptions();
    update();
  }
}
