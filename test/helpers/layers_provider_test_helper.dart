import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/models/canvas_resize.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/undo_provider.dart';
import 'package:material_ui/material_ui.dart';

const Size _defaultTestCanvasSize = Size(800, 600);
const double _defaultTestCanvasScale = 1.0;

/// Creates a clean [LayersProvider] instance configured with the common test defaults.
LayersProvider createInitializedLayersProvider({
  Size size = _defaultTestCanvasSize,
  UndoProvider? undoProvider,
}) {
  final LayersProvider layersProvider = LayersProvider(undoProvider: undoProvider);
  layersProvider.clear();
  layersProvider.size = size;
  layersProvider.scale = _defaultTestCanvasScale;
  layersProvider.canvasResizeLockAspectRatio = true;
  layersProvider.canvasResizePosition = CanvasResizePosition.center;
  layersProvider.addWhiteBackgroundLayer();
  layersProvider.selectedLayerIndex = 0;
  layersProvider.clearHasChanged();
  // The tests dispose the images they put on layers, so a debounced thumbnail
  // render must not run once the test is over.
  addTearDown(() {
    for (final LayerProvider layer in layersProvider.list) {
      layer.cancelPendingThumbnailRebuild();
    }
  });
  return layersProvider;
}
