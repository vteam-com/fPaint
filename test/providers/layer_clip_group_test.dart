import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/layer_clip_group.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/stroke_composite_controller.dart';
import 'package:fpaint/providers/stroke_layer_composite.dart';
import 'package:fpaint/widgets/canvas_panel_painter.dart';

import '../helpers/layer_pixel_test_helpers.dart';

const Size _canvasSize = Size(32, 32);
const Rect _canvasRect = Rect.fromLTWH(0, 0, 32, 32);

/// The base covers the left half; the clipped layers reach past it.
const Rect _baseRect = Rect.fromLTWH(0, 0, 16, 32);
const Offset _inBase = Offset(8, 8);
const Offset _outsideBase = Offset(24, 8);

const Color _white = Color(0xFFFFFFFF);
const Color _red = Color(0xFFFF0000);
const Color _green = Color(0xFF00FF00);
const Color _blue = Color(0xFF0000FF);
const Color _halfBlue = Color(0x800000FF);
const double _halfOpacity = 0.5;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LayersProvider layers;
  late LayerProvider background;
  late LayerProvider base;
  late LayerProvider shade;

  setUp(() {
    layers = LayersProvider()..size = _canvasSize;
    background = layers.list.single;
    fillLayerRect(background, _canvasRect, _white);
    base = layers.addTop(name: 'Base');
    fillLayerRect(base, _baseRect, _red);
    shade = layers.addTop(name: 'Shade');
    fillLayerRect(shade, _canvasRect, _green);
    shade.isClippedToBelow = true;
  });

  tearDown(() => cancelThumbnailRebuilds(layers));

  test('a clipped layer shows only where the layer below has pixels', () async {
    expect(await compositeColorAt(layers, _inBase), _green);
    expect(await compositeColorAt(layers, _outsideBase), _white);

    shade.isClippedToBelow = false;
    expect(await compositeColorAt(layers, _outsideBase), _green);
  });

  test('several layers clip to the same base, and hiding it hides them all', () async {
    final LayerProvider light = layers.addTop(name: 'Light')..isClippedToBelow = true;
    fillLayerRect(light, _canvasRect, _blue);

    expect(LayerClipGroup.baseOf(light, layers.list), base);
    expect(await compositeColorAt(layers, _inBase), _blue);
    expect(await compositeColorAt(layers, _outsideBase), _white);

    base.isVisible = false;
    expect(await compositeColorAt(layers, _inBase), _white);
    expect(await compositeColorAt(layers, _outsideBase), _white);

    base.isVisible = true;
    light.isVisible = false;
    expect(await compositeColorAt(layers, _inBase), _green);
  });

  test('the base opacity applies to the whole group once', () async {
    base.opacity = _halfOpacity;
    expect(await compositeColorAt(layers, _inBase), isColorNear(Color.lerp(_white, _green, _halfOpacity)!));
  });

  test('a clipped layer never thickens a translucent base, whatever its blend mode', () async {
    base.actionStack.clear();
    background.isVisible = false;
    fillLayerRect(base, _baseRect, _halfBlue);
    for (final ui.BlendMode mode in <ui.BlendMode>[
      ui.BlendMode.srcOver,
      ui.BlendMode.multiply,
      ui.BlendMode.screen,
      ui.BlendMode.plus,
    ]) {
      shade.blendMode = mode;
      expect(
        (await compositeColorAt(layers, _inBase)).a,
        closeTo(_halfBlue.a, 0.01),
        reason: '$mode keeps the base alpha',
      );
    }
    shade.blendMode = ui.BlendMode.multiply;
    expect(
      await compositeColorAt(layers, _inBase),
      isColorNear(const Color(0x80000000)),
      reason: 'green multiplied with blue is black, at the strength of the base',
    );
  });

  test('a clipped layer with nothing below it is drawn as an ordinary one', () async {
    background.isClippedToBelow = true;
    expect(LayerClipGroup.baseOf(background, layers.list), isNull);
    expect(await compositeColorAt(layers, _outsideBase), _white);
  });

  test('the picker finds the layer that shows, not one clipped away', () async {
    expect((await layers.pickPixelAt(_inBase)).owningLayer, shade);
    final LayerPixelPick outside = await layers.pickPixelAt(_outsideBase);
    expect(outside.owningLayer, background);
    expect(outside.color, _white);
  });

  test('a new layer above the base joins the clipped ones', () {
    layers.selectedLayerIndex = layers.getLayerIndex(base);
    layers.addLayerAbove(undoName: 'add');
    expect(layers.selectedLayer.isClippedToBelow, isTrue);
    expect(LayerClipGroup.baseOf(shade, layers.list), base);

    layers.selectedLayerIndex = layers.getLayerIndex(shade);
    layers.addLayerAbove(undoName: 'add');
    expect(layers.selectedLayer.isClippedToBelow, isFalse);
  });

  test('merging into the base keeps the picture', () async {
    layers.mergeLayers(layers.getLayerIndex(shade), layers.getLayerIndex(base));

    expect(layers.length, 2);
    expect(await compositeColorAt(layers, _inBase), _green);
    expect(await compositeColorAt(layers, _outsideBase), _white);
  });

  test('clipping counts as a change to the picture', () {
    layers.clearHasChanged();
    final int before = shade.contentSignature;
    layers.layersToggleClipToBelow(shade);
    expect(shade.isClippedToBelow, isFalse);
    expect(layers.hasChanged, isTrue);
    expect(shade.contentSignature, isNot(before));
  });

  group('on screen', () {
    /// The canvas as [CanvasPanelPainter] shows it, one pixel per canvas pixel.
    Future<Uint8List> paint({StrokeLayerComposite? Function(List<LayerProvider>)? resolve}) async {
      final CanvasPanelPainter painter = CanvasPanelPainter(
        layers.list,
        viewport: ViewportTransform.identity(),
        visibleCanvasBounds: _canvasRect,
        onNeedsDisplayCache: (LayerProvider _, double _) {},
        resolveStrokeComposite: resolve,
      );
      return pixelsOf(
        await renderCanvasImage(
          width: _canvasSize.width.toInt(),
          height: _canvasSize.height.toInt(),
          draw: (ui.Canvas canvas) => painter.paint(canvas, _canvasSize),
        ),
      );
    }

    Future<void> buildDisplayCaches() async {
      for (final LayerProvider layer in layers.list) {
        await layer.buildDisplayCache(1);
      }
    }

    test('the canvas shows the same picture as an export', () async {
      shade.blendMode = ui.BlendMode.multiply;
      shade.opacity = _halfOpacity;
      final Uint8List exported = await pixelsOf((await layers.capturePainterToImage()).clone());

      expect(await paint(), exported, reason: 'without display caches');
      await buildDisplayCaches();
      expect(await paint(), exported, reason: 'from display caches');
    });

    test('a stroke never flattens away the layers it is clipped with', () async {
      final LayerProvider under = layers.insertAt(layers.getLayerIndex(background));
      fillLayerRect(under, const Rect.fromLTWH(0, 0, 32, 8), _blue);
      for (final Color color in <Color>[_red, _blue]) {
        fillLayerRect(layers.addTop(name: 'Above'), const Rect.fromLTWH(0, 24, 8, 8), color);
      }
      // One more clip group above, flattened as a whole.
      layers.list.first.isClippedToBelow = true;
      await buildDisplayCaches();
      final Uint8List expected = await paint();

      shade.isUserDrawing = true;
      final Completer<void> ready = Completer<void>();
      final StrokeCompositeController controller = StrokeCompositeController(onReady: ready.complete);
      addTearDown(controller.release);
      expect(controller.resolve(layers.list), isNull);
      await ready.future;
      final StrokeLayerComposite composite = controller.resolve(layers.list)!;

      expect(composite.groupImageFor(base), isNull);
      expect(composite.groupImageFor(shade), isNull);
      expect(composite.groupImageFor(background), isNotNull);
      expect(composite.groupImageFor(layers.list.first), isNotNull);
      shade.isUserDrawing = false;
      final Uint8List flattened = await paint(resolve: (List<LayerProvider> _) => composite);
      for (int index = 0; index < expected.length; index++) {
        expect(flattened[index], closeTo(expected[index], pixelChannelTolerance));
      }

      layers.layersToggleClipToBelow(shade);
      expect(composite.matches(layers.list, shade), isFalse);
    });
  });

  test('erasing the base cuts what is clipped to it', () async {
    base.appendDrawingAction(CutAction(path: ui.Path()..addRect(const Rect.fromLTWH(0, 0, 16, 16))));
    expect(await compositeColorAt(layers, _inBase), _white);
    expect(await compositeColorAt(layers, const Offset(8, 24)), _green);
  });
}
