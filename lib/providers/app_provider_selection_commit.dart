part of 'app_provider.dart';

/// Restores a previously captured selection state.
void restoreSelectionState(
  AppProvider appProvider,
  SelectionStateSnapshot selectionSnapshot,
) {
  appProvider.selectorModel.restore(selectionSnapshot);
  appProvider.repaintToolOptions();
}

/// Replaces the active selection with a rectangle matching [bounds].
void selectRectOnCanvas(AppProvider appProvider, Rect bounds) {
  appProvider.selectorModel.replacePath(Path()..addRect(bounds));
  appProvider.repaintToolOptions();
}

/// Commits a placed image as a new layer, selected-layer append, or layer
/// replacement with undo support.
void _commitPlacedImage(
  AppProvider appProvider, {
  required ui.Image image,
  required Offset offset,
  required ImagePlacementCommitMode commitMode,
  required ImagePlacementLayerRestoreState? layerRestoreState,
  SelectionStateSnapshot? selectionSnapshot,
  Rect? selectionBounds,
}) {
  final LayersProvider layers = appProvider.layers;

  void finishForward() {
    if (selectionBounds != null) {
      selectRectOnCanvas(appProvider, selectionBounds);
    }
    appProvider.update();
  }

  void finishBackward() {
    if (selectionSnapshot != null) {
      restoreSelectionState(appProvider, selectionSnapshot);
    }
    appProvider.update();
  }

  if (commitMode == ImagePlacementCommitMode.newLayer || layerRestoreState == null) {
    layers.executeLayerAddition(
      name: UndoRecordNames.paste,
      create: () => layers.addTop(name: AppDefaults.pastedLayerName)..addImage(imageToAdd: image, offset: offset),
      onAdded: finishForward,
      onRemoved: finishBackward,
    );
    return;
  }

  // Held by the record, so a replay finds it wherever it has moved since.
  final LayerProvider targetLayer = layers.get(layerRestoreState.layerIndex);
  if (targetLayer.isLocked) {
    appProvider.update();
    return;
  }

  appProvider.undoProvider.executeAction(
    name: UndoRecordNames.paste,
    // The pasted image, and the snapshot a modify/selected-layer undo restores,
    // must outlive any other record that drops them (e.g. a pixel-brush trim).
    retainedImages: layerRestoreState.retainedImagesWith(image),
    forward: () {
      layers.selectLayerIfPresent(targetLayer);
      if (commitMode == ImagePlacementCommitMode.replaceLayer) {
        targetLayer.replaceContentWithImage(image, offset: offset);
      } else {
        targetLayer.redoStack.clear();
        targetLayer.addImage(imageToAdd: image, offset: offset);
      }
      finishForward();
    },
    backward: () {
      layers.selectLayerIfPresent(targetLayer);
      targetLayer.restoreFromSnapshot(layerRestoreState.layerState);
      finishBackward();
    },
  );
}
