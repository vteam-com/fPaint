import 'dart:ui' as ui;

import 'package:fpaint/models/layer_state_snapshot.dart';

/// Describes how a placed image should be committed.
enum ImagePlacementCommitMode {
  newLayer,
  selectedLayer,
  replaceLayer,
}

/// Captures the original state of a layer while its content is floating.
class ImagePlacementLayerRestoreState {
  /// Creates an [ImagePlacementLayerRestoreState].
  const ImagePlacementLayerRestoreState({
    required this.layerIndex,
    required this.layerState,
  });

  /// The layer index that should receive the committed placement.
  final int layerIndex;

  /// The layer's captured content state to restore on cancel or undo.
  final LayerStateSnapshot layerState;

  /// The textures an undo record built on this state can resurrect:
  /// [committed] (what its forward adds) plus every image a restore of
  /// [layerState] reintroduces. Listing them as the record's retained images
  /// keeps them alive until the record leaves history.
  List<ui.Image> retainedImagesWith(ui.Image committed) => <ui.Image>[committed, ...layerState.images];
}
