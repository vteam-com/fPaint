part of 'app_provider.dart';

/// Canvas viewport operations: pan, zoom, scale, coordinate conversion,
/// rotation, flipping, and document lifecycle.
extension AppProviderCanvas on AppProvider {
  /// Clears the canvas.
  void canvasClear(Size size) {
    layers.clear();
    layers.size = size;
    layers.addWhiteBackgroundLayer();
    layers.selectedLayerIndex = 0;
    resetView();
  }

  /// The current canvas-to-screen viewport transform (pan, zoom and rotation).
  ///
  /// Rebuilt only when a viewport field changes, so the precomputed inverse is
  /// reused across the many [toCanvas] calls a single stroke makes.
  ViewportTransform get viewportTransform {
    final ViewportTransform? cached = cachedViewportTransform;
    if (cached != null &&
        cached.offset == canvasOffset &&
        cached.scale == layers.scale &&
        cached.rotation == layers.rotation) {
      return cached;
    }
    final ViewportTransform rebuilt = ViewportTransform(
      offset: canvasOffset,
      scale: layers.scale,
      rotation: layers.rotation,
    );
    cachedViewportTransform = rebuilt;
    return rebuilt;
  }

  /// Converts a screen point to a canvas point.
  Offset toCanvas(Offset point) => viewportTransform.toCanvas(point);

  /// Converts a canvas point to a screen point.
  Offset fromCanvas(Offset point) => viewportTransform.toScreen(point);

  /// Converts a screen-space drag delta into canvas space.
  ///
  /// Unlike a point, a delta must not be translated — and once the viewport is
  /// rotated it must be rotated too, not merely divided by the zoom.
  Offset deltaToCanvas(Offset delta) => viewportTransform.deltaToCanvas(delta);

  /// Applies a scale to the canvas.
  void applyScaleToCanvas({
    required double scaleDelta,
    ui.Offset? anchorPoint,
    bool notifyListener = true,
    bool notifyViewport = false,
  }) {
    _changeViewportAbout(
      anchorPoint,
      () => layers.scale = layers.scale * scaleDelta,
      notifyListener: notifyListener,
      notifyViewport: notifyViewport,
    );
  }

  /// Applies a rotation delta to the viewport, keeping [anchorPoint] fixed.
  ///
  /// A pure view change: no pixel is altered and nothing enters the undo stack.
  /// The canvas point under the user's fingers stays under their fingers, using
  /// the same before/after correction [applyScaleToCanvas] performs for zoom.
  void applyRotationToCanvas({
    required double rotationDelta,
    ui.Offset? anchorPoint,
    bool notifyListener = true,
    bool notifyViewport = false,
  }) {
    if (rotationDelta == 0) {
      return;
    }

    _changeViewportAbout(
      anchorPoint,
      () => layers.rotation = layers.rotation + rotationDelta,
      notifyListener: notifyListener,
      notifyViewport: notifyViewport,
    );
  }

  /// Applies [changeView] (a zoom or rotation) while keeping the canvas point
  /// under [anchorPoint] fixed on screen, and carries the screen-space gradient
  /// handles along with the view.
  ///
  /// The correction is made in screen space: translate by however far the
  /// anchored canvas point drifted. A canvas-space delta scaled by the zoom
  /// would ignore the rotation, so a rotated view would slide while zooming.
  void _changeViewportAbout(
    ui.Offset? anchorPoint,
    void Function() changeView, {
    required bool notifyListener,
    required bool notifyViewport,
  }) {
    final Offset? anchoredCanvasPoint = anchorPoint == null ? null : toCanvas(anchorPoint);

    for (final GradientPoint point in fillModel.gradientPoints) {
      point.offset = toCanvas(point.offset);
    }

    changeView();

    if (anchorPoint != null && anchoredCanvasPoint != null) {
      canvasOffset += anchorPoint - fromCanvas(anchoredCanvasPoint);
    }

    for (final GradientPoint point in fillModel.gradientPoints) {
      point.offset = fromCanvas(point.offset);
    }
    _notifyViewportChange(notifyListener: notifyListener, notifyViewport: notifyViewport);
  }

  /// Rebuilds listeners after a viewport change ([notifyListener]), or only
  /// repaints the viewport ([notifyViewport]) for high-rate gesture updates.
  void _notifyViewportChange({required bool notifyListener, required bool notifyViewport}) {
    if (notifyListener) {
      update();
    } else if (notifyViewport) {
      repaintViewport();
    }
  }

  /// Resets the viewport rotation to upright, keeping the view centred.
  void resetCanvasRotation({bool notifyListener = true}) {
    if (!layers.isRotated) {
      return;
    }
    rotateAboutCenter(-layers.rotation, notifyListener: notifyListener);
  }

  /// Zooms the viewport by [scaleDelta], keeping the canvas centre fixed on
  /// screen (keyboard and toolbar zoom, which have no pointer to anchor to).
  void zoomAboutCenter(double scaleDelta) {
    applyScaleToCanvas(scaleDelta: scaleDelta, anchorPoint: canvasCenter);
  }

  /// Rotates the viewport by [rotationDelta] radians, keeping the canvas
  /// centre fixed on screen.
  void rotateAboutCenter(double rotationDelta, {bool notifyListener = true}) {
    applyRotationToCanvas(
      rotationDelta: rotationDelta,
      anchorPoint: canvasCenter,
      notifyListener: notifyListener,
    );
  }

  /// Gets the center of the canvas in screen coordinates.
  Offset get canvasCenter => fromCanvas(
    Offset(layers.width / AppMath.pair, layers.height / AppMath.pair),
  );

  /// Pans the canvas.
  void canvasPan({
    required Offset offsetDelta,
    bool notifyListener = true,
    bool notifyViewport = false,
  }) {
    canvasOffset += offsetDelta;

    if (fillModel.isVisible) {
      fillModel.gradientPoints.forEach(
        (GradientPoint point) => point.offset += offsetDelta,
      );
    }
    _notifyViewportChange(notifyListener: notifyListener, notifyViewport: notifyViewport);
  }

  /// Centers the canvas within the part of the view that starts
  /// [containerLeft] pixels in.
  ///
  /// Fitting returns the view upright: the centring math below is axis-aligned,
  /// and "fit to window" is also the user's way out of an awkward angle.
  void canvasFitToContainer({
    required double containerWidth,
    required double containerHeight,
    double containerLeft = 0,
  }) {
    layers.rotation = 0;

    final double scaleX = containerWidth / layers.width;
    final double scaleY = containerHeight / layers.height;
    final double targetScale = min(scaleX, scaleY) * AppVisual.fitToContainerScale;
    final double adjustedScale = targetScale / layers.scale;

    applyScaleToCanvas(
      scaleDelta: adjustedScale,
      anchorPoint: canvasOffset,
      notifyListener: false,
    );

    final double offsetX =
        containerLeft + ((containerWidth - (layers.width * layers.scale)) / AppMath.pair) - canvasOffset.dx;
    final double offsetY = ((containerHeight - (layers.height * layers.scale)) / AppMath.pair) - canvasOffset.dy;
    final Offset offsetDelta = Offset(offsetX, offsetY);

    canvasPan(offsetDelta: offsetDelta, notifyListener: false);
  }

  /// Whether the live viewport-rotation angle readout should be shown.
  bool get isViewportRotationFeedbackVisible => _viewportRotationHud.isVisible;

  /// Shows the live viewport-angle readout for the current rotation.
  void showViewportRotationFeedback() => _viewportRotationHud.show(canvasRotation);

  /// Hides the live viewport-angle readout.
  void hideViewportRotationFeedback() => _viewportRotationHud.hide();

  /// Resets the view.
  void resetView() {
    canvasOffset = Offset.zero;
    layers.scale = 1;
    layers.rotation = 0;
    update();
  }

  /// Gets whether the canvas resize lock aspect ratio is enabled.
  bool get canvasResizeLockAspectRatio => layers.canvasResizeLockAspectRatio;

  /// Sets whether the canvas resize lock aspect ratio is enabled.
  set canvasResizeLockAspectRatio(bool value) {
    layers.canvasResizeLockAspectRatio = value;
    update();
  }

  /// Creates a new document from an image in the clipboard.
  ///
  /// Completes with `true` once the new canvas holds the clipboard image, or
  /// `false` when the clipboard has no decodable image (the current document
  /// is then left untouched). UI entry points should go through
  /// `newDocumentFromClipboardGuarded`, which confirms discarding unsaved work
  /// and fits the new canvas to the view.
  Future<bool> newDocumentFromClipboardImage() async {
    final ui.Image? clipboardImage = await getImageFromClipboard();
    if (clipboardImage == null) {
      return false;
    }
    final double width = clipboardImage.width.toDouble();
    final double height = clipboardImage.height.toDouble();
    final Size newCanvasSize = Size(width, height);
    canvasClear(newCanvasSize);
    layers.selectedLayer.addImage(imageToAdd: clipboardImage);
    update();
    return true;
  }

  /// Resamples every layer to [width] × [height] (see
  /// [LayersProviderImageResize.resizeImage]).
  ///
  /// Any selection is dropped once the size actually changes: its path was
  /// authored against the old pixel grid and no longer maps onto the content.
  Future<void> resizeImage(int width, int height) async {
    cancelEffectPreview();
    final Size before = layers.size;
    await layers.resizeImage(width, height);
    if (layers.size != before && selectorModel.isVisible) {
      selectorModel.clear();
      repaintToolOptions();
    }
    update();
  }

  /// Rotates 90 degrees clockwise.
  ///
  /// When a selection exists, only the selected region on the active layer
  /// is rotated.  Otherwise the entire canvas (all layers) is rotated.
  Future<void> rotateCanvas90(String actionName) async {
    if (selectorModel.isVisible) {
      await rotateSelection90(actionName);
      update();
    } else {
      await layers.rotateCanvas90Clockwise(actionName);
      resetView();
    }
  }

  /// Flips horizontally (left ↔ right).
  ///
  /// When a selection exists, only the selected region on the active layer
  /// is flipped.  Otherwise the entire canvas (all layers) is flipped.
  Future<void> flipCanvasHorizontal(String actionName) => this._flipCanvasOrSelection(actionName, isHorizontal: true);

  /// Flips vertically (top ↔ bottom).
  ///
  /// When a selection exists, only the selected region on the active layer
  /// is flipped.  Otherwise the entire canvas (all layers) is flipped.
  Future<void> flipCanvasVertical(String actionName) => this._flipCanvasOrSelection(actionName, isHorizontal: false);

  /// Flips the selected region on the active layer when a selection exists,
  /// otherwise the entire canvas (all layers), on one axis.
  Future<void> _flipCanvasOrSelection(String actionName, {required bool isHorizontal}) async {
    if (selectorModel.isVisible) {
      await this._flipSelection(actionName, isHorizontal: isHorizontal);
    } else if (isHorizontal) {
      await layers.flipCanvasHorizontal(actionName);
    } else {
      await layers.flipCanvasVertical(actionName);
    }
    update();
  }
}
