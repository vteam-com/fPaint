import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/smudge_helper.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/providers/app_provider.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Size _canvasSize = Size(80, 64);
const Rect _opaqueArea = Rect.fromLTWH(0, 0, 40, 40);
const Rect _translucentArea = Rect.fromLTWH(30, 20, 30, 30);
const Rect _selection = Rect.fromLTWH(10, 8, 40, 40);
const Offset _inOpaqueArea = Offset(20, 14);
const Offset _strokeEnd = Offset(56, 30);
const Color _opaqueColor = Color(0xFFCC4422);
const Color _translucentColor = Color(0x802244CC);
const double _layerOpacity = 0.5;
const double _brushSize = 16;
const double _effectStrength = 0.8;

/// Every edit that reads a layer's pixels and writes them back to that layer.
final Map<String, Future<void> Function(AppProvider app)> _edits = <String, Future<void> Function(AppProvider app)>{
  'resizing the image': (AppProvider app) => app.layers.resizeImage(40, 32),
  'cropping': (AppProvider app) {
    _select(app);
    return app.crop();
  },
  'an effect on the whole layer': _applyEffect,
  'an effect on a selection': (AppProvider app) {
    _select(app);
    return _applyEffect(app);
  },
  'painting an effect': (AppProvider app) => app.commitEffectBrushStroke(
    effect: SelectionEffect.grayscale,
    strength: _effectStrength,
    size: _brushSize,
    strokePoints: <Offset>[_inOpaqueArea, _strokeEnd],
    strokeBounds: Rect.fromPoints(_inOpaqueArea, _strokeEnd),
    brushSize: _brushSize,
    clipPath: null,
  ),
  for (final PixelBrushMode mode in PixelBrushMode.values)
    'the ${mode.name} brush': (AppProvider app) {
      app.brushSize = _brushSize;
      app.startPixelBrushStroke(_inOpaqueArea, mode);
      app.extendPixelBrushStroke(_strokeEnd);
      return app.commitPixelBrushGesture();
    },
  'flipping a selection': (AppProvider app) {
    _select(app);
    return app.flipCanvasHorizontal('flip');
  },
  'rotating a selection': (AppProvider app) {
    _select(app);
    return app.rotateSelection90('rotate');
  },
  'transforming a selection': (AppProvider app) async {
    _select(app);
    await app.startTransform();
    await app.confirmTransform();
  },
  'transforming a selection of all layers': (AppProvider app) async {
    app.selectorModel.allLayers = true;
    _select(app);
    await app.startTransform();
    await app.confirmTransform();
  },
  'modifying the layer': (AppProvider app) async {
    await app.modifySelectedLayer();
    await app.confirmLayerModifySession();
  },
  'duplicating a selection on the same layer': (AppProvider app) async {
    _select(app);
    await app.regionDuplicateSameLayer();
    app.transformModel.moveAll(const Offset(8, 8));
    await app.confirmTransform();
  },
};

/// Selects [_selection].
void _select(AppProvider app) => app.selectorModel.replacePath(Path()..addRect(_selection));

/// Applies an effect to the selection, or to the whole layer without one.
Future<void> _applyEffect(AppProvider app) async {
  await app.startEffectPreview(SelectionEffect.grayscale, strength: _effectStrength);
  await app.confirmEffectPreview();
}

/// An editor whose selected layer, of [opacity], holds opaque, translucent and
/// empty areas, over a white background.
Future<AppProvider> _editorWithLayer({required double opacity}) async {
  final AppProvider app = AppProvider(preferences: await createTestPreferences());
  app.layers
    ..clear()
    ..size = _canvasSize
    ..addWhiteBackgroundLayer();
  final LayerProvider layer = app.layers.addTop(name: 'Artwork')..opacity = opacity;
  app.layers.selectedLayerIndex = app.layers.getLayerIndex(layer);
  fillLayerRect(layer, _opaqueArea, _opaqueColor);
  fillLayerRect(layer, _translucentArea, _translucentColor);
  app.undoProvider.clear();
  addTearDown(() => cancelThumbnailRebuilds(app.layers));
  return app;
}

/// The pixels the selected layer of [app] holds, whatever its opacity.
Future<Uint8List> _ownPixels(AppProvider app) {
  final LayerProvider layer = app.layers.selectedLayer..opacity = 1;
  return pixelsOf(layer.toImageForStorage(app.layers.size));
}

/// The color of [image], which stays its owner's, at the top left pixel.
Future<Color> _firstColorOf(ui.Image image) async {
  final Uint8List pixels = await pixelsOf(image.clone());
  return Color.fromARGB(pixels[3], pixels[0], pixels[1], pixels[2]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A layer's opacity applies when it is shown. An edit that wrote it into the
  // pixels too would fade the layer a little more every time.
  _edits.forEach((String name, Future<void> Function(AppProvider app) edit) {
    test('$name gives a translucent layer the same pixels as an opaque one', () async {
      final AppProvider opaque = await _editorWithLayer(opacity: 1);
      await edit(opaque);

      final AppProvider translucent = await _editorWithLayer(opacity: _layerOpacity);
      await edit(translucent);

      expect(translucent.layers.selectedLayer.opacity, _layerOpacity);
      final Uint8List edited = await _ownPixels(translucent);
      expect(edited, await _ownPixels(opaque));
      expect(edited.any((int channel) => channel != 0), isTrue);
    });
  });

  test('duplicating a translucent selection to a new layer keeps its look', () async {
    final AppProvider app = await _editorWithLayer(opacity: _layerOpacity);
    _select(app);
    await app.regionDuplicate();
    await app.confirmTransform();

    final LayerProvider duplicate = app.layers.selectedLayer;
    expect(duplicate.name, isNot('Artwork'));
    expect(duplicate.opacity, 1);
    expect(
      await layerColorAt(app.layers, duplicate, _inOpaqueArea),
      isColorNear(_opaqueColor.withValues(alpha: _layerOpacity)),
    );
  });

  test('copying a translucent selection keeps its look', () async {
    final AppProvider app = await _editorWithLayer(opacity: _layerOpacity);
    _select(app);
    await app.regionCopy();

    final ui.Image copied = (await getImageFromClipboard())!;
    expect(await _firstColorOf(copied), isColorNear(_opaqueColor.withValues(alpha: _layerOpacity)));
    copied.dispose();
  });

  test('a floating image is shown with the opacity it will have once placed', () async {
    final AppProvider app = await _editorWithLayer(opacity: _layerOpacity);
    double shownOpacity() => app.transformController.previewOpacity;

    _select(app);
    await app.startTransform();
    expect(await _firstColorOf(app.transformModel.sourceImage!), isColorNear(_opaqueColor));
    expect(shownOpacity(), _layerOpacity);
    app.cancelTransform();

    await app.modifySelectedLayer();
    expect(shownOpacity(), _layerOpacity);
    app.cancelTransform();

    _select(app);
    await app.regionDuplicateSameLayer();
    expect(shownOpacity(), _layerOpacity);
    app.cancelTransform();

    _select(app);
    await app.regionDuplicate();
    expect(shownOpacity(), 1, reason: 'the copy already holds the opacity');
    app.cancelTransform();
  });

  test('a transform of all layers shows them as they look on the canvas', () async {
    final AppProvider app = await _editorWithLayer(opacity: _layerOpacity);
    app.selectorModel.allLayers = true;
    _select(app);
    await app.startTransform();

    expect(app.transformController.previewOpacity, 1);
    expect(
      await _firstColorOf(app.transformModel.sourceImage!),
      isColorNear(await compositeColorAt(app.layers, _selection.topLeft)),
    );
    app.cancelTransform();
  });

  test('merging a translucent layer down keeps its look', () async {
    final AppProvider app = await _editorWithLayer(opacity: _layerOpacity);
    final Color before = await compositeColorAt(app.layers, _inOpaqueArea);
    app.layers.mergeLayers(0, 1);

    expect(app.layers.length, 1);
    expect(await compositeColorAt(app.layers, _inOpaqueArea), isColorNear(before));
  });
}
