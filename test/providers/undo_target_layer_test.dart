import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/smudge_helper.dart';
import 'package:fpaint/models/image_placement_layer_restore_state.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/providers/app_provider.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Size _canvasSize = Size(80, 64);
const Rect _area = Rect.fromLTWH(10, 10, 40, 40);
const Offset _strokeStart = Offset(20, 20);
const Offset _strokeEnd = Offset(56, 30);
const Offset _move = Offset(8, 8);
const Color _artworkColor = Color(0xFFCC4422);
const Color _otherColor = Color(0xFF2244CC);
const double _brushSize = 16;

/// Every kind of edit of the selected layer that undo pops or restores.
final Map<String, Future<void> Function(AppProvider app)> _edits = <String, Future<void> Function(AppProvider app)>{
  'painting': (AppProvider app) async => _paint(app, _otherColor),
  'erasing a selection': (AppProvider app) async {
    _select(app);
    app.regionErase();
  },
  'a transform': (AppProvider app) async {
    _select(app);
    await app.startTransform();
    app.transformModel.moveAll(_move);
    await app.confirmTransform();
  },
  'a duplicate on the same layer': (AppProvider app) async {
    _select(app);
    await app.regionDuplicateMove(_move, onNewLayer: false);
    await app.confirmTransform();
  },
  'painting an effect': (AppProvider app) => app.commitEffectBrushStroke(
    effect: SelectionEffect.grayscale,
    strength: 1,
    size: _brushSize,
    strokePoints: <Offset>[_strokeStart, _strokeEnd],
    strokeBounds: Rect.fromPoints(_strokeStart, _strokeEnd),
    brushSize: _brushSize,
    clipPath: null,
  ),
  'smudging': (AppProvider app) {
    app.brushSize = _brushSize;
    app.startPixelBrushStroke(_strokeStart, PixelBrushMode.smudge);
    app.extendPixelBrushStroke(_strokeEnd);
    return app.commitPixelBrushGesture();
  },
};

void _select(AppProvider app) => app.selectorModel.replacePath(Path()..addRect(_area));

void _paint(AppProvider app, Color color) =>
    app.recordExecuteDrawingActionToSelectedLayer(action: rectFill(_area, color));

Future<AppProvider> _editor() async {
  final AppProvider app = AppProvider(preferences: await createTestPreferences());
  app.layers
    ..clear()
    ..size = _canvasSize
    ..addWhiteBackgroundLayer();
  app.undoProvider.clear();
  addTearDown(() => cancelThumbnailRebuilds(app.layers));
  return app;
}

/// An editor with an "Artwork" layer, selected, over an "Other" one, each
/// already holding one fill.
Future<({AppProvider app, LayerProvider artwork, LayerProvider other})> _editorWithLayers() async {
  final AppProvider app = await _editor();
  final LayerProvider other = app.layers.addTop(name: 'Other');
  final LayerProvider artwork = app.layers.addTop(name: 'Artwork');
  fillLayerRect(other, _area, _otherColor);
  fillLayerRect(artwork, _area, _artworkColor);
  app.layers.selectLayerIfPresent(artwork);
  return (app: app, artwork: artwork, other: other);
}

Future<ui.Image> _solidImage() {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Offset.zero & _area.size, ui.Paint()..color = _artworkColor);
  return recorder.endRecording().toImage(_area.width.toInt(), _area.height.toInt());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  _edits.forEach((String name, Future<void> Function(AppProvider app) edit) {
    for (final (String change, void Function(AppProvider app, LayerProvider other) apply)
        in <(String, void Function(AppProvider app, LayerProvider other))>[
          (
            'another layer is selected',
            (AppProvider app, LayerProvider other) => app.layers.selectLayerIfPresent(other),
          ),
          (
            'the layers are reordered',
            (AppProvider app, LayerProvider other) =>
                app.layers.reorderLayer(fromIndex: app.layers.getLayerIndex(other), toIndex: 0),
          ),
        ]) {
      test('undo and redo of $name stay on its layer after $change', () async {
        final (:AppProvider app, :LayerProvider artwork, :LayerProvider other) = await _editorWithLayers();
        final List<Object> artworkBefore = List<Object>.of(artwork.actionStack);
        final List<Object> otherBefore = List<Object>.of(other.actionStack);

        await edit(app);
        final int editedCount = artwork.actionStack.length;
        expect(editedCount, greaterThan(artworkBefore.length));

        apply(app, other);
        await app.undoAction();
        expect(artwork.actionStack, artworkBefore);
        expect(other.actionStack, otherBefore);

        app.layers.selectLayerIfPresent(other);
        await app.redoAction();
        expect(artwork.actionStack.length, editedCount);
        expect(other.actionStack, otherBefore);
      });
    }
  });

  test('strokes on a new layer come back with it', () async {
    final AppProvider app = await _editor();
    app.layers.addLayerAbove(undoName: 'add');
    final LayerProvider added = app.layers.selectedLayer;
    _paint(app, _artworkColor);

    await app.undoAction();
    await app.undoAction();
    expect(app.layers.length, 1);
    await app.redoAction();
    await app.redoAction();

    expect(app.layers.length, 2);
    expect(app.layers.selectedLayer, same(added));
    expect(await layerColorAt(app.layers, added, _strokeStart), isColorNear(_artworkColor));
  });

  test('undoing an added layer removes that layer after the layers are reordered', () async {
    final (:AppProvider app, :LayerProvider artwork, :LayerProvider other) = await _editorWithLayers();
    app.layers.addLayerAbove(undoName: 'add');
    final LayerProvider added = app.layers.selectedLayer;

    app.layers.reorderLayer(fromIndex: app.layers.getLayerIndex(added), toIndex: app.layers.getLayerIndex(other));
    await app.undoAction();

    expect(app.layers.list, isNot(contains(added)));
    expect(app.layers.list, containsAll(<LayerProvider>[artwork, other]));
    expect(app.layers.selectedLayer, same(artwork));
  });

  group('a pasted layer', () {
    Future<({AppProvider app, LayerProvider pasted, ui.Image image})> pasteImage() async {
      final AppProvider app = await _editor();
      await app.transformController.beginPaste(await _solidImage());
      await app.confirmTransform();
      final LayerProvider pasted = app.layers.selectedLayer;
      expect(app.imagePlacementModel.commitMode, ImagePlacementCommitMode.newLayer);
      return (app: app, pasted: pasted, image: pasted.actionStack.single.image!);
    }

    test('comes back with the strokes painted on it', () async {
      final (:AppProvider app, :LayerProvider pasted, :ui.Image image) = await pasteImage();
      _paint(app, _otherColor);

      await app.undoAction();
      await app.undoAction();
      expect(app.layers.list, isNot(contains(pasted)));
      expect(image.debugDisposed, isFalse);
      await app.redoAction();
      await app.redoAction();

      expect(app.layers.selectedLayer, same(pasted));
      expect(pasted.actionStack, hasLength(2));
      expect(await layerColorAt(app.layers, pasted, _strokeStart), isColorNear(_otherColor));
    });

    test('frees its image once it can no longer come back', () async {
      final (:AppProvider app, pasted: _, :ui.Image image) = await pasteImage();

      await app.undoAction();
      expect(image.debugDisposed, isFalse);
      _paint(app, _otherColor);

      expect(image.debugDisposed, isTrue);
    });
  });
}
