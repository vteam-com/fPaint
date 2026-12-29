import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_en.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';

import '../helpers/widget_test_harness.dart';

/// Long enough for a message to leave the screen.
const Duration _snackBarLifetime = Duration(seconds: 5);

/// The eraser's own size, unlike the armed brush's.
const double _eraserSize = 42;

/// Performs a pointer stroke across the canvas with the given [kind]/[buttons].
///
/// Mirrors the human-drag helpers used across the test suite but keeps the input
/// kind and button mask explicit so a Surface pen eraser (invertedStylus) can be
/// simulated.
Future<void> _stroke(WidgetTester tester, Offset start, PointerDeviceKind kind, int buttons) async {
  final TestGesture gesture = await tester.startGesture(start, kind: kind, buttons: buttons);
  await gesture.moveBy(const Offset(0, 40));
  await gesture.moveBy(const Offset(40, 0));
  await gesture.up();
  await tester.pump();
  await tester.pump(AppDefaults.thumbnailDebounceDuration);
  await tester.pump();
}

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;
  late ShellProvider shellProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    shellProvider = ShellProvider();
  });

  Future<Offset> canvasStart(WidgetTester tester) async {
    await tester.pumpWidget(
      buildMainViewHarness(
        preferences: preferences,
        appProvider: appProvider,
        shellProvider: shellProvider,
      ),
    );
    await tester.pump();
    final Finder canvasGestureHandler = find.byType(CanvasGestureHandler);
    expect(canvasGestureHandler, findsOneWidget);
    return tester.getTopLeft(canvasGestureHandler) + const Offset(120, 140);
  }

  testWidgets('the Surface pen eraser erases regardless of the armed tool', (
    WidgetTester tester,
  ) async {
    // Arm a brush (not the eraser) so the pen eraser must override it.
    appProvider.selectedTool = ToolKind.eraser;
    appProvider.brushSize = _eraserSize;
    appProvider.selectedTool = ToolKind.brush;
    final Offset start = await canvasStart(tester);

    // The Windows embedder reports the eraser end as an invertedStylus whose
    // buttons carry the stylus-contact bit together with the eraser (secondary
    // stylus) bit — exactly what `_handlePointerStart`/`_handlePointerMove` now
    // accept and route to the eraser.
    await _stroke(
      tester,
      start,
      PointerDeviceKind.invertedStylus,
      kStylusContact | kSecondaryStylusButton,
    );

    expect(appProvider.layers.selectedLayer.lastUserAction?.action, ActionType.eraser);
    expect(appProvider.selectedTool, ToolKind.brush, reason: 'The armed tool must be left untouched.');
    expect(appProvider.layers.selectedLayer.lastUserAction?.brush?.size, _eraserSize);
  });

  testWidgets('erasing on a layer with locked transparency explains why nothing happens', (WidgetTester tester) async {
    final LayerProvider layer = appProvider.layers.selectedLayer..preserveAlpha = true;
    final String message = AppLocalizationsEn().layerTransparencyLockedForErasing(layer.name);
    appProvider.selectedTool = ToolKind.brush;
    final Offset start = await canvasStart(tester);
    final int initialActionCount = layer.actionStack.length;

    await _stroke(tester, start, PointerDeviceKind.invertedStylus, kStylusContact | kSecondaryStylusButton);
    expect(layer.actionStack.length, initialActionCount);
    expect(find.text(message), findsOneWidget);

    appProvider.selectedTool = ToolKind.eraser;
    await _stroke(tester, start, PointerDeviceKind.mouse, kPrimaryButton);
    expect(layer.actionStack.length, initialActionCount);

    // Painting is what the lock is for, so a brush still works.
    appProvider.selectedTool = ToolKind.brush;
    await _stroke(tester, start, PointerDeviceKind.mouse, kPrimaryButton);
    expect(layer.lastUserAction?.action, ActionType.brush);

    await tester.pump(_snackBarLifetime);
    await tester.pumpAndSettle();
  });

  testWidgets('a selected brush still draws a brush with a normal mouse stroke', (
    WidgetTester tester,
  ) async {
    appProvider.selectedTool = ToolKind.brush;
    final Offset start = await canvasStart(tester);

    await _stroke(tester, start, PointerDeviceKind.mouse, kPrimaryButton);

    expect(appProvider.layers.selectedLayer.lastUserAction?.action, ActionType.brush);
  });

  testWidgets('a selected brush still draws with a single touch stroke', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    final Offset start = await canvasStart(tester);

    await _stroke(tester, start, PointerDeviceKind.touch, kPrimaryButton);

    expect(appProvider.layers.selectedLayer.lastUserAction?.action, ActionType.brush);
  });

  testWidgets('pen-only drawing blocks touch but accepts a normal stylus', (WidgetTester tester) async {
    await preferences.setPenOnlyDrawing(true);
    appProvider.selectedTool = ToolKind.brush;
    final Offset start = await canvasStart(tester);
    final int initialActionCount = appProvider.layers.selectedLayer.actionStack.length;

    await _stroke(tester, start, PointerDeviceKind.touch, kPrimaryButton);
    expect(appProvider.layers.selectedLayer.actionStack.length, initialActionCount);

    await _stroke(tester, start, PointerDeviceKind.stylus, kPrimaryButton);
    expect(appProvider.layers.selectedLayer.lastUserAction?.action, ActionType.brush);
  });
}
