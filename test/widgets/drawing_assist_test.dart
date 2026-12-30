import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/haptic_recorder.dart';
import '../helpers/widget_test_harness.dart';

/// Lets the QuickShape hold timer expire while the pointer rests.
const Duration _restPastHold = Duration(milliseconds: 700);

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;
  late ShellProvider shellProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    shellProvider = ShellProvider();
  });

  Future<Offset> pumpCanvas(WidgetTester tester) async {
    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: shellProvider,
        preferences: preferences,
        app: appProvider,
        layers: appProvider.layers,
        child: buildLocalizedTestApp(
          home: const Scaffold(body: SizedBox.expand(child: MainView())),
        ),
      ),
    );
    await tester.pump();
    return tester.getTopLeft(find.byType(CanvasGestureHandler)) + const Offset(100, 120);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
    // Let the gesture banner finish fading out.
    for (int frame = 0; frame < 4; frame++) {
      await tester.pump(AppDefaults.toolPanelRevealAnimationDuration);
    }
  }

  StrokeAction lastStroke() => appProvider.layers.selectedLayer.lastUserAction! as StrokeAction;

  /// Draws a wobbly, nearly straight mouse stroke and returns the gesture
  /// still pressed at its end.
  Future<TestGesture> drawWobblyLine(WidgetTester tester, Offset start) async {
    final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
    for (int i = 1; i <= 30; i++) {
      await gesture.moveTo(start + Offset(i * 8.0, math.sin(i * 1.3) * 2));
    }
    return gesture;
  }

  group('StreamLine', () {
    testWidgets('smooths jitter and catches up to the pointer on lift', (WidgetTester tester) async {
      await preferences.setStreamLine(AppDrawingAssist.streamLineMax);
      appProvider.selectedTool = ToolKind.pencil;
      final Offset start = await pumpCanvas(tester);

      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      // Jitter well inside the string never reaches the canvas.
      for (int i = 0; i < 10; i++) {
        await gesture.moveTo(start + Offset(i.isEven ? 4 : -4, i.isEven ? -3 : 3));
      }
      expect(lastStroke().positions, hasLength(2), reason: 'only the stroke start');

      await gesture.moveTo(start + const Offset(200, 0));
      final Offset end = start + const Offset(200, 0);
      await gesture.up();
      await settle(tester);

      final Offset lastCanvas = lastStroke().positions.last;
      expect((lastCanvas - appProvider.toCanvas(end)).distance, lessThan(0.001));
    });

    testWidgets('brush strokes catch up to the pointer too', (WidgetTester tester) async {
      await preferences.setStreamLine(AppDrawingAssist.streamLineMax);
      appProvider.selectedTool = ToolKind.brush;
      final Offset start = await pumpCanvas(tester);

      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.stylus);
      await gesture.moveTo(start + const Offset(150, 0));
      await gesture.up();
      await settle(tester);

      final StrokeAction stroke = lastStroke();
      expect(stroke.action, ActionType.brush);
      expect((stroke.positions.last - appProvider.toCanvas(start + const Offset(150, 0))).distance, lessThan(0.001));
    });
  });

  testWidgets('the pen eraser end is stabilized and catches up too', (WidgetTester tester) async {
    await preferences.setStreamLine(AppDrawingAssist.streamLineMax);
    appProvider.selectedTool = ToolKind.brush;
    final Offset start = await pumpCanvas(tester);

    final TestGesture gesture = await tester.startGesture(
      start,
      kind: PointerDeviceKind.invertedStylus,
      buttons: kStylusContact | kSecondaryStylusButton,
    );
    await gesture.moveTo(start + const Offset(6, 0));
    expect(lastStroke().positions, hasLength(2), reason: 'jitter inside the string is held back');
    await gesture.moveTo(start + const Offset(160, 0));
    await gesture.up();
    await settle(tester);

    final StrokeAction stroke = lastStroke();
    expect(stroke.action, ActionType.eraser);
    expect((stroke.positions.last - appProvider.toCanvas(start + const Offset(160, 0))).distance, lessThan(0.001));
  });

  group('QuickShape', () {
    testWidgets('resting at the end of a stroke snaps it to a line, undoable', (WidgetTester tester) async {
      appProvider.selectedTool = ToolKind.pencil;
      final Offset start = await pumpCanvas(tester);

      final TestGesture gesture = await drawWobblyLine(tester, start);
      final StrokeAction stroke = lastStroke();
      expect(stroke.positions.length, greaterThan(2));

      final HapticRecorder haptics = HapticRecorder();
      await tester.pump(_restPastHold);
      expect(stroke.positions, hasLength(2));
      expect(find.text('Line'), findsOneWidget);
      expect(haptics.impacts, <String>[HapticRecorder.medium]);

      // Moves after the snap leave the clean shape alone.
      await gesture.moveBy(const Offset(40, 40));
      await gesture.up();
      await settle(tester);
      expect(identical(lastStroke(), stroke), isTrue);
      expect(stroke.positions, hasLength(2));
      expect(find.text('Line'), findsNothing, reason: 'the banner fades');

      await appProvider.undoAction();
      expect(appProvider.layers.selectedLayer.actionStack.contains(stroke), isFalse);
      await appProvider.redoAction();
      expect(lastStroke().positions, hasLength(2), reason: 'redo brings back the snapped shape');
      await settle(tester);
    });

    testWidgets('a closed brush stroke snaps to an ellipse', (WidgetTester tester) async {
      appProvider.selectedTool = ToolKind.brush;
      final Offset start = await pumpCanvas(tester);

      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.stylus);
      for (int i = 0; i <= 60; i++) {
        final double t = 2 * math.pi * i / 60;
        await gesture.moveTo(start + Offset(120 + 120 * math.cos(t + math.pi), 80 * math.sin(t)));
      }
      await tester.pump(_restPastHold);
      await gesture.up();
      await settle(tester);

      expect(lastStroke().positions.length, AppDrawingAssist.quickShapeCurveSegments + 1);
    });

    testWidgets('does nothing when turned off or while still moving', (WidgetTester tester) async {
      await preferences.setQuickShape(false);
      appProvider.selectedTool = ToolKind.pencil;
      final Offset start = await pumpCanvas(tester);

      final TestGesture gesture = await drawWobblyLine(tester, start);
      final int drawn = lastStroke().positions.length;
      await tester.pump(_restPastHold);
      await gesture.up();
      await settle(tester);
      expect(lastStroke().positions, hasLength(drawn));
    });

    testWidgets('a freeform scribble is left as drawn', (WidgetTester tester) async {
      appProvider.selectedTool = ToolKind.pencil;
      final Offset start = await pumpCanvas(tester);

      final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      for (int i = 1; i <= 80; i++) {
        await gesture.moveTo(start + Offset(i * 3.0, math.sin(i / 2) * 30 + math.sin(i / 7) * 40));
      }
      final int drawn = lastStroke().positions.length;
      await tester.pump(_restPastHold);
      await gesture.up();
      await settle(tester);
      expect(lastStroke().positions, hasLength(drawn));
    });
  });

  group('finger taps', () {
    Future<void> tapFingers(WidgetTester tester, Offset at, int fingers) async {
      final List<TestGesture> touches = <TestGesture>[
        for (int i = 0; i < fingers; i++)
          await tester.startGesture(at + Offset(i * 60.0, 0), kind: PointerDeviceKind.touch, pointer: 20 + i),
      ];
      for (final TestGesture touch in touches) {
        await touch.up();
      }
      await tester.pump();
    }

    testWidgets('two fingers undo, three fingers redo', (WidgetTester tester) async {
      appProvider.selectedTool = ToolKind.pencil;
      final Offset start = await pumpCanvas(tester);
      final TestGesture stroke = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      await stroke.moveBy(const Offset(80, 0));
      await stroke.up();
      await settle(tester);
      final int drawnCount = appProvider.layers.selectedLayer.actionStack.length;

      await tapFingers(tester, start, AppDrawingAssist.undoTapFingers);
      await tester.pump();
      expect(appProvider.layers.selectedLayer.actionStack.length, drawnCount - 1);
      expect(find.text('Undo'), findsOneWidget);

      await tapFingers(tester, start, AppDrawingAssist.redoTapFingers);
      await tester.pump();
      expect(appProvider.layers.selectedLayer.actionStack.length, drawnCount);
      expect(find.text('Redo'), findsOneWidget);
      await settle(tester);

      // Nothing left to redo: a further three-finger tap is a no-op.
      await tapFingers(tester, start, AppDrawingAssist.redoTapFingers);
      expect(appProvider.layers.selectedLayer.actionStack.length, drawnCount);
      await settle(tester);
    });

    testWidgets('still undo after a held finger opened the quick menu', (WidgetTester tester) async {
      final Offset start = await pumpCanvas(tester);
      for (final bool isCancelled in <bool>[false, true]) {
        appProvider.layers.addLayerAbove(undoName: 'Add Layer');
        final TestGesture held = await tester.startGesture(start, pointer: 60);
        await tester.pump(AppInteraction.quickMenuHoldDelay * 2);
        expect(appProvider.quickMenuModel.isOpen, isTrue);
        await (isCancelled ? held.cancel() : held.up());
        appProvider.quickMenuModel.close();
        await tester.pump();
        expect(appProvider.undoProvider.canUndo, isTrue, reason: 'the hold itself is no tap');

        await tapFingers(tester, start, AppDrawingAssist.undoTapFingers);
        expect(appProvider.undoProvider.canUndo, isFalse);
        await settle(tester);
      }
    });

    testWidgets('are ignored when turned off, and a pen landing cancels them', (WidgetTester tester) async {
      appProvider.selectedTool = ToolKind.pencil;
      final Offset start = await pumpCanvas(tester);
      final TestGesture stroke = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
      await stroke.moveBy(const Offset(80, 0));
      await stroke.up();
      await settle(tester);
      final int drawnCount = appProvider.layers.selectedLayer.actionStack.length;

      await preferences.setFingerTapGestures(false);
      await tapFingers(tester, start, AppDrawingAssist.undoTapFingers);
      expect(appProvider.layers.selectedLayer.actionStack.length, drawnCount);

      await preferences.setFingerTapGestures(true);
      final TestGesture first = await tester.startGesture(start, kind: PointerDeviceKind.touch, pointer: 40);
      final TestGesture second = await tester.startGesture(
        start + const Offset(60, 0),
        kind: PointerDeviceKind.touch,
        pointer: 41,
      );
      final TestGesture pen = await tester.startGesture(
        start + const Offset(0, 200),
        kind: PointerDeviceKind.stylus,
        pointer: 42,
      );
      await pen.up();
      await first.up();
      await second.up();
      await settle(tester);
      expect(
        appProvider.layers.selectedLayer.actionStack.length,
        greaterThanOrEqualTo(drawnCount),
        reason: 'the pen dot may add a stroke, but nothing is undone',
      );

      // A cancelled touch is never a tap.
      final TestGesture cancelled = await tester.startGesture(start, kind: PointerDeviceKind.touch, pointer: 50);
      final TestGesture other = await tester.startGesture(
        start + const Offset(60, 0),
        kind: PointerDeviceKind.touch,
        pointer: 51,
      );
      final int beforeCancel = appProvider.layers.selectedLayer.actionStack.length;
      await cancelled.cancel();
      await other.up();
      await settle(tester);
      expect(appProvider.layers.selectedLayer.actionStack.length, beforeCancel);
    });
  });
}
