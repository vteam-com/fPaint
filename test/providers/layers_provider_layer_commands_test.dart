import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/undo_provider.dart';

const String _undoName = 'Layer command';
const String _topLayerName = 'Top';
const String _missingLayerName = 'Not in stack';

void main() {
  late UndoProvider undo;
  late LayersProvider layers;

  setUp(() {
    undo = UndoProvider();
    layers = LayersProvider(undoProvider: undo);
    layers.addTop(name: _topLayerName);
    undo.clear();
  });

  group('deleteLayer', () {
    test('removes the layer as one undoable entry and undo restores it in place', () async {
      final LayerProvider top = layers.get(0);
      final int countBefore = layers.length;
      layers.selectedLayerIndex = 0;

      expect(layers.deleteLayer(top, undoName: _undoName), isTrue);
      expect(layers.length, countBefore - 1);
      expect(layers.list.contains(top), isFalse);

      await undo.undo();
      expect(layers.length, countBefore);
      expect(identical(layers.get(0), top), isTrue);
      expect(layers.selectedLayerIndex, 0);

      await undo.redo();
      expect(layers.list.contains(top), isFalse);
    });

    test('keeps the selected layer selected when another one is deleted', () async {
      final LayerProvider selected = layers.addTop();
      layers.addTop();
      undo.clear();
      for (final int other in <int>[0, 2, 3]) {
        layers.selectedLayerIndex = 1;
        final List<LayerProvider> stack = List<LayerProvider>.of(layers.list);

        layers.deleteLayer(layers.get(other), undoName: _undoName);
        expect(layers.selectedLayer, same(selected), reason: 'deleted layer $other');
        expect(selected.isSelected, isTrue);

        await undo.undo();
        expect(layers.list, stack);
        expect(layers.selectedLayer, same(selected));
      }
    });

    test('selects the layer above when the selected one is deleted, or the new top', () {
      final LayerProvider newTop = layers.get(0);
      final LayerProvider middle = layers.addTop();
      final LayerProvider top = layers.addTop();

      layers.selectedLayerIndex = 1;
      layers.deleteLayer(middle, undoName: _undoName);
      expect(layers.selectedLayer, same(top));

      layers.deleteLayer(top, undoName: _undoName);
      expect(layers.selectedLayer, same(newTop));
    });

    test('records nothing for a layer that is not in the stack', () {
      final LayerProvider stranger = layers.newLayer(_missingLayerName);

      layers.selectedLayerIndex = 1;

      expect(layers.deleteLayer(stranger, undoName: _undoName), isFalse);
      expect(undo.canUndo, isFalse);
      expect(layers.remove(stranger), isFalse);
      expect(layers.selectedLayerIndex, 1);
    });

    test('keeps the deleted layer textures alive while the record can restore them', () async {
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawPaint(ui.Paint());
      final ui.Image image = await recorder.endRecording().toImage(1, 1);
      final LayerProvider top = layers.get(0)..addImage(imageToAdd: image);
      undo.clear();

      layers.deleteLayer(top, undoName: _undoName);
      expect(undo.liveRetainedImages, contains(image));
    });
  });

  group('addLayerAbove', () {
    test('inserts and selects a layer above the selection, undo removes it', () async {
      layers.selectedLayerIndex = 1;
      final LayerProvider previouslySelected = layers.selectedLayer;
      final int countBefore = layers.length;

      layers.addLayerAbove(undoName: _undoName);
      expect(layers.length, countBefore + 1);
      expect(layers.selectedLayerIndex, 1);
      expect(identical(layers.get(2), previouslySelected), isTrue);

      await undo.undo();
      expect(layers.length, countBefore);
      expect(identical(layers.selectedLayer, previouslySelected), isTrue);
    });

    test('goes above the given layer when it is not the selected one', () async {
      final LayerProvider top = layers.get(0);
      final LayerProvider bottom = layers.get(1);
      layers.selectedLayerIndex = 0;

      layers.addLayerAbove(undoName: _undoName, layer: bottom);
      expect(layers.length, 3);
      expect(layers.get(0), same(top));
      expect(layers.selectedLayerIndex, 1);
      expect(layers.get(2), same(bottom));

      await undo.undo();
      expect(layers.list, <LayerProvider>[top, bottom]);
      expect(layers.selectedLayer, same(top));
    });
  });

  group('mergeLayers', () {
    late LayerProvider top;
    late LayerProvider middle;
    late LayerProvider bottom;

    setUp(() {
      middle = layers.get(0);
      bottom = layers.get(1);
      top = layers.addTop();
      undo.clear();
    });

    test('merges the layers it is given and leaves the selected one selected', () async {
      layers.selectedLayerIndex = 0;

      layers.mergeLayers(1, 2);
      expect(layers.list, <LayerProvider>[top, bottom]);
      expect(layers.selectedLayer, same(top));

      await undo.undo();
      expect(layers.list, <LayerProvider>[top, middle, bottom]);
      expect(layers.selectedLayer, same(top));

      await undo.redo();
      expect(layers.list, <LayerProvider>[top, bottom]);
      expect(layers.selectedLayer, same(top));
    });

    test('selects the merged result when the selected layer went into it', () async {
      layers.selectedLayerIndex = 1;

      layers.mergeLayers(1, 2);
      expect(layers.selectedLayer, same(bottom));

      await undo.undo();
      expect(layers.selectedLayer, same(middle));
    });
  });

  group('setLayerBlendMode', () {
    test('is one undoable entry that repaints and marks the document changed', () async {
      final LayerProvider top = layers.get(0);
      layers.clearHasChanged();
      int notified = 0;
      layers.addListener(() => notified++);

      layers.setLayerBlendMode(top, ui.BlendMode.multiply, undoName: _undoName);
      expect(top.blendMode, ui.BlendMode.multiply);
      expect(layers.hasChanged, isTrue);
      expect(notified, greaterThan(0));

      notified = 0;
      await undo.undo();
      expect(top.blendMode, ui.BlendMode.srcOver);
      expect(notified, greaterThan(0));

      await undo.redo();
      expect(top.blendMode, ui.BlendMode.multiply);
    });

    test('records nothing for the mode the layer already has', () {
      final LayerProvider top = layers.get(0);

      layers.setLayerBlendMode(top, top.blendMode, undoName: _undoName);
      expect(undo.canUndo, isFalse);
    });
  });
}
