import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/providers/app_provider.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Size _canvasSize = Size(80, 64);
const Rect _selection = Rect.fromLTWH(10, 10, 20, 20);
const Offset _move = Offset(30, 0);
const Offset _inSelection = Offset(20, 20);
const Offset _inMovedSelection = Offset(50, 20);
const Color _artworkColor = Color(0xFFCC4422);
const Color _otherColor = Color(0xFF2244CC);
const Color _empty = Color(0x00000000);
const double _artworkOpacity = 0.5;

/// Starts a floating edit of the selected layer, which another then confirms.
typedef _Step = Future<void> Function(AppProvider app);

/// Every edit that floats over the canvas, with the layers panel in reach,
/// until it is applied to the layer it was started on.
final Map<String, ({_Step start, _Step confirm})> _edits = <String, ({_Step start, _Step confirm})>{
  'a transform': (
    start: (AppProvider app) async {
      await app.startTransform();
      app.transformModel.moveAll(_move);
    },
    confirm: (AppProvider app) => app.confirmTransform(),
  ),
  'a duplicate on the same layer': (
    start: (AppProvider app) => app.regionDuplicateMove(_move, onNewLayer: false),
    confirm: (AppProvider app) => app.confirmTransform(),
  ),
  'an effect': (
    start: (AppProvider app) => app.startEffectPreview(SelectionEffect.grayscale, strength: 1),
    confirm: (AppProvider app) => app.confirmEffectPreview(),
  ),
};

/// An editor with a translucent "Artwork" layer, selected, over an "Other" one.
Future<({AppProvider app, LayerProvider artwork, LayerProvider other})> _editor() async {
  final AppProvider app = AppProvider(preferences: await createTestPreferences());
  app.layers
    ..clear()
    ..size = _canvasSize
    ..addWhiteBackgroundLayer();
  final LayerProvider other = app.layers.addTop(name: 'Other');
  final LayerProvider artwork = app.layers.addTop(name: 'Artwork')..opacity = _artworkOpacity;
  fillLayerRect(other, _selection, _otherColor);
  fillLayerRect(artwork, _selection, _artworkColor);
  app.layers.selectLayerIfPresent(artwork);
  app.selectorModel.replacePath(Path()..addRect(_selection));
  app.undoProvider.clear();
  addTearDown(() {
    cancelThumbnailRebuilds(app.layers);
    artwork.cancelPendingThumbnailRebuild();
  });
  return (app: app, artwork: artwork, other: other);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  _edits.forEach((String name, ({_Step start, _Step confirm}) edit) {
    test('$name lands on its own layer when another is selected meanwhile', () async {
      final (:AppProvider app, :LayerProvider artwork, :LayerProvider other) = await _editor();
      final int artworkActions = artwork.actionStack.length;
      final int otherActions = other.actionStack.length;

      await edit.start(app);
      app.layers.selectLayerIfPresent(other);
      await edit.confirm(app);

      expect(app.layers.selectedLayer, same(artwork));
      expect(artwork.actionStack.length, greaterThan(artworkActions));
      expect(other.actionStack.length, otherActions);
      expect(await layerColorAt(app.layers, other, _inSelection), isColorNear(_otherColor));

      await app.undoAction();
      expect(artwork.actionStack.length, artworkActions);
      expect(other.actionStack.length, otherActions);
    });

    test('$name follows its layer when the layers are reordered meanwhile', () async {
      final (:AppProvider app, :LayerProvider artwork, :LayerProvider other) = await _editor();
      final int artworkActions = artwork.actionStack.length;
      final int otherActions = other.actionStack.length;

      await edit.start(app);
      app.layers.reorderLayer(fromIndex: app.layers.getLayerIndex(other), toIndex: 0);
      await edit.confirm(app);

      expect(artwork.actionStack.length, greaterThan(artworkActions));
      expect(other.actionStack.length, otherActions);
    });

    test('$name is dropped when its layer is deleted meanwhile', () async {
      final (:AppProvider app, :LayerProvider artwork, :LayerProvider other) = await _editor();
      final int otherActions = other.actionStack.length;

      await edit.start(app);
      app.layers.remove(artwork);
      final int layerCount = app.layers.length;
      await edit.confirm(app);

      expect(app.layers.length, layerCount);
      expect(other.actionStack.length, otherActions);
      expect(app.undoProvider.canUndo, isFalse);
      expect(app.hasActiveTransformOverlay, isFalse);
      expect(app.effectPreviewModel.isVisible, isFalse);
    });
  });

  test('a transform moves the pixels of its own layer', () async {
    final (:AppProvider app, :LayerProvider artwork, :LayerProvider other) = await _editor();

    await app.startTransform();
    app.transformModel.moveAll(_move);
    app.layers.selectLayerIfPresent(other);
    await app.confirmTransform();

    artwork.opacity = 1;
    expect(await layerColorAt(app.layers, artwork, _inSelection), isColorNear(_empty));
    expect(await layerColorAt(app.layers, artwork, _inMovedSelection), isColorNear(_artworkColor));
    expect(await layerColorAt(app.layers, other, _inMovedSelection), isColorNear(_empty));
  });

  test('a duplicate on the same layer keeps showing the opacity of that layer', () async {
    final (:AppProvider app, artwork: _, :LayerProvider other) = await _editor();

    await app.regionDuplicateSameLayer();
    app.layers.selectLayerIfPresent(other);

    expect(app.transformController.previewOpacity, _artworkOpacity);
    app.cancelTransform();
  });
}
