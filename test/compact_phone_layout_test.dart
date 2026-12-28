import 'package:flutter/gestures.dart' show HitTestEntry;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/views/main_screen.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:fpaint/widgets/selector_widget.dart';
import 'package:fpaint/widgets/tools_panel.dart';
import 'package:fpaint/widgets/top_menu_and_layers_panel.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/widget_test_harness.dart';

const Size _portrait = Size(402, 874);
const Size _landscape = Size(874, 402);
const Size _tablet = Size(820, 1180);

/// The insets of a phone with a Dynamic Island, upright then on its side.
const double _islandInset = 62;
const double _homeInset = 34;
const FakeViewPadding _portraitPadding = FakeViewPadding(top: _islandInset, bottom: _homeInset);
const FakeViewPadding _landscapePadding = FakeViewPadding(left: _islandInset, right: _islandInset);
const Duration _snackBarDismissWait = Duration(seconds: 5);

/// Guards the compact layout on a phone: every control in reach, on screen, and
/// clear of the Dynamic Island and the home indicator.
void main() {
  late AppProvider appProvider;
  late ShellProvider shellProvider;

  Future<void> pumpEditor(WidgetTester tester, Size size, FakeViewPadding padding) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    final AppPreferences preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    shellProvider = ShellProvider()..interactionInputModality = InteractionInputModality.touch;
    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: shellProvider,
        preferences: preferences,
        app: appProvider,
        layers: appProvider.layers,
        child: buildLocalizedTestApp(home: const Material(child: MainScreen())),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> drainTimers(WidgetTester tester) async {
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
    await tester.pump(_snackBarDismissWait);
  }

  /// The buttons of the selection's contextual toolbar.
  List<Rect> contextButtons(WidgetTester tester) {
    final Finder icons = find.descendant(of: find.byType(SelectionRectWidget), matching: find.byType(AppSvgIcon));
    expect(icons, findsWidgets);
    return <Rect>[for (int i = 0; i < icons.evaluate().length; i++) tester.getRect(icons.at(i))];
  }

  testWidgets('upright, controls keep clear of the island and home indicator', (WidgetTester tester) async {
    await pumpEditor(tester, _portrait, _portraitPadding);

    for (final Key key in <Key>[Keys.floatActionMenuToggle, Keys.floatActionRedo, Keys.floatActionSelector]) {
      expect(tester.getRect(find.byKey(key)).top, greaterThanOrEqualTo(_islandInset));
    }
    expect(tester.getRect(find.byKey(Keys.compactToolStrip)).bottom, lessThanOrEqualTo(_portrait.height - _homeInset));
    // Never a zoom-out button without its zoom-in.
    expect(find.byKey(Keys.floatActionZoomOut), findsNothing);
    expect(find.byKey(Keys.floatActionZoomIn), findsNothing);
    expect(find.byKey(Keys.floatActionCenter), findsOneWidget);
    await drainTimers(tester);
  });

  testWidgets('the canvas fills the screen and takes touches between the controls', (WidgetTester tester) async {
    await pumpEditor(tester, _portrait, _portraitPadding);
    appProvider.selectedTool = ToolKind.brush;
    await tester.pump();

    expect(tester.getRect(find.byType(MainView)), Offset.zero & _portrait);

    final Finder canvas = find.byType(CanvasGestureHandler);
    final RenderObject canvasBox = tester.renderObject(canvas);
    bool reachesCanvas(Offset point) =>
        tester.hitTestOnBinding(point).path.any((HitTestEntry entry) => entry.target == canvasBox);
    // Beside the island, and in the gap between two toolbar groups.
    expect(reachesCanvas(const Offset(AppSpacing.large, _islandInset / 2)), isTrue);
    final Rect menu = tester.getRect(find.byKey(Keys.floatActionMenuToggle));
    final Rect undo = tester.getRect(find.byKey(Keys.floatActionUndo));
    expect(reachesCanvas(Offset((menu.right + undo.left) / 2, menu.center.dy)), isTrue);
    expect(reachesCanvas(menu.center), isFalse);
    await drainTimers(tester);
  });

  testWidgets('upright, the size slider lies beside the strip, off the artwork', (WidgetTester tester) async {
    await pumpEditor(tester, _portrait, _portraitPadding);
    appProvider.selectedTool = ToolKind.brush;
    appProvider.brushSize = 10;
    await tester.pump();

    final Finder slider = find.byKey(Keys.brushSizeEdgeSlider);
    final Finder strip = find.byKey(Keys.compactToolStrip);
    Rect track = tester.getRect(slider);
    expect(track.width, greaterThan(track.height));
    expect(track.right, lessThan(tester.getRect(strip).left));
    expect(track.bottom, lessThanOrEqualTo(_portrait.height - _homeInset));

    // Right grows the brush, with the size above the thumb; left shrinks it.
    final TestGesture gesture = await tester.startGesture(track.center);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    final double grown = appProvider.brushSize;
    expect(grown, greaterThan(10));
    expect(tester.getRect(find.byKey(Keys.brushSizeEdgeSliderReadout)).bottom, lessThan(track.top));
    await gesture.moveBy(const Offset(-80, 0));
    expect(appProvider.brushSize, lessThan(grown));
    await gesture.up();
    await tester.pump(AppDefaults.brushSizePreviewDuration);

    // The slider's edge setting swaps the two.
    await appProvider.preferences.setBrushSizeSliderEdge(CanvasEdge.right);
    await tester.pump();
    track = tester.getRect(slider);
    expect(track.left, greaterThan(tester.getRect(strip).right));

    // The full surface canvas keeps the slider only.
    shellProvider.shellMode = ShellMode.hidden;
    await tester.pump();
    expect(slider, findsOneWidget);
    expect(strip, findsNothing);
    await drainTimers(tester);
  });

  testWidgets('upright, the panel is a sheet showing one section at a time', (WidgetTester tester) async {
    await pumpEditor(tester, _portrait, _portraitPadding);

    await tester.tap(find.byKey(Keys.compactToolStripLayers));
    await tester.pump();
    expect(find.byType(TopMenuAndLayersPanel), findsOneWidget);
    expect(find.byType(ToolsPanel), findsNothing);

    await tester.tap(find.byKey(Keys.compactPanelToolsTab));
    await tester.pump();
    expect(find.byType(ToolsPanel), findsOneWidget);
    expect(find.byType(TopMenuAndLayersPanel), findsNothing);

    // Artwork stays in view above the sheet, and tapping it closes the sheet.
    final Rect sheet = tester.getRect(find.byKey(Keys.compactPanelOverlay));
    expect(sheet.bottomLeft, Offset(0, _portrait.height));
    expect(sheet.width, _portrait.width);
    await tester.tapAt(sheet.topCenter - const Offset(0, AppSpacing.largest));
    await tester.pump();
    expect(shellProvider.showMenu, isFalse);

    // The menu button brings back the section last shown.
    await tester.tap(find.byKey(Keys.floatActionMenuToggle));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ToolsPanel), findsOneWidget);
    await drainTimers(tester);
  });

  testWidgets('the sheet drags between its heights, and closed', (WidgetTester tester) async {
    await pumpEditor(tester, _portrait, _portraitPadding);
    shellProvider.openCompactPanel(CompactPanelSection.tools);
    await tester.pump();

    double sheetHeight() => tester.getSize(find.byKey(Keys.compactPanelOverlay)).height;
    Future<void> dragSheet(double dy) async {
      await tester.drag(find.byKey(Keys.compactPanelHandle), Offset(0, dy));
      await tester.pump();
      await tester.pump(AppDefaults.compactSheetAnimationDuration);
      await tester.pump();
    }

    final double half = sheetHeight();
    await dragSheet(-half);
    final double full = sheetHeight();
    expect(full / half, closeTo(AppLayout.compactSheetFullFactor / AppLayout.compactSheetHalfFactor, 0.01));

    await dragSheet(full - half);
    expect(sheetHeight(), closeTo(half, 1));

    await dragSheet(half);
    expect(shellProvider.showMenu, isFalse);
    expect(find.byKey(Keys.compactPanelOverlay), findsNothing);
    await drainTimers(tester);
  });

  testWidgets('upright, the selection options get a bar of their own', (WidgetTester tester) async {
    await pumpEditor(tester, _portrait, _portraitPadding);
    expect(find.byKey(Keys.toolSelectorModeWand), findsNothing);

    appProvider.selectedTool = ToolKind.selector;
    appProvider.selectAll();
    await tester.pump();

    final List<Rect> buttons = <Rect>[
      ...contextButtons(tester),
      for (final Key key in <Key>[Keys.toolSelectorModeRectangle, Keys.toolSelectorModeWand, Keys.toolSelectorCopy])
        tester.getRect(find.byKey(key)),
    ];
    for (final Rect button in buttons) {
      expect((Offset.zero & _portrait).expandToInclude(button), Offset.zero & _portrait);
    }
    await drainTimers(tester);
  });

  testWidgets('on its side, controls keep clear of the notch and the resize handles', (WidgetTester tester) async {
    await pumpEditor(tester, _landscape, _landscapePadding);

    expect(tester.getRect(find.byKey(Keys.floatActionMenuToggle)).left, greaterThanOrEqualTo(_islandInset));
    final Rect slider = tester.getRect(find.byKey(Keys.brushSizeEdgeSlider));
    expect(slider.left, greaterThanOrEqualTo(_islandInset));
    expect(slider.height, greaterThan(slider.width));
    expect(
      tester.getRect(find.byKey(Keys.compactToolStrip)).right,
      lessThanOrEqualTo(_landscape.width - _islandInset),
    );

    shellProvider.openCompactPanel(CompactPanelSection.tools);
    await tester.pump();
    final Rect panel = tester.getRect(find.byType(ToolsPanel));
    expect(panel.left, _islandInset);
    expect(panel.width, AppLayout.compactPanelMaxWidth);
    shellProvider.showMenu = false;

    // The whole canvas is selected and fills the height, so its top handles sit
    // where the contextual toolbar would otherwise go.
    appProvider.selectedTool = ToolKind.selector;
    appProvider.selectAll();
    await tester.pump();
    final double canvasTop = tester.getRect(find.byType(SelectionRectWidget)).top;
    final double handlesBottom =
        canvasTop +
        appProvider.getPathAdjustToCanvasSizeAndPosition(appProvider.selectorModel.path1)!.getBounds().top +
        AppInteractionProfiles.touch.dragHandleSize / 2;
    for (final Rect button in contextButtons(tester)) {
      expect(button.top, greaterThan(handlesBottom));
    }
    await drainTimers(tester);
  });

  testWidgets('the wider layouts are laid out as before, whatever the insets', (WidgetTester tester) async {
    await pumpEditor(tester, _tablet, const FakeViewPadding(top: _homeInset));

    expect(tester.getRect(find.byKey(Keys.floatActionToggle)).top, lessThan(_homeInset));
    await drainTimers(tester);
  });
}
