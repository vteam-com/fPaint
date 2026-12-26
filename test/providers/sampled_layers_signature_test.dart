import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/sampled_layers_signature.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/layers_provider_test_helper.dart';

const String _extraLayerName = 'Extra';
const double _halfOpacity = 0.5;

void main() {
  group('sampledLayersSignature', () {
    test('single-layer sampling ignores the layers it does not read', () {
      final LayersProvider layers = createInitializedLayersProvider();
      layers.addTop(name: _extraLayerName);
      layers.selectedLayerIndex = 0;
      final int before = sampledLayersSignature(layers, allLayers: false);

      layers.get(1).isVisible = false;

      expect(sampledLayersSignature(layers, allLayers: false), before);
      expect(sampledLayersSignature(layers, allLayers: true), isNot(before));
    });

    test('single-layer sampling follows the selected layer', () {
      final LayersProvider layers = createInitializedLayersProvider();
      layers.addTop(name: _extraLayerName);
      layers.selectedLayerIndex = 0;
      final int before = sampledLayersSignature(layers, allLayers: false);

      layers.selectedLayer.opacity = _halfOpacity;

      expect(sampledLayersSignature(layers, allLayers: false), isNot(before));
    });
  });

  group('smudge source cache', () {
    late AppProvider appProvider;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final AppPreferences preferences = AppPreferences();
      await preferences.getPref();
      appProvider = AppProvider(preferences: preferences);
      appProvider.layers.addTop(name: _extraLayerName);
      appProvider.layers.selectedLayerIndex = 0;
      appProvider.pixelBrushSession.setSourceSignature(sampledLayersSignature(appProvider.layers, allLayers: false));
    });

    test('stays current when a layer smudge does not sample changes', () {
      expect(appProvider.isSmudgeSourceCacheCurrent, isTrue);

      // Smudge and blur read only the selected layer, so hiding another layer
      // must not force the multi-second readback the cache exists to avoid.
      appProvider.layers.get(1).isVisible = false;

      expect(appProvider.isSmudgeSourceCacheCurrent, isTrue);
    });

    test('goes stale when the sampled layer changes', () {
      appProvider.layers.selectedLayer.opacity = _halfOpacity;

      expect(appProvider.isSmudgeSourceCacheCurrent, isFalse);
    });
  });
}
