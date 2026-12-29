import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/reference_window_model.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/reference_window.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/picture_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Size _pictureSize = Size(300, 200);
const Offset _moveBy = Offset(-120, 90);
const Offset _strokeStep = Offset(30, 10);

/// From a quarter's corner of the picture to well inside that quarter.
const Offset _insideQuarter = Offset(30, 30);

/// Past the time a finger may rest before a tap becomes something else.
const Duration _tapDeadline = Duration(milliseconds: 150);

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;

  ReferenceWindowModel window() => appProvider.referenceWindow;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences)..selectedTool = ToolKind.brush;
  });

  /// Pumps the editor's canvas with a reference picture beside it.
  Future<void> pumpWindow(WidgetTester tester, {Size? surface}) async {
    if (surface != null) {
      await tester.binding.setSurfaceSize(surface);
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await tester.runAsync(() async => window().show(await createQuartersPicture(_pictureSize)));
    await tester.pumpWidget(
      buildMainViewHarness(preferences: preferences, appProvider: appProvider, shellProvider: ShellProvider()),
    );
    await tester.pump();
  }

  Rect windowRect(WidgetTester tester) => tester.getRect(find.byKey(Keys.referenceWindow));
  Rect pictureRect(WidgetTester tester) => tester.getRect(find.byKey(Keys.referenceWindowPicture));

  testWidgets('shows only while it is open', (WidgetTester tester) async {
    await pumpWindow(tester);
    expect(find.byKey(Keys.referenceWindow), findsOneWidget);

    await tester.tap(find.byKey(Keys.referenceWindowCloseButton));
    await tester.pump();
    expect(find.byKey(Keys.referenceWindow), findsNothing);
    expect(window().picture, isNotNull);
  });

  testWidgets('its title bar moves it and its corner resizes it', (WidgetTester tester) async {
    await pumpWindow(tester);
    final Rect before = windowRect(tester);

    await tester.dragFrom(
      tester.getTopLeft(find.byKey(Keys.referenceWindowTitleBar)) + const Offset(20, 10),
      _moveBy,
    );
    await tester.pump();
    expect(windowRect(tester), before.shift(_moveBy));

    await tester.drag(find.byKey(Keys.referenceWindowResizeCorner), const Offset(-40, 60));
    await tester.pump();
    expect(windowRect(tester).topLeft, before.shift(_moveBy).topLeft);
    expect(windowRect(tester).size, before.size + const Offset(-40, 60));
  });

  testWidgets('stays in view, with its controls, on a phone', (WidgetTester tester) async {
    const Size phone = Size(360, 640);
    await pumpWindow(tester, surface: phone);
    await tester.drag(find.byKey(Keys.referenceWindowResizeCorner), const Offset(-500, -500));
    await tester.dragFrom(
      tester.getTopLeft(find.byKey(Keys.referenceWindowTitleBar)) + const Offset(20, 10),
      const Offset(900, 900),
    );
    await tester.pump();

    expect((Offset.zero & phone).contains(windowRect(tester).topLeft), isTrue);
    expect(windowRect(tester).right, lessThanOrEqualTo(phone.width));
    expect(windowRect(tester).bottom, lessThanOrEqualTo(phone.height));
    for (final Key button in <Key>[
      Keys.referenceWindowPaletteButton,
      Keys.referenceWindowChooseButton,
      Keys.referenceWindowCloseButton,
    ]) {
      expect(find.byKey(button).hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap picks the color under it', (WidgetTester tester) async {
    await pumpWindow(tester);
    await tester.tapAt(pictureRect(tester).topRight + const Offset(-30, 30));
    await tester.pump();

    expect(appProvider.brushColor, isColorNear(quarterTopRight));
    expect(find.byKey(Keys.referenceWindowPickBubble), findsNothing);
  });

  testWidgets('pressing and dragging shows the color, and lifting takes it', (WidgetTester tester) async {
    await pumpWindow(tester);
    final Color before = appProvider.brushColor;
    final Rect picture = pictureRect(tester);
    Color bubble() =>
        ((tester.widget<Container>(find.byKey(Keys.referenceWindowPickBubble)).decoration!) as BoxDecoration).color!;

    final TestGesture finger = await tester.startGesture(picture.topLeft + _insideQuarter);
    await tester.pump(_tapDeadline);
    expect(bubble(), isColorNear(quarterTopLeft));

    await finger.moveTo(picture.bottomLeft + const Offset(30, -30));
    await tester.pump();
    expect(bubble(), isColorNear(quarterBottomLeft));
    expect(appProvider.brushColor, before, reason: 'nothing is taken until the finger lifts');

    await finger.up();
    await tester.pump();
    expect(appProvider.brushColor, isColorNear(quarterBottomLeft));
    expect(find.byKey(Keys.referenceWindowPickBubble), findsNothing);
  });

  testWidgets('lifting beside the picture takes nothing', (WidgetTester tester) async {
    await pumpWindow(tester);
    final Color before = appProvider.brushColor;
    final TestGesture finger = await tester.startGesture(pictureRect(tester).topLeft + _insideQuarter);
    await finger.moveBy(const Offset(-200, 0));
    await finger.up();
    await tester.pump();
    expect(appProvider.brushColor, before);
  });

  testWidgets('a pinch zooms and takes no color', (WidgetTester tester) async {
    await pumpWindow(tester);
    final Color before = appProvider.brushColor;
    final Offset middle = pictureRect(tester).center;

    final TestGesture first = await tester.startGesture(middle - const Offset(20, 0), pointer: 1);
    await tester.pump(_tapDeadline);
    final TestGesture second = await tester.startGesture(middle + const Offset(20, 0), pointer: 2);
    for (int step = 0; step < 4; step++) {
      await first.moveBy(const Offset(-15, 0));
      await second.moveBy(const Offset(15, 0));
      await tester.pump();
    }
    expect(window().isZoomed, isTrue);
    expect(find.byKey(Keys.referenceWindowPickBubble), findsNothing);

    await first.up();
    await second.moveBy(const Offset(0, 25));
    await tester.pump();
    await second.up();
    await tester.pump();
    expect(appProvider.brushColor, before);

    // The next single tap picks again.
    await tester.tapAt(middle - const Offset(40, 40));
    await tester.pump();
    expect(appProvider.brushColor, isColorNear(quarterTopLeft));
  });

  testWidgets('the wheel zooms, a right-drag moves, and Fit shows all of it', (WidgetTester tester) async {
    await pumpWindow(tester);
    final Offset middle = pictureRect(tester).center;
    final double canvasScale = appProvider.layers.scale;
    expect(find.byKey(Keys.referenceWindowFitButton), findsNothing);

    final TestPointer wheel = TestPointer(1, PointerDeviceKind.mouse)..hover(middle);
    await tester.sendEventToBinding(wheel.scroll(const Offset(0, -400)));
    await tester.pump();
    expect(window().isZoomed, isTrue);
    expect(appProvider.layers.scale, canvasScale, reason: 'the canvas behind it does not zoom');

    final Size viewport = pictureRect(tester).size;
    final Rect before = window().pictureRect(viewport);
    final TestGesture mouse = await tester.startGesture(
      middle,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await mouse.moveBy(const Offset(12, 8));
    await mouse.up();
    await tester.pump();
    expect(window().pictureRect(viewport).topLeft, before.topLeft + const Offset(12, 8));
    expect(appProvider.quickMenuModel.isOpen, isFalse);

    await tester.tap(find.byKey(Keys.referenceWindowFitButton));
    await tester.pump();
    expect(window().isZoomed, isFalse);
  });

  testWidgets('a trackpad pinch zooms', (WidgetTester tester) async {
    await pumpWindow(tester);
    final TestGesture trackpad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    final Offset middle = pictureRect(tester).center;
    await trackpad.panZoomStart(middle);
    await trackpad.panZoomUpdate(middle, scale: 2);
    await trackpad.panZoomUpdate(middle, scale: 3);
    await trackpad.panZoomEnd();
    await tester.pump();
    expect(window().isZoomed, isTrue);
  });

  testWidgets('painting beside it reaches the canvas, and on it does not', (WidgetTester tester) async {
    await pumpWindow(tester);
    int actionCount() => appProvider.layers.selectedLayer.actionStack.length;
    final int before = actionCount();
    final Rect frame = windowRect(tester);

    final TestGesture onPicture = await tester.startGesture(frame.center, kind: PointerDeviceKind.mouse);
    await onPicture.moveBy(_strokeStep);
    await onPicture.up();
    await tester.pump();
    expect(actionCount(), before);

    final TestGesture beside = await tester.startGesture(
      Offset(frame.left - 100, frame.center.dy),
      kind: PointerDeviceKind.mouse,
    );
    await beside.moveBy(_strokeStep);
    await beside.up();
    await tester.pump();
    expect(actionCount(), before + 1);
    cancelThumbnailRebuilds(appProvider.layers);
  });

  testWidgets('is no part of the artwork', (WidgetTester tester) async {
    await pumpWindow(tester);
    await tester.runAsync(() async {
      final ui.Image artwork = await appProvider.layers.capturePainterToImage();
      final Set<int> bytes = (await pixelsOf(artwork.clone())).toSet();
      expect(bytes, hasLength(lessThanOrEqualTo(2)), reason: 'only the plain background layer');
    });
    expect(appProvider.layers.hasChanged, isFalse);
  });

  testWidgets('the bubble goes below the pointer at the top edge', (WidgetTester tester) async {
    await tester.runAsync(() async => window().show(await createQuartersPicture(_pictureSize)));
    await tester.pumpWidget(
      buildLocalizedScaffoldTestApp(
        bodyBuilder: (BuildContext _) =>
            ReferenceWindow(appProvider: appProvider, area: const Rect.fromLTWH(0, 0, 400, 400)),
      ),
    );
    final Offset press = pictureRect(tester).topLeft + const Offset(40, 4);
    final TestGesture finger = await tester.startGesture(press);
    await tester.pump(_tapDeadline);
    expect(tester.getRect(find.byKey(Keys.referenceWindowPickBubble)).top, greaterThan(press.dy));
    await finger.up();
    await tester.pump();
  });
}
