import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/views/main_screen.dart';
import 'package:fpaint/widgets/app_snackbar.dart';
import 'package:fpaint/widgets/compact_tool_strip.dart';
import 'package:fpaint/widgets/side_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A phone in landscape: wide enough for the old width-only breakpoint, too
/// short for anything but the compact layout.
const Size _phoneLandscape = Size(852, 393);
const Size _tabletPortrait = Size(820, 1180);
const Size _desktop = Size(1600, 900);

/// The width a host app gives the embedded editor beside its own content.
const double _embeddedPaneWidth = 500;
const Duration _snackBarDismissWait = Duration(seconds: 5);

/// Guards UX.md: the layout follows the editor's own size, in three classes.
void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;
  late ShellProvider shellProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = AppPreferences();
    await preferences.getPref();
    appProvider = AppProvider(preferences: preferences);
    shellProvider = ShellProvider();
  });

  void setView(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = AppMath.one.toDouble();
    addTearDown(tester.view.reset);
  }

  Widget editor() => const MainScreen();

  Future<void> pumpEditor(WidgetTester tester, Widget Function() home) async {
    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: shellProvider,
        preferences: preferences,
        app: appProvider,
        layers: appProvider.layers,
        child: MaterialApp(
          navigatorKey: appSnackBarNavigatorKey,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> drainTimers(WidgetTester tester) async {
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
    await tester.pump(_snackBarDismissWait);
  }

  testWidgets('a phone in landscape gets the compact layout, not the desktop split', (WidgetTester tester) async {
    setView(tester, _phoneLandscape);
    await pumpEditor(tester, editor);

    expect(shellProvider.windowSizeClass, WindowSizeClass.compact);
    expect(find.byType(CompactToolStrip), findsOneWidget);
    expect(find.byType(SidePanel), findsNothing);

    await tester.tap(find.byKey(Keys.compactToolStripTool));
    await tester.pump();

    // The overlay panel opens from the left, no wider than the desktop panel,
    // and the strip steps aside while it is open.
    expect(find.byType(CompactToolStrip), findsNothing);
    final Rect panel = tester.getRect(find.byKey(Keys.compactPanelOverlay));
    expect(panel.left, 0);
    expect(panel.width, AppLayout.compactPanelMaxWidth);

    // A tap inside the panel stays in the panel.
    await tester.tapAt(panel.bottomRight - const Offset(AppSpacing.large, AppSpacing.large));
    await tester.pump();
    expect(shellProvider.showMenu, isTrue);
    await drainTimers(tester);
  });

  testWidgets('a tablet in portrait gets the medium layout: the panel as a rail', (WidgetTester tester) async {
    setView(tester, _tabletPortrait);
    await pumpEditor(tester, editor);

    expect(shellProvider.windowSizeClass, WindowSizeClass.medium);
    expect(shellProvider.isSidePanelExpanded, isFalse);
    expect(tester.widget<SidePanel>(find.byType(SidePanel)).minimal, isTrue);
    expect(find.byType(CompactToolStrip), findsNothing);
    await drainTimers(tester);
  });

  testWidgets('resizing moves between classes and remembers each panel state', (WidgetTester tester) async {
    setView(tester, _desktop);
    await pumpEditor(tester, editor);
    expect(shellProvider.windowSizeClass, WindowSizeClass.expanded);
    expect(tester.widget<SidePanel>(find.byType(SidePanel)).minimal, isFalse);

    setView(tester, _tabletPortrait);
    await tester.pump();
    await tester.pump();
    expect(shellProvider.windowSizeClass, WindowSizeClass.medium);
    expect(tester.widget<SidePanel>(find.byType(SidePanel)).minimal, isTrue);

    setView(tester, _desktop);
    await tester.pump();
    await tester.pump();
    expect(shellProvider.windowSizeClass, WindowSizeClass.expanded);
    expect(tester.widget<SidePanel>(find.byType(SidePanel)).minimal, isFalse);
    await drainTimers(tester);
  });

  testWidgets('embedded in a narrow host pane, the editor sizes itself by its pane', (WidgetTester tester) async {
    setView(tester, _desktop);
    await pumpEditor(
      tester,
      () => Row(
        children: <Widget>[
          const Expanded(child: SizedBox.expand()),
          SizedBox(width: _embeddedPaneWidth, child: editor()),
        ],
      ),
    );

    expect(shellProvider.windowSizeClass, WindowSizeClass.compact);
    expect(find.byType(CompactToolStrip), findsOneWidget);
    await drainTimers(tester);
  });
}
