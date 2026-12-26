import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/ruler_painter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/painting_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Size _viewSize = Size(1200, 800);

/// Half the ruler's on-screen thickness: how far each snapping edge sits from
/// its centre line.
const double _halfThickness = AppDrawingAssist.rulerThicknessScreen / 2;

/// Where, beside the ruler's lower edge, the test strokes start (screen
/// pixels below that edge): well inside the snap reach.
const double _besideEdge = 14;

/// How far a wobbly test hand strays from a straight line, in screen pixels.
const double _wobble = 9;

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;
  late ShellProvider shellProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = AppPreferences();
    await preferences.getPref();
    appProvider = AppProvider(preferences: preferences);
    appProvider.selectedTool = ToolKind.pencil;
    shellProvider = ShellProvider();
  });

  RulerModel ruler() => appProvider.rulerModel;

  Future<void> pumpCanvas(WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = _viewSize;
    await tester.pumpWidget(
      buildMainViewHarness(preferences: preferences, appProvider: appProvider, shellProvider: shellProvider),
    );
    await tester.pump();
  }

  /// Turns the ruler on and lets the guide place it (one frame to build, one
  /// to show the placed ruler).
  Future<void> turnRulerOn(WidgetTester tester) async {
    ruler().setEnabled(true);
    await tester.pump();
    await tester.pump();
  }

  Offset rulerCenterOnScreen(WidgetTester tester) => tester.getCenter(find.byKey(Keys.rulerBody));

  /// The canvas-space y of the ruler's lower edge while it lies level.
  double lowerEdgeCanvasY(WidgetTester tester) =>
      appProvider.toCanvas(rulerCenterOnScreen(tester) + const Offset(0, _halfThickness)).dy;

  /// Draws a wobbly, roughly horizontal stroke of [length] screen pixels from
  /// [start], ending with the pointer still down; returns the gesture.
  Future<TestGesture> wobblyStroke(
    WidgetTester tester,
    Offset start, {
    double length = 300,
    PointerDeviceKind kind = PointerDeviceKind.mouse,
  }) async {
    final TestGesture gesture = await tester.startGesture(start, kind: kind);
    await tester.pump();
    const int steps = 12;
    for (int step = 1; step <= steps; step++) {
      final double wobble = step.isEven ? _wobble : -_wobble;
      await gesture.moveTo(start + Offset(length * step / steps, wobble));
      await tester.pump();
    }
    return gesture;
  }

  void expectAllOnLine(List<Offset> points, double y, {String? reason}) {
    expect(points, isNotEmpty);
    for (final Offset point in points) {
      expect(point.dy, closeTo(y, 1e-6), reason: reason);
    }
  }

  group('the guide', () {
    testWidgets('shows level in the middle of the view only while on for a tool that follows it', (
      WidgetTester tester,
    ) async {
      await pumpCanvas(tester);
      expect(find.byKey(Keys.rulerGuide), findsNothing);

      await turnRulerOn(tester);
      expect(find.byKey(Keys.rulerGuide), findsOneWidget);
      expect(find.byKey(Keys.rulerStartGrip), findsOneWidget);
      expect(find.byKey(Keys.rulerEndGrip), findsOneWidget);
      expect(find.text('0°'), findsOneWidget, reason: 'the angle readout');
      final Offset center = rulerCenterOnScreen(tester);
      expect((center - _viewSize.center(Offset.zero)).distance, lessThan(1));

      for (final ToolKind tool in <ToolKind>[ToolKind.rectangle, ToolKind.circle, ToolKind.fill, ToolKind.selector]) {
        appProvider.selectedTool = tool;
        await tester.pump();
        expect(find.byKey(Keys.rulerGuide), findsNothing, reason: '$tool never follows the ruler');
      }
      for (final ToolKind tool in <ToolKind>[ToolKind.line, ToolKind.brush, ToolKind.eraser, ToolKind.smudge]) {
        appProvider.selectedTool = tool;
        await tester.pump();
        expect(find.byKey(Keys.rulerGuide), findsOneWidget, reason: '$tool follows the ruler');
      }
    });

    testWidgets('recentring lays it back in the middle of the view', (WidgetTester tester) async {
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      ruler()
        ..moveCenter(appProvider.toCanvas(const Offset(-900, -900)))
        ..recenter();
      await tester.pump();
      await tester.pump();
      expect((rulerCenterOnScreen(tester) - _viewSize.center(Offset.zero)).distance, lessThan(1));
    });

    testWidgets('dragging the middle moves it with the pointer', (WidgetTester tester) async {
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      final Offset centerBefore = ruler().center!;
      // Grabbed off-centre: the point grabbed stays under the pointer.
      final Offset grab = rulerCenterOnScreen(tester) + const Offset(60, 6);
      const Offset drag = Offset(80, -60);
      await dragLikeHuman(tester, grab, grab + drag);
      await tester.pump();

      final Offset moved = ruler().center! - centerBefore;
      final Offset expected = appProvider.deltaToCanvas(drag);
      expect(moved.dx, closeTo(expected.dx, 0.01));
      expect(moved.dy, closeTo(expected.dy, 0.01));
      // Let the middle's double-tap recognizer time out.
      await tester.pump(kDoubleTapTimeout);
    });

    testWidgets('dragging a grip swings it around the other end, snapping to 15° steps', (
      WidgetTester tester,
    ) async {
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      final Offset pivot = tester.getCenter(find.byKey(Keys.rulerStartGrip));
      final Offset grip = tester.getCenter(find.byKey(Keys.rulerEndGrip));
      final double radius = (grip - pivot).distance;

      final TestGesture gesture = await tester.startGesture(grip, kind: PointerDeviceKind.mouse);
      // Swing the end up to just past 30° (counterclockwise on screen).
      const double target = 30.6 * math.pi / 180;
      const int steps = 10;
      for (int step = 1; step <= steps; step++) {
        await gesture.moveTo(pivot + Offset.fromDirection(-target * step / steps, radius));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();

      expect(ruler().protractorDegrees, closeTo(30, 1e-9), reason: 'snapped onto 30°');
      expect(find.text('30°'), findsOneWidget);
      final Offset pivotAfter = tester.getCenter(find.byKey(Keys.rulerStartGrip));
      expect((pivotAfter - pivot).distance, lessThan(0.5), reason: 'the far end stays put');
    });

    testWidgets('double-tapping the middle makes it level, then plumb', (WidgetTester tester) async {
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      ruler().setProtractorDegrees(30);
      await tester.pump();

      Future<void> doubleTapMiddle() async {
        final Offset target = rulerCenterOnScreen(tester);
        await tapLikeHumanWithoutSettling(tester, target);
        await tester.pump(const Duration(milliseconds: 60));
        await tapLikeHumanWithoutSettling(tester, target);
        await tester.pumpAndSettle();
      }

      await doubleTapMiddle();
      expect(ruler().protractorWholeDegrees, 0);
      await doubleTapMiddle();
      expect(ruler().protractorWholeDegrees, 90);
    });
  });

  group('strokes beside it', () {
    testWidgets('a pencil stroke follows the edge it starts beside, however the hand wobbles', (
      WidgetTester tester,
    ) async {
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      final Offset start = rulerCenterOnScreen(tester) + const Offset(-150, _halfThickness + _besideEdge);

      final TestGesture gesture = await wobblyStroke(tester, start);
      // The brush ring rides the edge too, where the paint lands.
      final Offset ring = appProvider.brushSizePreviewPosition!;
      expect(ring.dy, closeTo(rulerCenterOnScreen(tester).dy + _halfThickness, 1e-6));
      await gesture.up();
      await tester.pump();

      final StrokeAction stroke = appProvider.layers.selectedLayer.lastUserAction! as StrokeAction;
      expectAllOnLine(stroke.positions, lowerEdgeCanvasY(tester));
      expect(stroke.positions.last.dx, closeTo(appProvider.toCanvas(start + const Offset(300, 0)).dx, 1e-6));
      await tester.pump(AppDefaults.thumbnailDebounceDuration);
    });

    testWidgets('a brush stroke above it follows the top edge; one far from it draws freely', (
      WidgetTester tester,
    ) async {
      appProvider.selectedTool = ToolKind.brush;
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      final Offset center = rulerCenterOnScreen(tester);
      final double topEdgeY = appProvider.toCanvas(center - const Offset(0, _halfThickness)).dy;

      final TestGesture above = await wobblyStroke(tester, center + const Offset(-100, -_halfThickness - _besideEdge));
      await above.up();
      await tester.pump();
      expectAllOnLine(appProvider.layers.selectedLayer.lastUserAction!.positions, topEdgeY);

      final TestGesture away = await wobblyStroke(tester, center + const Offset(-100, 220));
      await away.up();
      await tester.pump();
      final List<double> ys = appProvider.layers.selectedLayer.lastUserAction!.positions
          .map((Offset point) => point.dy)
          .toSet()
          .toList();
      expect(ys.length, greaterThan(1), reason: 'a stroke away from the ruler keeps its wobble');
      await tester.pump(AppDefaults.thumbnailDebounceDuration);
    });

    testWidgets('resting at the end of a ruler stroke never snaps it to a shape', (WidgetTester tester) async {
      expect(preferences.quickShape, isTrue);
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      final Offset start = rulerCenterOnScreen(tester) + const Offset(-150, _halfThickness + _besideEdge);

      final TestGesture gesture = await wobblyStroke(tester, start);
      final int pointsBeforeRest = appProvider.layers.selectedLayer.lastUserAction!.positions.length;
      await tester.pump(AppDrawingAssist.quickShapeHoldDuration * 2);
      expect(appProvider.layers.selectedLayer.lastUserAction!.positions, hasLength(pointsBeforeRest));
      await gesture.up();
      await tester.pump(AppDefaults.thumbnailDebounceDuration);
    });

    testWidgets('a line dragged beside it runs along its edge', (WidgetTester tester) async {
      appProvider.selectedTool = ToolKind.line;
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      final Offset start = rulerCenterOnScreen(tester) + const Offset(-120, _halfThickness + _besideEdge);
      await dragLikeHuman(tester, start, start + const Offset(260, 70));
      await tester.pump();

      final StrokeAction line = appProvider.layers.selectedLayer.lastUserAction! as StrokeAction;
      expect(line.action, ActionType.line);
      expectAllOnLine(line.positions, lowerEdgeCanvasY(tester));
      await tester.pump(AppDefaults.thumbnailDebounceDuration);
    });

    testWidgets('an armed effect brush sweeps along the edge', (WidgetTester tester) async {
      appProvider.armEffectBrush(SelectionEffect.blur);
      await pumpCanvas(tester);
      await turnRulerOn(tester);
      final Offset start = rulerCenterOnScreen(tester) + const Offset(-100, _halfThickness + _besideEdge);

      final TestGesture gesture = await wobblyStroke(tester, start, kind: PointerDeviceKind.touch);
      expectAllOnLine(appProvider.pixelBrushGesturePoints!, lowerEdgeCanvasY(tester));
      // Release via touch-cancel so no async one-shot commit runs in the test.
      await gesture.cancel();
      await tester.pump();
    });
  });

  group('rulerTickStep', () {
    test('picks the smallest round canvas distance that keeps ticks apart on screen', () {
      expect(rulerTickStep(1), 10);
      expect(rulerTickStep(2.4), 5);
      expect(rulerTickStep(3), 2);
      expect(rulerTickStep(10), closeTo(1, 1e-12));
      expect(rulerTickStep(0.1), closeTo(100, 1e-9));
    });
  });
}
