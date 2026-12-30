import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/quick_menu_geometry.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';

import '../helpers/haptic_recorder.dart';
import '../helpers/widget_test_harness.dart';

const Size _viewSize = Size(1200, 800);

/// Past the time a finger rests before the quick menu opens.
const Duration _holdTime = Duration(milliseconds: 500);

/// Half the distance between two twisting fingers.
const double _twistRadius = 80;

/// Long enough for the banners and readouts of a gesture to fade.
const Duration _fadeTime = Duration(seconds: 10);

const List<String> _tick = <String>[HapticRecorder.tick];
const List<String> _light = <String>[HapticRecorder.light];
const List<String> _medium = <String>[HapticRecorder.medium];

/// The haptics of the canvas gestures, as the table in UX.md lists them.
void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;
  late ShellProvider shellProvider;
  late HapticRecorder haptics;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    appProvider.selectedTool = ToolKind.pencil;
    shellProvider = ShellProvider()..isSidePanelExpanded = false;
  });

  /// Pumps the canvas, starts recording and returns a point well inside it.
  Future<Offset> pumpCanvas(WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = _viewSize;
    await tester.pumpWidget(
      buildMainViewHarness(preferences: preferences, appProvider: appProvider, shellProvider: shellProvider),
    );
    await tester.pump();
    haptics = HapticRecorder();
    return tester.getCenter(find.byType(CanvasGestureHandler));
  }

  /// Twists two fingers around [center] from upright to each of [degrees].
  Future<void> twist(WidgetTester tester, Offset center, List<double> degrees) async {
    Offset finger(double turn) => Offset.fromDirection(degreesToRadians(turn), _twistRadius);
    final TestGesture first = await tester.startGesture(center - finger(0), pointer: 11);
    final TestGesture second = await tester.startGesture(center + finger(0), pointer: 12);
    for (final double turn in degrees) {
      await first.moveTo(center - finger(turn));
      await second.moveTo(center + finger(turn));
      await tester.pump();
    }
    await first.up();
    await second.up();
    await tester.pump(_fadeTime);
  }

  testWidgets('holding a finger buzzes as the quick menu opens, and each slot it slides onto ticks', (
    WidgetTester tester,
  ) async {
    final Offset point = await pumpCanvas(tester);
    final TestGesture finger = await tester.startGesture(point);
    expect(haptics.impacts, isEmpty);
    await tester.pump(_holdTime);
    expect(haptics.impacts, _medium);
    haptics.impacts.clear();

    final Offset center = tester.getTopLeft(find.byType(CanvasGestureHandler)) + appProvider.quickMenuModel.anchor!;
    Offset slot(int index) =>
        quickMenuSlotCenter(center: center, index: index, count: appProvider.quickMenuSlots.length);
    await finger.moveTo(slot(0));
    await finger.moveTo(slot(0) + const Offset(1, 1));
    expect(haptics.impacts, _tick, reason: 'moving about on a slot stays quiet');
    await finger.moveTo(slot(1));
    expect(haptics.impacts, haptics.times(HapticRecorder.tick, 2));
    await finger.moveTo(center);
    expect(haptics.impacts, haptics.times(HapticRecorder.tick, 2), reason: 'nothing to pick in the middle');
    await finger.up();
    await tester.pump(_fadeTime);
  });

  testWidgets('a right-click opens the quick menu without a haptic', (WidgetTester tester) async {
    final Offset point = await pumpCanvas(tester);
    final TestGesture mouse = await tester.startGesture(
      point,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await mouse.up();
    await tester.pump();

    expect(appProvider.quickMenuModel.isOpen, isTrue);
    expect(haptics.impacts, isEmpty);
  });

  testWidgets('twisting the view buzzes once as it lands on 45°', (WidgetTester tester) async {
    final Offset center = await pumpCanvas(tester);

    await twist(tester, center, <double>[10, 20, 30]);
    expect(haptics.impacts, isEmpty);

    await twist(tester, center, <double>[8, 16, 17, 16]);
    expect(radiansToDegrees(appProvider.canvasRotation), closeTo(45, 1e-6));
    expect(haptics.impacts, _medium, reason: 'resting on the snap stays quiet');
  });

  testWidgets('a slow twist buzzes at each 45° it passes', (WidgetTester tester) async {
    final Offset center = await pumpCanvas(tester);

    await twist(tester, center, <double>[for (double turn = 1; turn <= 100; turn++) turn]);
    expect(radiansToDegrees(appProvider.canvasRotation), closeTo(100, 1e-6));
    expect(haptics.impacts, haptics.times(HapticRecorder.medium, 2));
  });

  testWidgets('a Mac trackpad feels the view snap', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      final Offset center = await pumpCanvas(tester);
      await twist(tester, center, <double>[15, 30, 45]);
      expect(haptics.trackpadTaps, hasLength(1));
      expect(haptics.impacts, isEmpty);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('swinging the ruler buzzes at each 15° it catches', (WidgetTester tester) async {
    await pumpCanvas(tester);
    appProvider.rulerModel.setEnabled(true);
    await tester.pump();
    await tester.pump();
    final Offset pivot = tester.getCenter(find.byKey(Keys.rulerStartGrip));
    final Offset grip = tester.getCenter(find.byKey(Keys.rulerEndGrip));
    final TestGesture gesture = await tester.startGesture(grip, kind: PointerDeviceKind.mouse);
    Future<void> swingTo(double degrees) async {
      await gesture.moveTo(pivot + Offset.fromDirection(-degreesToRadians(degrees), (grip - pivot).distance));
      await tester.pump();
    }

    await swingTo(8);
    expect(haptics.impacts, isEmpty);
    await swingTo(15.2);
    await swingTo(14.8);
    expect(haptics.impacts, _medium, reason: 'both catch the same 15°');
    await swingTo(22);
    await swingTo(30.2);
    expect(haptics.impacts, haptics.times(HapticRecorder.medium, 2));
    await gesture.up();
    await tester.pump(_fadeTime);
  });

  testWidgets('the symmetry axis buzzes on a midline and on a caught angle', (WidgetTester tester) async {
    appProvider.symmetryModel.setMode(SymmetryMode.vertical);
    await pumpCanvas(tester);
    final Offset center = tester.getCenter(find.byKey(Keys.symmetryCenterHandle));
    final TestGesture mover = await tester.startGesture(center, kind: PointerDeviceKind.mouse);
    await mover.moveTo(center + const Offset(80, 80));
    await tester.pump();
    expect(haptics.impacts, isEmpty);
    await mover.moveTo(center + const Offset(80, 1));
    await tester.pump();
    expect(haptics.impacts, _medium, reason: 'caught the horizontal midline');
    await mover.moveTo(center);
    await tester.pump();
    expect(haptics.impacts, haptics.times(HapticRecorder.medium, 2), reason: 'and the vertical one');
    await mover.up();
    await tester.pump(_fadeTime);
    haptics.impacts.clear();

    final TestGesture turner = await tester.startGesture(
      tester.getCenter(find.byKey(Keys.symmetryRotateHandle)),
      kind: PointerDeviceKind.mouse,
    );
    Future<void> turnTo(double radians) async {
      await turner.moveTo(
        center + Offset(math.sin(radians), -math.cos(radians)) * AppDrawingAssist.symmetryRotateHandleDistance,
      );
      await tester.pump();
    }

    await turnTo(math.pi / 2 - 0.2);
    expect(haptics.impacts, isEmpty);
    await turnTo(math.pi / 2 - 0.02);
    await turnTo(math.pi / 2 - 0.01);
    expect(haptics.impacts, _medium);
    await turner.up();
    await tester.pump(_fadeTime);
  });

  testWidgets('the brush size slider taps once at each end', (WidgetTester tester) async {
    appProvider.brushSize = 10;
    await pumpCanvas(tester);
    final Offset start = tester.getCenter(find.byKey(Keys.brushSizeEdgeSlider));
    final TestGesture gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(0, -30));
    await gesture.moveBy(const Offset(0, -10));
    expect(haptics.impacts, isEmpty);

    await gesture.moveBy(const Offset(0, -600));
    await gesture.moveBy(const Offset(0, -20));
    expect(appProvider.brushSizeSliderFraction, 1);
    expect(haptics.impacts, _light);

    await gesture.moveBy(const Offset(0, 1200));
    expect(appProvider.brushSizeSliderFraction, 0);
    expect(haptics.impacts, haptics.times(HapticRecorder.light, 2));
    await gesture.up();
    await tester.pump(_fadeTime);
  });

  testWidgets('a two-finger tap that undoes gives a light tap', (WidgetTester tester) async {
    final Offset point = await pumpCanvas(tester);
    appProvider.layers.addLayerAbove(undoName: 'Add Layer');
    final TestGesture first = await tester.startGesture(point, pointer: 21);
    final TestGesture second = await tester.startGesture(point + const Offset(60, 0), pointer: 22);
    await first.up();
    await second.up();
    await tester.pump();

    expect(appProvider.undoProvider.canUndo, isFalse);
    expect(haptics.impacts, _light);
    await tester.pump(_fadeTime);
  });
}
