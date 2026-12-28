import 'package:flutter/gestures.dart' show HitTestEntry, PointerDeviceKind, kSecondaryButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/panels/side_panel/canvas_settings.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/views/main_screen.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/app_overlay.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:fpaint/widgets/selection_bar.dart';
import 'package:fpaint/widgets/selector_widget.dart';
import 'package:fpaint/widgets/tools_panel.dart';
import 'package:fpaint/widgets/top_menu_and_layers_panel.dart';
import 'package:fpaint/widgets/transform_widget.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/widget_test_harness.dart';

const Size _portrait = Size(402, 874);
const Size _landscape = Size(874, 402);

/// The outer screen of a folded iPhone Duo, whose camera insets one side only.
const Size _folded = Size(466, 678);
const double _foldedCameraInset = 84;

/// The inner screen of an unfolded iPhone Duo.
const Size _unfolded = Size(669, 951);

/// A small phone, or a third of a tablet's screen in split view.
const Size _small = Size(375, 667);
const Size _tabletSide = Size(1133, 744);
const Size _tablet = Size(1194, 834);
const FakeViewPadding _tabletPadding = FakeViewPadding(top: 24, bottom: 20);

/// The insets of a phone with a Dynamic Island, upright then on its side.
const double _islandInset = 62;
const double _homeInset = 34;
const FakeViewPadding _portraitPadding = FakeViewPadding(top: _islandInset, bottom: _homeInset);
const FakeViewPadding _landscapePadding = FakeViewPadding(left: _islandInset, right: _islandInset);
const Duration _menuAnimationWait = Duration(milliseconds: 500);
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

    for (final Key key in <Key>[Keys.floatActionUndo, Keys.floatActionRedo, Keys.floatActionSelector]) {
      expect(tester.getRect(find.byKey(key)).top, greaterThanOrEqualTo(_islandInset));
    }
    expect(tester.getRect(find.byKey(Keys.compactToolStrip)).bottom, lessThanOrEqualTo(_portrait.height - _homeInset));
    // The strip opens the panel, so the toolbar has no button for it.
    expect(find.byKey(Keys.floatActionMenuToggle), findsNothing);
    // Never a zoom-out button without its zoom-in.
    expect(
      find.byKey(Keys.floatActionZoomOut).evaluate().length,
      find.byKey(Keys.floatActionZoomIn).evaluate().length,
    );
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
    final Rect redo = tester.getRect(find.byKey(Keys.floatActionRedo));
    final Rect selector = tester.getRect(find.byKey(Keys.floatActionSelector));
    expect(reachesCanvas(Offset((redo.right + selector.left) / 2, redo.center.dy)), isTrue);
    expect(reachesCanvas(redo.center), isFalse);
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

    expect(tester.getRect(find.byKey(Keys.floatActionUndo)).left, greaterThanOrEqualTo(_islandInset));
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

  testWidgets('folded, with a camera on one side only, the toolbar clears the other corner', (
    WidgetTester tester,
  ) async {
    const FakeViewPadding upright = FakeViewPadding(right: _foldedCameraInset, bottom: _homeInset);
    const FakeViewPadding onItsSide = FakeViewPadding(left: _foldedCameraInset, bottom: _homeInset);
    for (final (Size size, FakeViewPadding padding) in <(Size, FakeViewPadding)>[
      (_folded, upright),
      (_folded.flipped, onItsSide),
    ]) {
      await pumpEditor(tester, size, padding);
      final Rect clearOfCorners = (Offset.zero & size).deflate(AppLayout.screenCornerClearance);

      expect(shellProvider.windowSizeClass, WindowSizeClass.compact);
      expect(tester.getRect(find.byType(MainView)), Offset.zero & size);
      for (final Key key in <Key>[Keys.floatActionUndo, Keys.mainMenuButton, Keys.compactToolStrip]) {
        final Rect control = tester.getRect(find.byKey(key));
        expect(clearOfCorners.expandToInclude(control), clearOfCorners);
      }
      await drainTimers(tester);
    }
  });

  testWidgets('unfolded, the canvas is full bleed and controls clear the corners', (WidgetTester tester) async {
    await pumpEditor(tester, _unfolded, const FakeViewPadding(bottom: _homeInset));
    appProvider.selectedTool = ToolKind.brush;
    await tester.pump();
    final Rect screen = Offset.zero & _unfolded;
    final Rect clearOfCorners = screen.deflate(AppLayout.screenCornerClearance);

    expect(shellProvider.windowSizeClass, WindowSizeClass.medium);
    expect(tester.getRect(find.byType(MainView)), screen);
    for (final Key key in <Key>[Keys.floatActionToggle, Keys.mainMenuButton, Keys.sidePanelCard]) {
      final Rect control = tester.getRect(find.byKey(key));
      expect(clearOfCorners.expandToInclude(control), clearOfCorners);
    }

    // The image is fitted, and the size slider stands, beside the panel.
    final Rect rail = tester.getRect(find.byKey(Keys.sidePanelCard));
    expect(appProvider.canvasOffset.dx, greaterThan(rail.right));
    expect(tester.getRect(find.byKey(Keys.brushSizeEdgeSlider)).left, greaterThan(rail.right));

    // The canvas takes touches around the panel, never through it.
    final RenderObject canvasBox = tester.renderObject(find.byType(CanvasGestureHandler));
    bool reachesCanvas(Offset point) =>
        tester.hitTestOnBinding(point).path.any((HitTestEntry entry) => entry.target == canvasBox);
    expect(reachesCanvas(screen.center), isTrue);
    expect(reachesCanvas(Offset(rail.center.dx, screen.bottom - 1)), isTrue);
    expect(reachesCanvas(rail.center), isFalse);
    expect(reachesCanvas(rail.centerRight - const Offset(1, 0)), isFalse);

    // Expanded, the panel resizes and the slider follows it.
    shellProvider.isSidePanelExpanded = true;
    await tester.pump();
    final Rect panel = tester.getRect(find.byKey(Keys.sidePanelCard));
    await tester.dragFrom(panel.centerRight - const Offset(1, 0), const Offset(-40, 0));
    await tester.pump();
    expect(tester.getRect(find.byKey(Keys.sidePanelCard)).width, lessThan(panel.width));

    shellProvider.shellMode = ShellMode.hidden;
    await tester.pump();
    expect(find.byKey(Keys.sidePanelCard), findsNothing);
    expect(tester.getRect(find.byType(MainView)), screen);
    await drainTimers(tester);
  });

  testWidgets('every selection option is in view on foldables and tablets', (WidgetTester tester) async {
    for (final (Size size, FakeViewPadding padding) in <(Size, FakeViewPadding)>[
      (_landscape, _landscapePadding),
      (_unfolded, const FakeViewPadding(bottom: _homeInset)),
      (_unfolded.flipped, const FakeViewPadding(bottom: _homeInset)),
      (_tabletSide.flipped, _tabletPadding),
      (_tabletSide, _tabletPadding),
    ]) {
      await pumpEditor(tester, size, padding);
      appProvider.selectedTool = ToolKind.selector;
      appProvider.selectAll();
      await tester.pump();

      final bool hasBar = shellProvider.windowSizeClass.hasSelectionBar;
      expect(find.byKey(Keys.selectionBar), hasBar ? findsOneWidget : findsNothing);
      for (final Key key in <Key>[Keys.toolSelectorModeRectangle, Keys.toolSelectorCut]) {
        expect(find.byKey(key), findsOneWidget);
        expect(find.byKey(key).hitTestable(), findsOneWidget, reason: '$key at $size');
      }
      // Effects are offered beside the selection too.
      expect(find.byKey(Keys.effectsButton).hitTestable(), findsNWidgets(2), reason: 'effects at $size');
      expect(find.byKey(Keys.floatActionSelector).hitTestable(), findsOneWidget, reason: 'toggle at $size');
      await drainTimers(tester);
    }
  });

  testWidgets('the open panel leaves an unfolded phone half its width, also after rotating', (
    WidgetTester tester,
  ) async {
    const FakeViewPadding padding = FakeViewPadding(bottom: _homeInset);
    double panelWidth() => tester.getSize(find.byKey(Keys.sidePanelCard)).width - AppLayout.sidePanelDividerWidth;
    final double half = _unfolded.width * AppLayout.sidePanelExpandedWidthFactor;

    await pumpEditor(tester, _unfolded, padding);
    shellProvider.isSidePanelExpanded = true;
    await tester.pump();
    expect(panelWidth(), half);

    tester.view.physicalSize = _unfolded.flipped;
    await tester.pump();
    await tester.pump();
    expect(panelWidth(), AppLayout.sidePanelExpanded);

    tester.view.physicalSize = _unfolded;
    await tester.pump();
    await tester.pump();
    expect(panelWidth(), half);
    expect(tester.takeException(), isNull);
    await drainTimers(tester);
  });

  testWidgets('the open panel keeps the width it was dragged to while there is room', (WidgetTester tester) async {
    double panelWidth() => tester.getSize(find.byKey(Keys.sidePanelCard)).width - AppLayout.sidePanelDividerWidth;
    Future<void> resize(Size size) async {
      tester.view.physicalSize = size;
      await tester.pump();
      await tester.pump();
    }

    await pumpEditor(tester, _tablet, _tabletPadding);
    await resize(_tablet.flipped);
    shellProvider.isSidePanelExpanded = true;
    await resize(_tablet);
    Future<void> dragPanel(double dx) async {
      final Rect card = tester.getRect(find.byKey(Keys.sidePanelCard));
      await tester.dragFrom(card.centerRight - const Offset(1, 0), Offset(dx, 0));
      await tester.pump();
    }

    await dragPanel(150);
    final double wide = panelWidth();
    expect(wide, greaterThan(AppLayout.sidePanelExpanded));

    await resize(_tablet.flipped);
    expect(panelWidth(), _tablet.height * AppLayout.sidePanelExpandedWidthFactor);
    await resize(_tablet);
    expect(panelWidth(), wide);

    await dragPanel(-wide);
    expect(panelWidth(), AppLayout.sidePanelExpandedMin);
    await resize(Size(_tablet.width - 10, _tablet.height));
    expect(panelWidth(), AppLayout.sidePanelExpandedMin);
    await drainTimers(tester);
  });

  testWidgets('the layout holds when the system bars, and their insets, come and go', (WidgetTester tester) async {
    await pumpEditor(tester, _tablet, _tabletPadding);
    final State<StatefulWidget> canvas = tester.state(find.byType(MainView));

    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
    await tester.pump();
    await tester.pump();

    expect(find.byKey(Keys.sidePanelCard), findsOneWidget);
    expect(tester.state(find.byType(MainView)), same(canvas));
    await drainTimers(tester);
  });

  testWidgets('the selection bar covers no resize handle, and its effects menu opens upwards', (
    WidgetTester tester,
  ) async {
    await pumpEditor(tester, _unfolded.flipped, const FakeViewPadding(bottom: _homeInset));
    appProvider.selectedTool = ToolKind.brush;
    await tester.pump();
    double imageBottom() => appProvider.fromCanvas(appProvider.layers.size.bottomRight(Offset.zero)).dy;
    final double fitted = imageBottom();

    appProvider.selectedTool = ToolKind.selector;
    appProvider.selectAll();
    await tester.pump();
    final Rect bar = tester.getRect(find.byKey(Keys.selectionBar));
    expect(bar.height, SelectionBar.heightFor(AppInteractionProfiles.touch));
    expect(imageBottom() + AppInteractionProfiles.touch.dragHandleSize / 2, lessThanOrEqualTo(bar.top));

    final Finder button = find.descendant(
      of: find.byKey(Keys.selectionBar),
      matching: find.byKey(Keys.effectsButton),
    );
    await tester.tap(button);
    await tester.pump();
    await tester.pump(_menuAnimationWait);
    final Rect menu = tester.getRect(find.byType(AppOverlaySurface));
    expect(menu.bottom, tester.getRect(button).top);
    expect(menu.height, greaterThan(AppLayout.popupMenuItemHeight * 4));
    expect(menu.top, greaterThanOrEqualTo(0));
    await tester.tapAt(const Offset(1, 1));
    await tester.pump();
    await tester.pump(_menuAnimationWait);

    appProvider.clearSelectionAndRestorePreviousTool();
    appProvider.selectedTool = ToolKind.brush;
    await tester.pump();
    expect(imageBottom(), closeTo(fitted, 0.01));
    await drainTimers(tester);
  });

  testWidgets('beside an open panel, what belongs to the canvas is in view', (WidgetTester tester) async {
    await pumpEditor(tester, _tabletSide.flipped, _tabletPadding);
    appProvider.selectedTool = ToolKind.brush;
    shellProvider.isSidePanelExpanded = true;
    await tester.pump();
    final Rect panel = tester.getRect(find.byKey(Keys.sidePanelCard));
    final double middle = (panel.right + _tabletSide.height) / 2;

    appProvider.brushSize = 20;
    await tester.pump();
    expect(tester.getCenter(find.byKey(Keys.brushSizePreviewOverlay)).dx, closeTo(middle, 0.01));

    appProvider.rulerModel.setEnabled(true);
    await tester.pump();
    await tester.pump();
    expect(tester.getCenter(find.byKey(Keys.rulerAngleReadout)).dx, closeTo(middle, 0.01));
    await drainTimers(tester);
  });

  testWidgets('on a tablet the quick menu opens clear of the panel and the toolbar', (WidgetTester tester) async {
    await pumpEditor(tester, _tablet, _tabletPadding);
    appProvider.selectedTool = ToolKind.brush;
    await tester.pump();
    final Rect panel = tester.getRect(find.byKey(Keys.sidePanelCard));

    final TestGesture gesture = await tester.startGesture(
      panel.topRight + const Offset(20, 20),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await gesture.up();
    await tester.pump();
    final Offset anchor = appProvider.quickMenuModel.anchor!;
    expect(anchor.dx - AppLayout.quickMenuReach, greaterThanOrEqualTo(panel.right));
    expect(anchor.dy - AppLayout.quickMenuReach, greaterThanOrEqualTo(panel.top - AppSpacing.small));
    await drainTimers(tester);
  });

  testWidgets('a transform at the top of the canvas keeps its buttons below the toolbar', (WidgetTester tester) async {
    await pumpEditor(tester, _tablet, _tabletPadding);
    appProvider.selectedTool = ToolKind.selector;
    appProvider.selectAll();
    await tester.pump();
    // The buttons' usual place, above the content, is then behind the toolbar.
    final double toolbarBottom = _tabletPadding.top + AppLayout.shellTopBarHeight;
    shellProvider.canvasPlacement = CanvasAutoPlacement.manual;
    appProvider.canvasPan(offsetDelta: Offset(0, toolbarBottom + AppSpacing.largest - appProvider.canvasOffset.dy));
    await tester.runAsync(appProvider.startTransform);
    await tester.pump();

    final Finder icons = find.descendant(of: find.byType(TransformWidget), matching: find.byType(AppSvgIcon));
    expect(icons, findsWidgets);
    for (int i = 0; i < icons.evaluate().length; i++) {
      expect(tester.getRect(icons.at(i)).top, greaterThan(toolbarBottom));
    }
    appProvider.cancelTransform();
    await tester.pump();
    await drainTimers(tester);
  });

  testWidgets('a selection never leaves an expanded toolbar with only one zoom button', (WidgetTester tester) async {
    await pumpEditor(tester, _tablet, _tabletPadding);
    appProvider.selectedTool = ToolKind.selector;
    appProvider.selectAll();
    appProvider.rotateAboutCenter(1);
    shellProvider.canvasPlacement = CanvasAutoPlacement.manual;
    for (double width = 1100; width <= 1500; width += 10) {
      tester.view.physicalSize = Size(width, _tablet.height);
      await tester.pump();
      await tester.pump();
      expect(
        find.byKey(Keys.floatActionZoomOut).evaluate().length,
        find.byKey(Keys.floatActionZoomIn).evaluate().length,
        reason: 'at $width',
      );
    }
    await drainTimers(tester);
  });

  testWidgets('unfolded and on its side, the rail shows the brush color', (WidgetTester tester) async {
    await pumpEditor(tester, _unfolded.flipped, const FakeViewPadding(bottom: _homeInset));
    appProvider.selectedTool = ToolKind.brush;
    await tester.pumpAndSettle();

    final Rect color = tester.getRect(find.byKey(Keys.toolPanelBrushColor1));
    expect(color.bottom, lessThanOrEqualTo(tester.getRect(find.byKey(Keys.sidePanelCard)).bottom));
    await drainTimers(tester);
  });

  testWidgets('the size sheet fits a small phone, and keeps Apply by the title in a short one', (
    WidgetTester tester,
  ) async {
    for (final Size size in <Size>[_small, _small.flipped]) {
      await pumpEditor(tester, size, FakeViewPadding.zero);
      showCanvasSettings(tester.element(find.byType(MainView)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final Rect width = tester.getRect(find.byKey(Keys.canvasSettingsWidthField));
      final Rect height = tester.getRect(find.byKey(Keys.canvasSettingsHeightField));
      final Rect apply = tester.getRect(find.byKey(Keys.canvasSettingsApplyButton));
      expect(width.left, greaterThanOrEqualTo(0));
      expect(height.right, lessThanOrEqualTo(size.width));
      expect(apply.top < width.top, size.height < AppLayout.compactHeightBreakpoint);

      await tester.tap(find.byKey(Keys.canvasSettingsApplyButton));
      await tester.pumpAndSettle();
      expect(find.byKey(Keys.canvasSettingsApplyButton), findsNothing);
      await drainTimers(tester);
    }
  });

  testWidgets('without insets, as in a desktop window, the canvas has its own room', (WidgetTester tester) async {
    await pumpEditor(tester, _unfolded, FakeViewPadding.zero);

    expect(find.byKey(Keys.sidePanelCard), findsNothing);
    expect(tester.getRect(find.byType(MainView)).top, greaterThan(0));
    expect(tester.getRect(find.byType(MainView)).left, greaterThan(AppLayout.sidePanelCollapsed));
    await drainTimers(tester);
  });
}
