import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/smudge_helper.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';

import '../helpers/recovery_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

/// A stroke on the left half of the 100×100 test canvas; its vertical mirror
/// lands on the right half.
const Offset _strokeStart = Offset(15, 30);
const Offset _strokeEnd = Offset(30, 50);

/// A hard colour edge the smudge stroke drags across.
const Rect _stripe = Rect.fromLTWH(0, 0, 100, 40);
const Color _stripeColor = Color(0xFF2244CC);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppProvider appProvider;

  setUp(() async {
    final AppPreferences preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    resetAppProviderLayersForRecovery(appProvider);
    appProvider.layers.selectedLayer.appendDrawingAction(
      RegionAction(
        positions: <Offset>[_stripe.topLeft, _stripe.bottomRight],
        fillColor: _stripeColor,
        path: ui.Path()..addRect(_stripe),
      ),
    );
    appProvider.undoProvider.clear();
  });

  tearDown(() {
    for (final LayerProvider each in appProvider.layers.list) {
      each.cancelPendingThumbnailRebuild();
    }
  });

  LayerProvider layer() => appProvider.layers.selectedLayer;

  group('which strokes mirror', () {
    test('nothing mirrors while symmetry is off', () {
      appProvider.selectedTool = ToolKind.brush;
      expect(appProvider.isSymmetryActive, isFalse);
      expect(appProvider.activeStrokeSymmetry, isNull);
    });

    test('stroke tools mirror, tap tools do not', () {
      appProvider.symmetryModel.setMode(SymmetryMode.vertical);
      for (final ToolKind tool in <ToolKind>[ToolKind.pencil, ToolKind.brush, ToolKind.eraser, ToolKind.smudge]) {
        appProvider.selectedTool = tool;
        expect(appProvider.activeStrokeSymmetry, isNotNull, reason: '$tool');
      }
      for (final ToolKind tool in <ToolKind>[ToolKind.fill, ToolKind.text, ToolKind.selector]) {
        appProvider.selectedTool = tool;
        expect(appProvider.isSymmetryActive, isFalse, reason: '$tool');
      }
    });

    test('an armed effect brush mirrors whatever tool sits under it', () {
      appProvider.symmetryModel.setMode(SymmetryMode.vertical);
      appProvider.selectedTool = ToolKind.selector;
      appProvider.effectBrushModel.arm(SelectionEffect.blur);
      expect(appProvider.toolHonorsSymmetry, isTrue);
      expect(appProvider.activeStrokeSymmetry, isNotNull);
    });
  });

  group('path strokes record their copies', () {
    setUp(() => appProvider.symmetryModel.setMode(SymmetryMode.vertical));

    test('a new pencil segment carries the symmetry', () {
      appProvider.selectedTool = ToolKind.pencil;
      appProvider.recordExecuteDrawingActionToSelectedLayer(
        action: StrokeAction(
          action: ActionType.brush,
          positions: <Offset>[_strokeStart, _strokeStart],
          brush: MyBrush(color: _stripeColor, size: 4),
        ),
      );
      appProvider.appendLineFromLastUserAction(_strokeEnd);
      final StrokeAction segment = layer().lastUserAction! as StrokeAction;
      expect(segment.action, ActionType.brush);
      expect(segment.symmetry, isNotNull);
    });

    test('a shape started through updateAction carries the symmetry', () {
      appProvider.selectedTool = ToolKind.rectangle;
      appProvider.updateAction(
        start: _strokeStart,
        end: _strokeEnd,
        type: ActionType.rectangle,
        colorFill: _stripeColor,
        colorBrush: _stripeColor,
      );
      expect((layer().lastUserAction! as StrokeAction).symmetry, isNotNull);
    });

    test('an all-layers eraser stroke carries the symmetry', () {
      appProvider.selectedTool = ToolKind.eraser;
      expect(appProvider.startCrossLayerEraserStroke(_strokeStart), isTrue);
      expect(appProvider.crossLayerEraser.action!.symmetry, isNotNull);
      appProvider.endCrossLayerEraserStroke();
    });
  });

  group('pixel brushes', () {
    setUp(() => appProvider.symmetryModel.setMode(SymmetryMode.vertical));

    test('the gesture marquee is drawn once per copy', () {
      appProvider.selectedTool = ToolKind.smudge;
      appProvider.startPixelBrushStroke(_strokeStart, PixelBrushMode.smudge);
      expect(appProvider.pixelBrushGestureSymmetry, isA<StrokeSymmetry>());
      appProvider.cancelPixelBrushStroke();
      appProvider.clearPixelBrushGesture();
    });

    test('a smudge commits one patch per copy as a single undo entry', () async {
      appProvider.selectedTool = ToolKind.smudge;
      final int before = layer().actionStack.length;
      appProvider.startPixelBrushStroke(_strokeStart, PixelBrushMode.smudge);
      appProvider.extendPixelBrushStroke(_strokeEnd);
      await appProvider.commitPixelBrushGesture();

      final List<UserActionDrawing> added = layer().actionStack.sublist(before);
      expect(added.map((UserActionDrawing action) => action.action), <ActionType>[
        ActionType.smudge,
        ActionType.smudge,
      ]);
      // The mirrored patch sits on the other side of the axis.
      expect(added.first.positions.first.dx, lessThan(50));
      expect(added.last.positions.first.dx, greaterThan(50));

      await appProvider.undoProvider.undo();
      expect(layer().actionStack, hasLength(before));
    });

    test('a copy mirrored off the canvas is skipped', () async {
      appProvider.selectedTool = ToolKind.blurBrush;
      // An axis at the canvas's right edge sends the mirror off the canvas.
      appProvider.symmetryModel.moveCenter(const Offset(100, 50), appProvider.layers.size);
      final int before = layer().actionStack.length;
      appProvider.startPixelBrushStroke(_strokeStart, PixelBrushMode.blur);
      appProvider.extendPixelBrushStroke(_strokeEnd);
      await appProvider.commitPixelBrushGesture();
      expect(layer().actionStack.sublist(before).single.action, ActionType.blurBrush);
    });

    test('a painted effect lays one patch per copy as a single undo entry', () async {
      appProvider.effectBrushModel.arm(SelectionEffect.blur);
      final int before = layer().actionStack.length;
      appProvider.startEffectBrushStroke(_strokeStart);
      appProvider.extendPixelBrushStroke(_strokeEnd);
      await appProvider.commitPixelBrushGesture();

      expect(layer().actionStack.sublist(before).map((UserActionDrawing action) => action.action), <ActionType>[
        ActionType.image,
        ActionType.image,
      ]);
      await appProvider.undoProvider.undo();
      expect(layer().actionStack, hasLength(before));
    });
  });
}
