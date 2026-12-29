import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/smudge_helper.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/text_object.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_provider.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/recovery_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

/// The painted part of the layer; the rest is empty.
const Rect _painted = Rect.fromLTWH(0, 0, 40, 64);
const Offset _inPaint = Offset(20, 20);
const Offset _outsidePaint = Offset(60, 20);
const Rect _wholeStroke = Rect.fromLTWH(0, 0, 80, 40);
const Color _paint = Color(0xFF2244CC);
const Color _orange = Color(0xFFFF8800);
const double _strokeSize = 20;
const double _displayScale = 0.5;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppProvider app;
  late LayerProvider layer;

  setUp(() async {
    app = AppProvider(preferences: await createTestPreferences());
    resetAppProviderLayersForRecovery(app);
    layer = app.layers.selectedLayer
      ..actionStack.clear()
      ..backgroundColor = null;
    fillLayerRect(layer, _painted, _paint);
    app.undoProvider.clear();
    layer.preserveAlpha = true;
  });

  tearDown(() => cancelThumbnailRebuilds(app.layers));

  Future<Color> colorAt(Offset point) => layerColorAt(app.layers, layer, point);

  /// The alpha of every pixel of the layer.
  Future<List<int>> alphas() async {
    final Uint8List pixels = await pixelsOf(
      await app.layers.captureLayerRegion(app.layers.selectedLayerIndex, Offset.zero & app.layers.size),
    );
    return <int>[for (int index = 3; index < pixels.length; index += AppMath.bytesPerPixel) pixels[index]];
  }

  StrokeAction stroke(ActionType type, {Color color = _orange}) => StrokeAction(
    action: type,
    positions: <Offset>[_inPaint, _outsidePaint],
    brush: MyBrush(color: color, size: _strokeSize),
    fillColor: color,
  );

  for (final ActionType type in <ActionType>[
    ActionType.pencil,
    ActionType.brush,
    ActionType.line,
    ActionType.rectangle,
    ActionType.circle,
  ]) {
    test('a ${type.name} stroke recolors the layer and stays inside it', () async {
      final List<int> before = await alphas();
      app.recordExecuteDrawingActionToSelectedLayer(action: stroke(type));

      expect(await colorAt(const Offset(35, 20)), _orange);
      expect((await colorAt(_outsidePaint)).a, 0);
      expect(await alphas(), before);
    });
  }

  test('fills and text stay inside the layer too', () async {
    final List<int> before = await alphas();
    app.recordExecuteDrawingActionToSelectedLayer(action: rectFill(_wholeStroke, _orange));
    app.recordExecuteDrawingActionToSelectedLayer(
      action: TextAction(
        positions: <Offset>[_inPaint],
        textObject: TextObject(text: 'fPaint', position: _inPaint, color: _orange, size: _strokeSize),
      ),
    );
    expect(await colorAt(_inPaint), _orange);
    expect(await alphas(), before);
  });

  test('a translucent color mixes with the paint without thinning it', () async {
    app.recordExecuteDrawingActionToSelectedLayer(
      action: stroke(ActionType.pencil, color: _orange.withValues(alpha: 0.5)),
    );
    expect(await colorAt(_inPaint), isColorNear(Color.lerp(_paint, _orange, 0.5)!));
  });

  test('turning the lock on or off leaves what is painted as it is', () async {
    app.recordExecuteDrawingActionToSelectedLayer(action: stroke(ActionType.brush));
    app.layers.layersToggleAlphaLock(layer);
    expect((await colorAt(_outsidePaint)).a, 0);

    app.recordExecuteDrawingActionToSelectedLayer(action: stroke(ActionType.brush));
    expect(await colorAt(_outsidePaint), _orange);
    app.layers.layersToggleAlphaLock(layer);
    expect(await colorAt(_outsidePaint), _orange);

    await app.undoAction();
    await app.undoAction();
    await app.redoAction();
    expect(await colorAt(_inPaint), _orange);
    expect((await colorAt(_outsidePaint)).a, 0, reason: 'redo keeps the lock the stroke was painted under');
  });

  test('an eraser stroke leaves the layer alone, deleting a selection does not', () async {
    final List<int> before = await alphas();
    app.recordExecuteDrawingActionToSelectedLayer(action: stroke(ActionType.eraser));
    expect(await alphas(), before);

    app.recordExecuteDrawingActionToSelectedLayer(action: CutAction(path: ui.Path()..addRect(_wholeStroke)));
    expect((await colorAt(_inPaint)).a, 0);
  });

  test('the "All layers" eraser skips a layer whose transparency is locked', () {
    expect(app.layers.list, everyElement(isA<LayerProvider>()));
    for (final LayerProvider each in app.layers.list) {
      each.preserveAlpha = true;
    }
    expect(app.hasCrossLayerEditTargets, isFalse);
    expect(app.startCrossLayerEraserStroke(_inPaint), isFalse);

    layer.preserveAlpha = false;
    expect(app.startCrossLayerEraserStroke(_inPaint), isTrue);
    expect(app.crossLayerEraser.targets, <LayerProvider>[layer]);
    app.endCrossLayerEraserStroke();
  });

  test('the stroke in progress looks like the finished one, however long', () async {
    await layer.buildDisplayCache(1);
    layer.isUserDrawing = true;
    layer.beginStrokePreview();
    final StrokeAction action = stroke(ActionType.pencil, color: _orange.withValues(alpha: 0.5));
    app.recordExecuteDrawingActionToSelectedLayer(action: action);
    for (int step = 0; step < AppInteraction.strokePreviewFoldThreshold * 3; step++) {
      action.positions.add(_inPaint + Offset((step % 40).toDouble(), step / 20));
      await layerColorAt(app.layers, layer, _inPaint);
    }
    final Color live = await colorAt(_inPaint);
    layer.isUserDrawing = false;
    layer.clearStrokePreview();
    layer.clearCache();
    expect(live, isColorNear(await colorAt(_inPaint)));
    expect((await colorAt(_outsidePaint)).a, 0);
  });

  for (final PixelBrushMode mode in PixelBrushMode.values) {
    test('${mode.name} mixes colors without moving the edge', () async {
      fillLayerRect(layer, const Rect.fromLTWH(0, 0, 20, 64), _orange);
      final List<int> before = await alphas();
      await layer.buildDisplayCache(_displayScale);

      app.brushSize = _strokeSize;
      app.startPixelBrushStroke(const Offset(10, 20), mode);
      app.extendPixelBrushStroke(_outsidePaint);
      await app.commitPixelBrushGesture();

      expect(layer.actionStack.last.alphaLocked, isTrue);
      expect(await alphas(), before);
      final Color mixed = await colorAt(const Offset(22, 20));
      expect(mixed, isNot(_paint), reason: 'the colors still mix');
      expect(layer.hasDisplayCache, isTrue, reason: 'the projection is patched, not dropped');

      // The next stroke starts from the pixels the layer really holds.
      app.startPixelBrushStroke(const Offset(30, 20), mode);
      app.extendPixelBrushStroke(_outsidePaint);
      await app.commitPixelBrushGesture();
      expect(await alphas(), before);
    });
  }

  test('effects recolor a locked layer, painted on or applied to all of it', () async {
    final List<int> before = await alphas();
    await app.commitEffectBrushStroke(
      effect: SelectionEffect.blur,
      strength: 1,
      size: _strokeSize,
      strokePoints: <Offset>[_inPaint, _outsidePaint],
      strokeBounds: _wholeStroke,
      brushSize: _strokeSize,
      clipPath: null,
    );
    expect(layer.actionStack.last.alphaLocked, isTrue);
    expect(await alphas(), before);

    await app.startEffectPreview(SelectionEffect.blur, strength: 1);
    final int count = layer.actionStack.length;
    await app.confirmEffectPreview();
    expect(layer.actionStack.length, count + 1, reason: 'recolored in place, nothing erased first');
    expect(await alphas(), before);
  });

  test('merging a locked stroke keeps it inside its own layer', () async {
    app.recordExecuteDrawingActionToSelectedLayer(action: stroke(ActionType.brush));
    final LayerProvider below = app.layers.insertAt(app.layers.getLayerIndex(layer) + 1, 'Below');
    fillLayerRect(below, _wholeStroke, _paint);
    app.layers.mergeLayers(app.layers.getLayerIndex(layer), app.layers.getLayerIndex(below));

    expect(await layerColorAt(app.layers, below, _inPaint), _orange);
    expect(await layerColorAt(app.layers, below, _outsidePaint), _paint);
  });

  test('a copy of an action keeps the lock', () {
    final List<UserActionDrawing> actions = <UserActionDrawing>[
      stroke(ActionType.brush),
      rectFill(_painted, _paint),
      TextAction(
        positions: <Offset>[_inPaint],
        textObject: TextObject(text: 'a', position: _inPaint, color: _paint, size: _strokeSize),
      ),
    ];
    for (final UserActionDrawing action in actions) {
      expect(action.copyWith().alphaLocked, isFalse);
      action.alphaLocked = true;
      expect(action.copyWith().alphaLocked, isTrue);
    }
  });
}
