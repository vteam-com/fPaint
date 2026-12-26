// ---------------------------------------------------------------------------
// Real-UI ruler helpers for the showcase scenario: turn the ruler on from the
// active tool's Ruler row, lay it along a line with its grip and its middle,
// draw a wobbly stroke beside it, and turn it off again.
// ---------------------------------------------------------------------------

library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_provider.dart';

import 'painting_test_helpers.dart';
import 'showcase_painting_helpers.dart';

/// Largest distance, in canvas pixels, between where the ruler was laid and
/// where it landed, and between a ruler stroke's points and that line.
const double _rulerTolerance = 0.01;

/// Turns the ruler on with the active tool's Ruler row and lets the guide lay
/// it across the middle of the view.
Future<void> enableRulerViaUi(WidgetTester tester) async {
  final RulerModel model = appProviderFromTester(tester).rulerModel;
  if (!model.enabled) {
    await tapByKey(tester, Keys.toolRulerToggle);
  }
  // One frame builds the guide, the next shows the ruler it placed.
  await tester.pump();
  await tester.pump();
  expect(model.enabled, isTrue, reason: 'The Ruler toggle should turn the ruler on');
  expect(find.byKey(Keys.rulerGuide), findsOneWidget, reason: 'The ruler should be on the canvas');
  await captureShowcaseFrame(tester);
}

/// Lays the ruler so the edge on its [from]→[to] right-hand side (the one a
/// stroke started there follows) runs through canvas points [from] and [to]:
/// swings it by its end grip to the line's angle, then drags its middle into
/// place.
Future<void> layRulerAlongViaUi(WidgetTester tester, {required Offset from, required Offset to}) async {
  final AppProvider appProvider = appProviderFromTester(tester);
  final RulerModel model = appProvider.rulerModel;
  final Offset direction = (to - from) / (to - from).distance;

  // Swing the end grip around the start grip until the ruler points along
  // the line.
  final Offset pivot = tester.getCenter(find.byKey(Keys.rulerStartGrip));
  final Offset grip = tester.getCenter(find.byKey(Keys.rulerEndGrip));
  final Offset screenDirection = canvasToScreen(tester, from + direction) - canvasToScreen(tester, from);
  await captureShowcaseFrame(tester);
  await dragLikeHuman(tester, grip, pivot + screenDirection / screenDirection.distance * (grip - pivot).distance);
  await captureShowcaseFrame(tester);
  expect(
    (model.direction - direction).distance,
    lessThan(_rulerTolerance),
    reason: 'The ruler should point along the line it is laid on',
  );

  // Slide it so that edge passes through the line: the centre sits half the
  // ruler's thickness off the line's middle, on the far side.
  final Offset across = Offset(-direction.dy, direction.dx);
  final double halfThickness = AppDrawingAssist.rulerThicknessScreen / AppMath.pair / appProvider.layers.scale;
  final Offset center = Offset.lerp(from, to, AppVisual.half)! - across * halfThickness;
  await dragLikeHuman(tester, tester.getCenter(find.byKey(Keys.rulerBody)), canvasToScreen(tester, center));
  await captureShowcaseFrame(tester);
  expect(
    (model.center! - center).distance,
    lessThan(_rulerTolerance),
    reason: 'The ruler should land where it was dragged',
  );
}

/// Draws a freehand stroke from [from] to [to] beside the laid ruler, the hand
/// straying [wobble] canvas pixels (one entry per point, all on the stroke's
/// side) off the line, and checks the ruler straightened it onto the line.
Future<void> drawAlongRulerViaUi(
  WidgetTester tester, {
  required Offset from,
  required Offset to,
  required List<double> wobble,
}) async {
  final Offset direction = (to - from) / (to - from).distance;
  final Offset across = Offset(-direction.dy, direction.dx);
  final int lastIndex = wobble.length - AppMath.one;
  await paintCanvasStroke(tester, <Offset>[
    for (int index = AppMath.zero; index <= lastIndex; index++)
      Offset.lerp(from, to, index / lastIndex)! + across * wobble[index],
  ]);

  final UserActionDrawing? stroke = appProviderFromTester(tester).layers.selectedLayer.lastUserAction;
  expect(stroke, isA<StrokeAction>(), reason: 'The stroke beside the ruler should be on the layer');
  for (final Offset point in stroke!.positions) {
    final Offset fromStart = point - from;
    expect(
      (fromStart.dx * across.dx + fromStart.dy * across.dy).abs(),
      lessThan(_rulerTolerance),
      reason: 'Every point of a stroke drawn beside the ruler should lie on its edge',
    );
  }
}

/// Turns the ruler off with the Ruler row's toggle.
Future<void> disableRulerViaUi(WidgetTester tester) async {
  await tapByKey(tester, Keys.toolRulerToggle);
  expect(
    appProviderFromTester(tester).rulerModel.enabled,
    isFalse,
    reason: 'The Ruler toggle should turn the ruler off',
  );
}
