import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_command.dart';
import 'package:fpaint/models/menu_model.dart';
import 'package:fpaint/pages/settings_page.dart';
import 'package:fpaint/panels/side_panel/menu.dart';
import 'package:fpaint/panels/side_panel/recent_files_dialog.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/shortcuts_help.dart';

import '../helpers/widget_test_harness.dart';

const String _savedFileName = 'menu_save_test.png';
const String _tempDirPrefix = 'fpaint_menu_save_';
const String _exportOnlyFileName = 'imported.psd';
const Duration _realSavePollStep = Duration(milliseconds: 50);
const int _realSaveMaxPolls = 100;
const Size _phone = Size(393, 852);
const Size _wideCanvas = Size(400, 300);
const Duration _snackBarDismissWait = Duration(seconds: 5);

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;
  late ShellProvider shellProvider;
  late BuildContext menuContext;
  late AppLocalizations l10n;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    shellProvider = ShellProvider();
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  Future<void> pumpHarness(WidgetTester tester) {
    return tester.pumpWidget(
      provideEditorControllerScopes(
        shell: shellProvider,
        preferences: preferences,
        app: appProvider,
        layers: appProvider.layers,
        child: buildLocalizedScaffoldTestApp(
          bodyBuilder: (BuildContext context) {
            menuContext = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
  }

  /// Runs [command], letting any clipboard probe run into its timeout (the
  /// test host has no clipboard plugin) before the UI settles.
  Future<void> select(WidgetTester tester, MainMenuCommand command) async {
    unawaited(runMainMenuCommand(menuContext, command));
    await tester.pump();
    await tester.pump(AppDefaults.clipboardAccessTimeout);
    await tester.pumpAndSettle();
  }

  Future<void> popTopRoute(WidgetTester tester) async {
    Navigator.of(menuContext).pop();
    await tester.pumpAndSettle();
  }

  testWidgets('New opens the canvas size dialog', (WidgetTester tester) async {
    await pumpHarness(tester);

    await select(tester, MainMenuCommand.newFile);
    expect(find.text(l10n.newCanvasSize), findsOneWidget);

    await popTopRoute(tester);
    expect(find.text(l10n.newCanvasSize), findsNothing);
  });

  testWidgets('Open shows the import sheet', (WidgetTester tester) async {
    await pumpHarness(tester);

    await select(tester, MainMenuCommand.openFile);
    expect(find.byType(ImportDialog), findsOneWidget);

    await popTopRoute(tester);
  });

  testWidgets('Save offers the export formats when there is no file to save over', (WidgetTester tester) async {
    await pumpHarness(tester);

    for (final String path in <String>['', _exportOnlyFileName]) {
      shellProvider.loadedFileName = path;
      await select(tester, MainMenuCommand.save);
      expect(find.byType(AppDialog), findsOneWidget);
      await popTopRoute(tester);
    }
  });

  testWidgets('Export and Canvas size open their sheets', (WidgetTester tester) async {
    await pumpHarness(tester);

    await select(tester, MainMenuCommand.export);
    expect(find.byType(AppDialog), findsOneWidget);
    await popTopRoute(tester);

    await select(tester, MainMenuCommand.canvasSize);
    expect(find.byKey(Keys.canvasSettingsApplyButton), findsOneWidget);
    await popTopRoute(tester);
  });

  testWidgets('Rotate and Flip turn the canvas, undoable, and refit it', (WidgetTester tester) async {
    await pumpHarness(tester);
    appProvider.layers.size = _wideCanvas;

    await select(tester, MainMenuCommand.rotateCanvas);
    expect(appProvider.layers.size, _wideCanvas.flipped);
    await appProvider.undoAction();
    expect(appProvider.layers.size, _wideCanvas);

    for (final MainMenuCommand command in <MainMenuCommand>[
      MainMenuCommand.flipCanvasHorizontal,
      MainMenuCommand.flipCanvasVertical,
    ]) {
      shellProvider.canvasPlacement = CanvasAutoPlacement.manual;
      await select(tester, command);
      expect(shellProvider.canvasPlacement, CanvasAutoPlacement.fit);
      expect(appProvider.undoProvider.canUndo, isTrue);
      await appProvider.undoAction();
    }
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
  });

  testWidgets('a phone reaches the canvas commands its toolbar has no room for', (WidgetTester tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1.0;
    for (final Size phone in <Size>[_phone, _phone.flipped]) {
      tester.view.physicalSize = phone;
      await tester.pumpWidget(
        provideEditorControllerScopes(
          shell: shellProvider..windowSizeClass = WindowSizeClass.compact,
          preferences: preferences,
          app: appProvider,
          layers: appProvider.layers,
          child: buildLocalizedScaffoldTestApp(
            bodyBuilder: (BuildContext _) => const Align(alignment: Alignment.topRight, child: MainMenu()),
          ),
        ),
      );
      await tester.tap(find.byKey(Keys.mainMenuButton));
      await tester.pumpAndSettle();
      for (final Key key in <Key>[
        Keys.mainMenuRotateCanvas,
        Keys.mainMenuFlipCanvasHorizontal,
        Keys.mainMenuFlipCanvasVertical,
      ]) {
        await tester.ensureVisible(find.byKey(key));
        expect(find.byKey(key).hitTestable(), findsOneWidget);
      }
      await tester.ensureVisible(find.byKey(Keys.mainMenuRotateCanvas));
      await tester.pumpAndSettle();
      final Size before = appProvider.layers.size;
      await tester.tap(find.byKey(Keys.mainMenuRotateCanvas));
      await tester.pumpAndSettle();
      expect(appProvider.layers.size, before.flipped);
      expect(find.byKey(Keys.mainMenuRotateCanvas), findsNothing);
    }
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
  });

  testWidgets('the menu groups its entries and shows shortcuts on desktop only', (WidgetTester tester) async {
    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: shellProvider,
        preferences: preferences,
        app: appProvider,
        layers: appProvider.layers,
        child: buildLocalizedScaffoldTestApp(
          bodyBuilder: (BuildContext _) => const Align(alignment: Alignment.topRight, child: MainMenu()),
        ),
      ),
    );

    for (final TargetPlatform platform in <TargetPlatform>[TargetPlatform.macOS, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = platform;
      final String openShortcut = AppCommand.importFile.shortcut!;
      await tester.tap(find.byKey(Keys.mainMenuButton));
      await tester.pumpAndSettle();
      final bool isDesktop = platform == TargetPlatform.macOS;
      expect(find.text(openShortcut), isDesktop ? findsOneWidget : findsNothing);
      expect(find.byType(AppDivider), findsNWidgets(2));
      // Opened from the right edge, the whole menu stays on screen.
      expect(
        tester.getRect(find.byType(AppOverlaySurface)).right,
        lessThanOrEqualTo(tester.view.physicalSize.width / tester.view.devicePixelRatio),
      );
      expect(find.text(l10n.saveLabel), findsNothing);
      expect(find.text(l10n.newFromClipboard), findsNothing);
      await tester.tap(find.text(l10n.about));
      await tester.pumpAndSettle();
      expect(find.text(l10n.flutterAttribution), findsOneWidget);
      await tester.tap(find.text(l10n.close));
      await tester.pumpAndSettle();
    }
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Image size, keyboard shortcuts and About open their dialogs', (WidgetTester tester) async {
    await pumpHarness(tester);

    await select(tester, MainMenuCommand.imageSize);
    expect(find.text(l10n.imageSizeTitle), findsWidgets);
    await popTopRoute(tester);

    await select(tester, MainMenuCommand.keyboardShortcuts);
    expect(find.byType(ShortcutsHelpDialog), findsOneWidget);
    await popTopRoute(tester);

    await select(tester, MainMenuCommand.about);
    expect(find.text(l10n.flutterAttribution), findsOneWidget);
    await popTopRoute(tester);
  });

  testWidgets('Settings in an embedded host pushes the page with the editor scopes', (WidgetTester tester) async {
    await pumpHarness(tester);

    await select(tester, MainMenuCommand.settings);
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(
      InheritedControllerScope.maybeOf<AppProvider>(tester.element(find.byType(SettingsPage)), listen: false),
      same(appProvider),
    );

    await popTopRoute(tester);
  });

  testWidgets('Save writes the loaded document in place', (WidgetTester tester) async {
    final Directory tempDir = Directory.systemTemp.createTempSync(_tempDirPrefix);
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final String filePath = '${tempDir.path}/$_savedFileName';
    shellProvider.loadedFileName = filePath;
    await pumpHarness(tester);

    await tester.runAsync(() async {
      unawaited(runMainMenuCommand(menuContext, MainMenuCommand.save));
      for (int poll = 0; poll < _realSaveMaxPolls && !File(filePath).existsSync(); poll++) {
        await Future<void>.delayed(_realSavePollStep);
      }
    });
    await tester.pump();

    expect(File(filePath).existsSync(), isTrue);
    await tester.pump(_snackBarDismissWait);
  });
}
