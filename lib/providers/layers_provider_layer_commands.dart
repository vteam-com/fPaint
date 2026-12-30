part of 'layers_provider.dart';

/// Undoable layer-stack edits.
///
/// The raw list mutators on [LayersProvider] ([LayersProvider.remove],
/// [LayersProvider.insert]) record nothing; user-facing commands go through
/// these so every stack change lands in the shared undo history.
extension LayersProviderLayerCommands on LayersProvider {
  /// Inserts a new empty layer above [layer], or above the selected one when
  /// none is given, and selects it, as one undo entry named [undoName]. Undo
  /// removes it and restores the selection.
  void addLayerAbove({required String undoName, LayerProvider? layer}) {
    final int selectedIndexBefore = selectedLayerIndex;
    final int index = layer == null ? selectedIndexBefore : getLayerIndex(layer);

    undoProvider.executeAction(
      name: undoName,
      forward: () {
        final LayerProvider newLayer = insertAt(index);
        selectedLayerIndex = getLayerIndex(newLayer);
      },
      backward: () {
        removeByIndex(index);
        selectedLayerIndex = selectedIndexBefore;
      },
    );
  }

  /// Blends [layer] with the ones below it by [blendMode], as one undo entry
  /// named [undoName]. Records nothing when [layer] already blends that way.
  void setLayerBlendMode(LayerProvider layer, ui.BlendMode blendMode, {required String undoName}) {
    final ui.BlendMode blendModeBefore = layer.blendMode;
    if (blendMode == blendModeBefore) {
      return;
    }

    void apply(ui.BlendMode mode) {
      layer.blendMode = mode;
      // It changes the picture, so a cached composite must not be exported.
      layer.hasChanged = true;
      update();
    }

    undoProvider.executeAction(
      name: undoName,
      forward: () => apply(blendMode),
      backward: () => apply(blendModeBefore),
    );
  }

  /// Turns [layer]'s alpha lock on or off.
  void layersToggleAlphaLock(LayerProvider layer) {
    layer.preserveAlpha = !layer.preserveAlpha;
    update();
  }

  /// Clips [layer] to the one below it, or releases it.
  void layersToggleClipToBelow(LayerProvider layer) {
    layer.isClippedToBelow = !layer.isClippedToBelow;
    // It changes the picture, so a cached composite must not be exported.
    layer.hasChanged = true;
    update();
  }

  /// Removes [layer] from the stack as one undo entry named [undoName].
  ///
  /// Undo re-inserts the same instance at its original index, content
  /// intact, and restores the selection. The layer's textures are listed as
  /// retained images so they stay alive while the record can still bring the
  /// layer back, and are freed once it leaves history. Returns false,
  /// recording nothing, when [layer] is not in the stack.
  bool deleteLayer(LayerProvider layer, {required String undoName}) {
    final int index = getLayerIndex(layer);
    if (index < AppMath.zero) {
      return false;
    }
    final int selectedIndexBefore = selectedLayerIndex;

    undoProvider.executeAction(
      name: undoName,
      retainedImages: LayerStateSnapshot.imagesOf(layer.actionStack.followedBy(layer.redoStack)),
      forward: () {
        remove(layer);
        update();
      },
      backward: () {
        insert(index, layer);
        selectedLayerIndex = selectedIndexBefore;
        update();
      },
    );
    return true;
  }
}
