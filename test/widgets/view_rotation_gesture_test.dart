import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';

import '../helpers/widget_test_harness.dart';

/// Half the distance between two twisting fingers.
const double _twistRadius = 80;

/// How far a slow hand turns between two pointer events, in degrees: far less
/// than the snap band is wide.
const int _slowStep = 1;

/// Long enough for the angle readout to fade.
const Duration _fadeTime = Duration(seconds: 10);

/// Turns the view by hand to each of the given angles, in degrees from where
/// the gesture starts, calling back after each.
typedef _Turn = Future<void> Function(WidgetTester tester, Iterable<int> degrees, void Function(int degrees) onTurned);

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    appProvider.selectedTool = ToolKind.pencil;
  });

  Offset canvasCenter(WidgetTester tester) => tester.getCenter(find.byType(CanvasGestureHandler));

  Future<void> twistFingers(WidgetTester tester, Iterable<int> degrees, void Function(int degrees) onTurned) async {
    final Offset center = canvasCenter(tester);
    Offset finger(int turn) => Offset.fromDirection(degreesToRadians(turn.toDouble()), _twistRadius);
    final TestGesture first = await tester.startGesture(center - finger(0), pointer: 11);
    final TestGesture second = await tester.startGesture(center + finger(0), pointer: 12);
    for (final int turn in degrees) {
      await first.moveTo(center - finger(turn));
      await second.moveTo(center + finger(turn));
      onTurned(turn);
    }
    await first.up();
    await second.up();
  }

  Future<void> twistTrackpad(WidgetTester tester, Iterable<int> degrees, void Function(int degrees) onTurned) async {
    final Offset center = canvasCenter(tester);
    final TestGesture trackpad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    await trackpad.panZoomStart(center);
    for (final int turn in degrees) {
      await trackpad.panZoomUpdate(center, rotation: degreesToRadians(turn.toDouble()));
      onTurned(turn);
    }
    await trackpad.panZoomEnd();
  }

  Future<void> dragMouse(WidgetTester tester, Iterable<int> degrees, void Function(int degrees) onTurned) async {
    final Offset center = canvasCenter(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    final TestGesture mouse = await tester.startGesture(
      center,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    for (final int turn in degrees) {
      await mouse.moveTo(center + Offset(turn * AppInteraction.viewportRotationDragPixelsPerDegree, 0));
      onTurned(turn);
    }
    await mouse.up();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  }

  for (final (String input, _Turn turn) in <(String, _Turn)>[
    ('two fingers', twistFingers),
    ('a trackpad', twistTrackpad),
    ('a Shift + right-drag', dragMouse),
  ]) {
    testWidgets('the view follows $input through each snap and back upright', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildMainViewHarness(preferences: preferences, appProvider: appProvider, shellProvider: ShellProvider()),
      );
      await tester.pump();

      const int turnedTo = 200;
      final Iterable<int> thereAndBack = <int>[
        for (int turned = _slowStep; turned <= turnedTo; turned += _slowStep) turned,
        for (int turned = turnedTo; turned >= 0; turned -= _slowStep) turned,
      ].skipWhile((int turned) => turned < AppInteraction.viewportRotationDeadzoneDegrees + _slowStep);
      await turn(tester, thereAndBack, (int turned) {
        final int nearestSnap = (turned / AppMath.rotationSnapInterval).round() * AppMath.rotationSnapInterval.toInt();
        final bool isHeld = (turned - nearestSnap).abs() <= AppInteraction.viewportRotationSnapToleranceDegrees;
        final double error = appProvider.canvasRotation - degreesToRadians((isHeld ? nearestSnap : turned).toDouble());
        expect(radiansToDegrees(normalizeRadians(error)), closeTo(0, 1e-6), reason: 'turned by $turned°');
      });
      await tester.pump(_fadeTime);

      expect(appProvider.canvasRotation, closeTo(0, 1e-9));
    });
  }
}
