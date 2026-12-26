import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/input_contact_listener.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Offset _contactPoint = Offset(200, 200);
const Offset _hoverPoint = Offset(260, 240);

void main() {
  late AppPreferences preferences;
  late ShellProvider shellProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = AppPreferences();
    await preferences.getPref();
    shellProvider = ShellProvider();
  });

  Future<void> pumpListener(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InputContactListener(
          shellProvider: shellProvider,
          preferences: preferences,
          child: const ColoredBox(color: AppColors.shellChromeBackground, child: SizedBox.expand()),
        ),
      ),
    );
  }

  Future<void> contact(WidgetTester tester, PointerDeviceKind kind) async {
    final TestGesture gesture = await tester.createGesture(kind: kind);
    await gesture.down(_contactPoint);
    await gesture.up();
    await tester.pump();
  }

  testWidgets('only a completed contact switches the input; hovering never does', (WidgetTester tester) async {
    shellProvider.interactionInputModality = InteractionInputModality.touch;
    await pumpListener(tester);

    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: _contactPoint);
    await mouse.moveTo(_hoverPoint);
    await tester.pump();
    expect(shellProvider.interactionInputModality, InteractionInputModality.touch);

    await mouse.down(_hoverPoint);
    await tester.pump();
    expect(shellProvider.interactionInputModality, InteractionInputModality.touch);

    await mouse.up();
    await tester.pump();
    expect(shellProvider.interactionInputModality, InteractionInputModality.mouse);
    await mouse.removePointer();

    await contact(tester, PointerDeviceKind.touch);
    expect(shellProvider.interactionInputModality, InteractionInputModality.touch);
  });

  testWidgets('the first pen contact turns pen-only drawing on once, with an Undo', (WidgetTester tester) async {
    await pumpListener(tester);

    await contact(tester, PointerDeviceKind.stylus);

    expect(shellProvider.interactionInputModality, InteractionInputModality.pen);
    expect(preferences.penOnlyDrawing, isTrue);
    expect(preferences.firstPenContactHandled, isTrue);
    expect(find.text('Pen detected: only the pen draws now, and touch moves the view.'), findsOneWidget);

    await tester.tap(find.byKey(Keys.notificationAction));
    await tester.pump();

    expect(preferences.penOnlyDrawing, isFalse);
    expect(find.byKey(Keys.notificationAction), findsNothing);

    // Turned off, it stays off: the editor decides only at the first pen.
    await contact(tester, PointerDeviceKind.invertedStylus);
    expect(preferences.penOnlyDrawing, isFalse);
    expect(find.byKey(Keys.notificationAction), findsNothing);
  });

  testWidgets('a first pen finding pen-only drawing on already says nothing', (WidgetTester tester) async {
    await preferences.setPenOnlyDrawing(true);
    await pumpListener(tester);

    await contact(tester, PointerDeviceKind.stylus);

    expect(preferences.firstPenContactHandled, isTrue);
    expect(preferences.penOnlyDrawing, isTrue);
    expect(find.byKey(Keys.notificationAction), findsNothing);
  });

  test('isPenPointer recognizes both pen ends only', () {
    expect(isPenPointer(PointerDeviceKind.stylus), isTrue);
    expect(isPenPointer(PointerDeviceKind.invertedStylus), isTrue);
    expect(isPenPointer(PointerDeviceKind.touch), isFalse);
    expect(isPenPointer(PointerDeviceKind.mouse), isFalse);
  });

  testWidgets('the pen notice dismisses itself', (WidgetTester tester) async {
    await pumpListener(tester);
    await contact(tester, PointerDeviceKind.stylus);
    expect(find.byKey(Keys.notificationAction), findsOneWidget);

    await tester.pump(penOnlyDrawingNoticeDuration);

    expect(find.byKey(Keys.notificationAction), findsNothing);
    expect(preferences.penOnlyDrawing, isTrue);
  });
}
