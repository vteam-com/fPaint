import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/welcome/welcome_constants.dart';
import 'package:fpaint/welcome/welcome_controller.dart';
import 'package:fpaint/welcome/welcome_phase.dart';
import 'package:fpaint/widgets/welcome_tool_spotlight.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/widget_test_harness.dart';

const Duration _frame = Duration(milliseconds: 16);
const Size _phoneSize = Size(390, 844);
const String _recentFile = '/art/lake.ora';
const Duration _thumbnailWait = Duration(seconds: 5);

void main() {
  late AppPreferences preferences;
  late ShellProvider shell;
  late LayersProvider layers;
  late AppProvider appProvider;
  late WelcomeController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = AppPreferences();
    await preferences.getPref();
    shell = ShellProvider();
    layers = LayersProvider();
    appProvider = AppProvider(preferences: preferences, layersProvider: layers);
    controller = WelcomeController(layers: layers, shell: shell, preferences: preferences, invitesEveryVisit: true);
  });

  tearDown(() => controller.dispose());

  Future<void> pumpEditor(WidgetTester tester) async {
    await tester.pumpWidget(
      InheritedControllerScope<WelcomeController>(
        controller: controller,
        child: buildMainViewHarness(preferences: preferences, appProvider: appProvider, shellProvider: shell),
      ),
    );
    await tester.pump();
  }

  testWidgets('paints itself, then invites the user and stays', (WidgetTester tester) async {
    await pumpEditor(tester);
    expect(find.byKey(Keys.welcomeDrawing), findsNothing);

    controller.start();
    await tester.pump();
    await tester.pump(WelcomeStyle.duration * (WelcomeStyle.skyEnd / 2));
    expect(find.byKey(Keys.welcomeDrawing), findsOneWidget);
    expect(find.byKey(Keys.welcomeTool), findsOneWidget);
    expect(find.byKey(Keys.welcomeInvitation), findsNothing);
    expect(controller.activeTool.value, ToolKind.brush);

    await tester.pump(WelcomeStyle.duration);
    await tester.pump(_thumbnailWait);
    expect(find.byKey(Keys.welcomeTool), findsNothing);
    expect(find.byKey(Keys.welcomeInvitation), findsOneWidget);
    expect(controller.activeTool.value, isNull);
    expect(layers.hasChanged, isFalse);
    expect(layers.undoProvider.canUndo, isFalse);
  });

  testWidgets('the first stroke paints at once while the welcome fades', (WidgetTester tester) async {
    await pumpEditor(tester);
    controller.start();
    await tester.pump();
    await tester.pump(_frame);

    await tester.drag(find.byKey(Keys.welcomeDrawing), const Offset(60, 30), warnIfMissed: false);
    expect(layers.hasChanged, isTrue);
    expect(controller.phase, WelcomePhase.leaving);
    await tester.pump();
    expect(find.byKey(Keys.welcomeDrawing), findsOneWidget);

    await tester.pump(WelcomeStyle.leaveDuration);
    await tester.pump(_frame);
    expect(controller.phase, WelcomePhase.off);
    expect(find.byKey(Keys.welcomeDrawing), findsNothing);
    await tester.pump(_thumbnailWait);
  });

  testWidgets('carries on where it was when the canvas view is rebuilt', (WidgetTester tester) async {
    await pumpEditor(tester);
    controller.start();
    await tester.pump();
    await tester.pump(WelcomeStyle.duration ~/ 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpEditor(tester);
    expect(controller.progress, moreOrLessEquals(0.5, epsilon: 0.01));
  });

  testWidgets('a later web visit gets the invitation alone', (WidgetTester tester) async {
    await preferences.setWelcomePaintingSeen(true);
    await pumpEditor(tester);
    controller.start();
    await tester.pump();
    await tester.pump(WelcomeStyle.duration);
    expect(find.byKey(Keys.welcomeDrawing), findsNothing);
    expect(find.byKey(Keys.welcomeInvitation), findsOneWidget);
  });

  testWidgets('with reduced motion the invitation shows at once', (WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpEditor(tester);
    controller.start();
    await tester.pump();
    expect(find.byKey(Keys.welcomeInvitation), findsOneWidget);
    expect(find.byKey(Keys.welcomeTool), findsNothing);
  });

  testWidgets('the side panel rings the tool at work', (WidgetTester tester) async {
    await tester.pumpWidget(
      InheritedControllerScope<WelcomeController>(
        controller: controller,
        child: buildLocalizedTestApp(
          home: const Column(
            children: <Widget>[
              WelcomeToolSpotlight(tool: ToolKind.brush, child: SizedBox.square(dimension: 20)),
              WelcomeToolSpotlight(tool: ToolKind.pencil, child: SizedBox.square(dimension: 20)),
            ],
          ),
        ),
      ),
    );
    expect(find.byKey(Keys.welcomeToolSpotlight), findsNothing);
    controller.activeTool.value = ToolKind.pencil;
    await tester.pumpAndSettle();
    expect(find.byKey(Keys.welcomeToolSpotlight), findsOneWidget);
  });

  test('never shows over existing work, and leaves when a document opens', () async {
    controller.start();
    expect(controller.phase, WelcomePhase.showing);
    expect(preferences.welcomePaintingSeen, isTrue);
    shell.loadedFileName = 'art.ora';
    layers.update();
    expect(controller.phase, WelcomePhase.leaving);
    controller.finish();

    controller.start();
    expect(controller.phase, WelcomePhase.off);

    shell.loadedFileName = '';
    layers.markAllChanged();
    controller.start();
    expect(controller.phase, WelcomePhase.off);
  });

  group('in an installed app', () {
    late WelcomeController installed;

    setUp(() {
      installed = WelcomeController(layers: layers, shell: shell, preferences: preferences, invitesEveryVisit: false);
    });

    tearDown(() => installed.dispose());

    test('a new user gets the painting once', () {
      installed.start();
      expect(installed.phase, WelcomePhase.showing);
      expect(installed.showsPainting, isTrue);
      installed
        ..leave()
        ..finish()
        ..start();
      expect(installed.phase, WelcomePhase.off);
    });

    test('someone with recent files gets nothing', () async {
      await preferences.addRecentFile(_recentFile);
      installed.start();
      expect(installed.phase, WelcomePhase.off);
    });
  });

  testWidgets('on a phone the badge shows the tool at work', (WidgetTester tester) async {
    tester.view
      ..physicalSize = _phoneSize
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpEditor(tester);
    controller.start();
    await tester.pump();
    await tester.pump(WelcomeStyle.duration * (WelcomeStyle.skyEnd / 2));
    final Rect badge = tester.getRect(find.byKey(Keys.welcomeTool));
    expect((Offset.zero & _phoneSize).contains(badge.center), isTrue);
    await tester.pump(WelcomeStyle.duration);
    final Rect invitation = tester.getRect(find.byKey(Keys.welcomeInvitation));
    expect(invitation.left, greaterThanOrEqualTo(0));
    expect(invitation.right, lessThanOrEqualTo(_phoneSize.width));
    await tester.pump(_thumbnailWait);
  });
}
