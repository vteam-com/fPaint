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
    final int index = getLayerIndex(layer ?? selectedLayer);
    executeLayerAddition(name: undoName, create: () => insertAt(index));
  }

  /// Records the insertion of the layer [create] returns as one undo entry
  /// named [name]. Undo takes that layer out and restores the selection.
  ///
  /// Redo puts the same instance back, not a new one: the later records in
  /// history hold on to the layer they edited. The textures it carries stay
  /// alive while the record can still bring it back. [onAdded] and [onRemoved]
  /// run at the end of each apply and undo.
  void executeLayerAddition({
    required String name,
    required LayerProvider Function() create,
    ui.VoidCallback? onAdded,
    ui.VoidCallback? onRemoved,
  }) {
    final LayerProvider selectedBefore = selectedLayer;
    final List<ui.Image> retained = <ui.Image>[];
    LayerProvider? addedLayer;
    int index = AppMath.zero;

    void retainImagesOf(LayerProvider layer) {
      final Set<ui.Image> images = <ui.Image>{...retained, ...layer.captureSnapshot().images};
      retained
        ..clear()
        ..addAll(images);
    }

    undoProvider.executeAction(
      name: name,
      retainedImages: retained,
      forward: () {
        final LayerProvider? removedLayer = addedLayer;
        if (removedLayer == null) {
          retainImagesOf(addedLayer = create());
        } else {
          insert(index, removedLayer);
          selectLayerIfPresent(removedLayer);
          update();
        }
        onAdded?.call();
      },
      backward: () {
        final LayerProvider layer = addedLayer!;
        // It may have been moved, or edited beyond what history still undoes.
        index = getLayerIndex(layer);
        retainImagesOf(layer);
        removeByIndex(index);
        selectLayerIfPresent(selectedBefore);
        update();
        onRemoved?.call();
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
