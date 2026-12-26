import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/widget_test_harness.dart';

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;
  late ShellProvider shellProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = AppPreferences();
    await preferences.getPref();
    appProvider = AppProvider(preferences: preferences);
    // The slider steps aside while the full side panel shows its own size
    // slider, so most tests run with the panel collapsed to the rail.
    shellProvider = ShellProvider()..isSidePanelExpanded = false;
  });

  Future<void> pumpMainView(WidgetTester tester) async {
    await tester.pumpWidget(
      buildMainViewHarness(
        preferences: preferences,
        appProvider: appProvider,
        shellProvider: shellProvider,
      ),
    );
    await tester.pump();
  }

  /// Drags the slider vertically by [dy] (negative = up) while holding the
  /// pointer [strayDx] pixels sideways, returning the resulting brush size.
  Future<double> dragSlider(WidgetTester tester, {required double dy, double strayDx = 0}) async {
    final Offset start = tester.getCenter(find.byKey(Keys.brushSizeEdgeSlider));
    final TestGesture gesture = await tester.startGesture(start);
    await gesture.moveBy(Offset(strayDx, 0));
    await gesture.moveBy(Offset(0, dy));
    await gesture.up();
    await tester.pump(AppDefaults.brushSizePreviewDuration);
    return appProvider.brushSize;
  }

  testWidgets('is shown for sized paint tools and hidden for tools without a brush size', (
    WidgetTester tester,
  ) async {
    appProvider.selectedTool = ToolKind.brush;
    await pumpMainView(tester);
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsOneWidget);

    appProvider.selectedTool = ToolKind.fill;
    appProvider.update();
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsNothing);
  });

  testWidgets('is shown for every brush-sized tool, including the line and shape tools', (
    WidgetTester tester,
  ) async {
    await pumpMainView(tester);

    for (final ToolKind tool in <ToolKind>[
      ToolKind.pencil,
      ToolKind.brush,
      ToolKind.eraser,
      ToolKind.smudge,
      ToolKind.blurBrush,
      ToolKind.line,
      ToolKind.rectangle,
      ToolKind.circle,
    ]) {
      appProvider.selectedTool = tool;
      await tester.pump();
      expect(find.byKey(Keys.brushSizeEdgeSlider), findsOneWidget, reason: '$tool');
    }
  });

  testWidgets('is shown for an armed effect brush, even over a tool without a brush size', (
    WidgetTester tester,
  ) async {
    appProvider.selectedTool = ToolKind.selector;
    await pumpMainView(tester);
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsNothing);

    appProvider.armEffectBrush(SelectionEffect.blur);
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsOneWidget);
    expect(appProvider.activeBrushSizeMax, AppLimits.pixelBrushSizeMax.toDouble());

    appProvider.disarmEffectBrush();
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsNothing);
  });

  testWidgets('dragging up grows the brush and dragging down shrinks it', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    appProvider.brushSize = 10;
    await pumpMainView(tester);

    final double grown = await dragSlider(tester, dy: -60);
    expect(grown, greaterThan(10));

    final double shrunk = await dragSlider(tester, dy: 120);
    expect(shrunk, lessThan(grown));
    expect(shrunk, greaterThanOrEqualTo(appProvider.activeBrushSizeMin));
  });

  testWidgets('shows a numeric readout and the size ring only while dragging', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    appProvider.brushSize = 10;
    await pumpMainView(tester);
    await tester.pump(AppDefaults.brushSizePreviewDuration);
    expect(find.byKey(Keys.brushSizeEdgeSliderReadout), findsNothing);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byKey(Keys.brushSizeEdgeSlider)),
    );
    await gesture.moveBy(const Offset(0, -40));
    await tester.pump();

    expect(find.byKey(Keys.brushSizeEdgeSliderReadout), findsOneWidget);
    expect(find.text(appProvider.brushSize.toStringAsFixed(1)), findsOneWidget);
    expect(find.byKey(Keys.brushSizePreviewOverlay), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSliderReadout), findsNothing);

    await tester.pump(AppDefaults.brushSizePreviewDuration);
  });

  testWidgets('straying sideways from the track slows the change for fine control', (
    WidgetTester tester,
  ) async {
    appProvider.selectedTool = ToolKind.brush;
    appProvider.brushSize = 10;
    await pumpMainView(tester);
    final double coarse = await dragSlider(tester, dy: -60) - 10;

    appProvider.brushSize = 10;
    await tester.pump(AppDefaults.brushSizePreviewDuration);
    final double fine = await dragSlider(tester, dy: -60, strayDx: 120) - 10;

    expect(fine, greaterThan(0));
    expect(fine, lessThan(coarse));
  });

  testWidgets('dragging the slider does not paint on the canvas', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    await pumpMainView(tester);
    final int before = appProvider.layers.selectedLayer.actionStack.length;

    await dragSlider(tester, dy: -60);

    expect(appProvider.layers.selectedLayer.actionStack.length, before);
  });

  testWidgets('steps aside while the side panel shows its own size slider', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    await pumpMainView(tester);
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsOneWidget);

    shellProvider.isSidePanelExpanded = true;
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsNothing);

    shellProvider.shellMode = ShellMode.hidden;
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsOneWidget, reason: 'the full surface canvas');

    shellProvider.shellMode = ShellMode.full;
    shellProvider.windowSizeClass = WindowSizeClass.compact;
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsOneWidget, reason: 'the compact overlay is closed');

    shellProvider.showMenu = true;
    await tester.pump();
    expect(find.byKey(Keys.brushSizeEdgeSlider), findsNothing, reason: 'the compact overlay is open');
  });

  testWidgets('moves to the right edge when set, with the readout on the canvas side', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    await pumpMainView(tester);
    final Rect view = tester.getRect(find.byType(MainView));
    expect(tester.getCenter(find.byKey(Keys.brushSizeEdgeSlider)).dx, lessThan(view.center.dx));

    await preferences.setBrushSizeSliderEdge(CanvasEdge.right);
    await tester.pump();
    final Rect slider = tester.getRect(find.byKey(Keys.brushSizeEdgeSlider));
    expect(slider.center.dx, greaterThan(view.center.dx));

    final TestGesture gesture = await tester.startGesture(slider.center);
    await gesture.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(tester.getRect(find.byKey(Keys.brushSizeEdgeSliderReadout)).right, lessThan(slider.left));

    await gesture.up();
    await tester.pump(AppDefaults.brushSizePreviewDuration);
  });
}
