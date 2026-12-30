import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/draw_path_helper.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/fill_widget.dart';
import 'package:fpaint/widgets/magnifying_eye_dropper.dart';
import 'package:fpaint/widgets/selector_widget.dart';
import 'package:fpaint/widgets/transform_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Rect _selection = Rect.fromLTWH(100, 100, 200, 100);
const Offset _drag = Offset(30, 20);
const double _growFactor = 1.5;
const double _layerOpacity = 0.5;
const double _changedOpacity = 0.8;
const double _sizeTolerance = 1;
const Duration _messageTimeout = Duration(seconds: 5);
const int _maxAsyncPolls = 100;
const Duration _asyncPollStep = Duration(milliseconds: 10);

/// The overlays [MainView] puts over the canvas act on the document.
void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
  });

  tearDown(() {
    for (final LayerProvider layer in appProvider.layers.list) {
      layer.cancelPendingThumbnailRebuild();
    }
  });

  Future<void> pumpMainView(WidgetTester tester) async {
    await tester.pumpWidget(
      buildMainViewHarness(preferences: preferences, appProvider: appProvider, shellProvider: ShellProvider()),
    );
    await tester.pump();
  }

  testWidgets('live previews show the opacity of a translucent layer', (WidgetTester tester) async {
    final LayerProvider layer = appProvider.layers.selectedLayer..opacity = _layerOpacity;
    fillLayerRect(layer, _selection, Colors.red);
    appProvider.selectorModel.replacePath(Path()..addRect(_selection));

    await tester.runAsync(() => appProvider.startEffectPreview(SelectionEffect.grayscale));
    await pumpMainView(tester);
    final RawImage effectPreview = tester.widget<RawImage>(
      find.byWidgetPredicate(
        (Widget widget) => widget is RawImage && identical(widget.image, appProvider.effectPreviewModel.previewImage),
      ),
    );
    expect(effectPreview.opacity!.value, _layerOpacity);

    await tester.runAsync(appProvider.startTransform);
    await tester.pump();
    expect(tester.widget<TransformWidget>(find.byType(TransformWidget)).imageOpacity, _layerOpacity);

    appProvider.cancelTransform();
    await tester.pump();
    cancelThumbnailRebuilds(appProvider.layers);
  });

  testWidgets('live previews follow the opacity of their layer, whichever is selected', (WidgetTester tester) async {
    final LayerProvider other = appProvider.layers.addTop(name: 'Other');
    final LayerProvider layer = appProvider.layers.addTop(name: 'Artwork')..opacity = _layerOpacity;
    fillLayerRect(layer, _selection, Colors.red);
    appProvider.layers.selectLayerIfPresent(layer);
    appProvider.selectorModel.replacePath(Path()..addRect(_selection));

    double effectOpacity() => tester
        .widget<RawImage>(
          find.byWidgetPredicate(
            (Widget widget) =>
                widget is RawImage && identical(widget.image, appProvider.effectPreviewModel.previewImage),
          ),
        )
        .opacity!
        .value;
    double transformOpacity() => tester.widget<TransformWidget>(find.byType(TransformWidget)).imageOpacity;

    // As the layers panel does: neither notifies the app provider.
    Future<void> expectFollowsLayer(double Function() shownOpacity) async {
      layer.opacity = _changedOpacity;
      appProvider.layers.update();
      await tester.pump();
      expect(shownOpacity(), _changedOpacity);

      appProvider.layers.selectLayerIfPresent(other);
      await tester.pump();
      expect(shownOpacity(), _changedOpacity);

      layer.opacity = _layerOpacity;
      appProvider.layers.selectLayerIfPresent(layer);
      await tester.pump();
    }

    await tester.runAsync(() => appProvider.startEffectPreview(SelectionEffect.grayscale));
    await pumpMainView(tester);
    await expectFollowsLayer(effectOpacity);

    await tester.runAsync(appProvider.startTransform);
    await tester.pump();
    await expectFollowsLayer(transformOpacity);

    appProvider.cancelTransform();
    await tester.pump();
    cancelThumbnailRebuilds(appProvider.layers);
  });

  group('selection overlay', () {
    Future<SelectionRectWidget> pumpSelection(WidgetTester tester) async {
      appProvider.selectedTool = ToolKind.selector;
      appProvider.selectorModel.replacePath(Path()..addRect(_selection));
      await pumpMainView(tester);
      return tester.widget<SelectionRectWidget>(find.byType(SelectionRectWidget));
    }

    Rect selectionBounds() => appProvider.selectorModel.path1!.getBounds();

    testWidgets('dragging moves the selection by the canvas equivalent of the screen delta', (
      WidgetTester tester,
    ) async {
      final SelectionRectWidget overlay = await pumpSelection(tester);

      overlay.onDrag(_drag);

      expect(
        selectionBounds(),
        rectMoreOrLessEquals(_selection.shift(appProvider.deltaToCanvas(_drag)), epsilon: _sizeTolerance),
      );
      await tester.pump();
    });

    testWidgets('scaling grows it around its center', (WidgetTester tester) async {
      final SelectionRectWidget overlay = await pumpSelection(tester);

      overlay.onScale(_growFactor);

      expect(selectionBounds().width, closeTo(_selection.width * _growFactor, _sizeTolerance));
      expect(selectionBounds().center, offsetMoreOrLessEquals(_selection.center, epsilon: _sizeTolerance));
      await tester.pump();
    });

    testWidgets('a corner handle resizes it, leaving the opposite corner in place', (WidgetTester tester) async {
      final SelectionRectWidget overlay = await pumpSelection(tester);

      overlay.onResize(NineGridHandle.bottomRight, _drag);

      expect(selectionBounds().topLeft, offsetMoreOrLessEquals(_selection.topLeft, epsilon: _sizeTolerance));
      expect(selectionBounds().width, greaterThan(_selection.width));
      expect(selectionBounds().height, greaterThan(_selection.height));
      await tester.pump();
    });

    testWidgets('a quarter turn swaps its sides', (WidgetTester tester) async {
      final SelectionRectWidget overlay = await pumpSelection(tester);

      overlay.onRotate(math.pi / 2);

      expect(selectionBounds().width, closeTo(_selection.height, _sizeTolerance));
      expect(selectionBounds().height, closeTo(_selection.width, _sizeTolerance));
      await tester.pump();
    });

    testWidgets('cancel drops the selection', (WidgetTester tester) async {
      final SelectionRectWidget overlay = await pumpSelection(tester);

      overlay.onCancel();
      await tester.pump();

      expect(appProvider.selectorModel.isVisible, isFalse);
      expect(find.byType(SelectionRectWidget), findsNothing);
    });

    testWidgets('a locked layer refuses a transform and a duplicate-move', (WidgetTester tester) async {
      final SelectionRectWidget overlay = await pumpSelection(tester);
      appProvider.layers.selectedLayer.isLocked = true;
      final int actionsBefore = appProvider.layers.selectedLayer.actionStack.length;

      overlay.onToggleTransformMode();
      await overlay.onDuplicateMove!(_drag, false);

      expect(appProvider.transformModel.isVisible, isFalse);
      expect(appProvider.layers.selectedLayer.actionStack.length, actionsBefore);
      // Let the "layer is locked" message time out. The marching ants never
      // settle, so pump past it rather than waiting for idle.
      await tester.pump();
      await tester.pump(_messageTimeout);
      await tester.pump(_messageTimeout);
    });

    testWidgets('the transform button floats the selection', (WidgetTester tester) async {
      final SelectionRectWidget overlay = await pumpSelection(tester);

      overlay.onToggleTransformMode();
      for (int poll = 0; poll < _maxAsyncPolls && !appProvider.transformModel.isVisible; poll++) {
        await tester.runAsync(() => Future<void>.delayed(_asyncPollStep));
        await tester.pump();
      }

      expect(appProvider.transformModel.isVisible, isTrue);
      appProvider.cancelTransform();
      await tester.pump();
    });
  });

  for (final (String name, void Function(AppProvider, Offset) place) in <(String, void Function(AppProvider, Offset))>[
    ('brush', (AppProvider app, Offset position) => app.eyeDropPositionForBrush = position),
    ('fill', (AppProvider app, Offset position) => app.eyeDropPositionForFill = position),
  ]) {
    testWidgets('the $name eyedropper shows its magnifier where it is placed', (WidgetTester tester) async {
      await pumpMainView(tester);
      place(appProvider, _selection.center);
      appProvider.update();
      await tester.pump();

      expect(find.byType(MagnifyingEyeDropper), findsOneWidget);
    });
  }

  testWidgets('no fill handles show without a gradient session', (WidgetTester tester) async {
    await pumpMainView(tester);
    expect(find.byType(FillWidget), findsNothing);
  });
}
