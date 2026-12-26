import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/painting_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Size _viewSize = Size(1200, 800);

/// Matches the (private) smudge/blur marquee painter by its runtime type name.
bool _isMarqueePaint(Widget widget) =>
    widget is CustomPaint && widget.painter.runtimeType.toString() == '_PixelBrushGestureMarqueePainter';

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

  SymmetryModel symmetry() => appProvider.symmetryModel;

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

  Offset handleCenter(WidgetTester tester, Key key) => tester.getCenter(find.byKey(key));

  testWidgets('the guide shows only while symmetry is on for a stroke tool', (WidgetTester tester) async {
    await pumpCanvas(tester);
    expect(find.byKey(Keys.symmetryGuide), findsNothing);

    symmetry().setMode(SymmetryMode.radial);
    await tester.pump();
    expect(find.byKey(Keys.symmetryGuide), findsOneWidget);
    expect(find.byKey(Keys.symmetryCenterHandle), findsOneWidget);
    expect(find.byKey(Keys.symmetryRotateHandle), findsOneWidget);

    appProvider.selectedTool = ToolKind.fill;
    await tester.pump();
    expect(find.byKey(Keys.symmetryGuide), findsNothing);
  });

  testWidgets('the centre handle sits on the canvas centre and drags the axis', (WidgetTester tester) async {
    symmetry().setMode(SymmetryMode.vertical);
    await pumpCanvas(tester);
    final Offset start = handleCenter(tester, Keys.symmetryCenterHandle);
    final Offset canvasCenter = appProvider.layers.size.center(Offset.zero);
    expect((appProvider.toCanvas(start) - canvasCenter).distance, lessThan(1));

    // A small vertical wobble snaps back onto the horizontal midline.
    // The grabbed point stays under the pointer: no lag by the drag slop.
    const Offset dragEnd = Offset(80, 4);
    await dragLikeHuman(tester, start, start + dragEnd);
    await tester.pumpAndSettle();
    final Offset movedCenter = symmetry().centerOn(appProvider.layers.size);
    expect(movedCenter.dx, closeTo(appProvider.toCanvas(start + dragEnd).dx, 0.5));
    expect(movedCenter.dy, canvasCenter.dy);
  });

  testWidgets('the rotate handle turns the axis and shows the angle while dragging', (WidgetTester tester) async {
    symmetry().setMode(SymmetryMode.vertical);
    await pumpCanvas(tester);
    final Offset center = handleCenter(tester, Keys.symmetryCenterHandle);
    final Offset handle = handleCenter(tester, Keys.symmetryRotateHandle);
    expect(handle.dy, lessThan(center.dy), reason: 'the rotate handle starts above the centre');

    final TestGesture gesture = await tester.startGesture(handle, kind: PointerDeviceKind.mouse);
    // Swing it a quarter turn to the right of the centre, slightly short of 90°.
    for (int step = 1; step <= 10; step++) {
      final double turn = (math.pi / 2 - 0.03) * step / 10;
      await gesture.moveTo(
        center + Offset(math.sin(turn), -math.cos(turn)) * AppDrawingAssist.symmetryRotateHandleDistance,
      );
      await tester.pump();
    }
    expect(find.text('90°'), findsOneWidget, reason: 'snapped to a quarter turn, with a readout');
    await gesture.up();
    await tester.pump();

    expect(symmetry().angle, closeTo(math.pi / 2, 1e-9));
    expect(find.text('90°'), findsNothing);
  });

  testWidgets('double-tapping the centre handle recentres the axis', (WidgetTester tester) async {
    symmetry().setMode(SymmetryMode.both);
    symmetry().moveCenter(Offset.zero, appProvider.layers.size);
    symmetry().moveCenter(appProvider.layers.size.center(Offset.zero) / 2, appProvider.layers.size);
    await pumpCanvas(tester);

    final Offset target = handleCenter(tester, Keys.symmetryCenterHandle);
    await tapLikeHumanWithoutSettling(tester, target);
    await tester.pump(const Duration(milliseconds: 60));
    await tapLikeHumanWithoutSettling(tester, target);
    await tester.pumpAndSettle();

    expect(symmetry().centerOn(appProvider.layers.size), appProvider.layers.size.center(Offset.zero));
  });

  testWidgets('a stroke painted beside the guide records its copies', (WidgetTester tester) async {
    symmetry().setMode(SymmetryMode.vertical);
    await pumpCanvas(tester);
    final Offset start = tester.getTopLeft(find.byType(CanvasGestureHandler)) + const Offset(100, 120);

    final TestGesture gesture = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
    await gesture.moveTo(start + const Offset(60, 20));
    await gesture.up();
    await tester.pump();

    final StrokeAction stroke = appProvider.layers.selectedLayer.lastUserAction! as StrokeAction;
    expect(stroke.symmetry, isNotNull);
    expect(stroke.symmetry!.copies, hasLength(1));
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
  });

  testWidgets('the smudge marquee and its shimmer are drawn for every copy', (WidgetTester tester) async {
    symmetry().setMode(SymmetryMode.both);
    appProvider.showPixelBrushGesture(
      points: const <Offset>[Offset(20, 20), Offset(60, 40)],
      size: 24,
      symmetry: symmetry().strokeSymmetryFor(appProvider.layers.size),
    );
    await pumpCanvas(tester);
    expect(find.byWidgetPredicate(_isMarqueePaint), findsOneWidget);

    appProvider.setPixelBrushCommitting(committing: true);
    await tester.pump();
    expect(tester.takeException(), isNull);
    appProvider.clearPixelBrushGesture();
    await tester.pump();
  });
}
