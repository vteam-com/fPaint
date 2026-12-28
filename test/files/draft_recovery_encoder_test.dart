import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/files/draft_recovery_encoder.dart';
import 'package:fpaint/providers/layers_provider.dart';

import '../helpers/layers_provider_test_helper.dart';

const Size _canvasSize = Size(32, 24);
const String _sketchLayerName = 'Sketch';
const double _sketchOpacity = 0.5;

void main() {
  test('a recovery draft restores the canvas size and layers', () async {
    final LayersProvider layers = createInitializedLayersProvider(size: _canvasSize);
    layers.addTop(name: _sketchLayerName).opacity = _sketchOpacity;
    final List<String> layerNames = layers.list.map((LayerProvider layer) => layer.name).toList();

    final LayersProvider restored = createInitializedLayersProvider();
    await restoreRecoveryDraft(restored, await createRecoveryDraft(layers));

    expect(restored.size, _canvasSize);
    expect(restored.list.map((LayerProvider layer) => layer.name), layerNames);
    expect(restored.list.first.opacity, closeTo(_sketchOpacity, 0.01));
    layers.dispose();
    restored.dispose();
  });
}
