import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/compact_tool_strip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color _pickedColor = Color(0xFF3366CC);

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

  Future<void> pumpStrip(WidgetTester tester, {AppProvider? app}) async {
    final AppProvider provider = app ?? appProvider;
    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: shellProvider,
        preferences: preferences,
        app: provider,
        layers: provider.layers,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Align(
            alignment: Alignment.bottomRight,
            child: CompactToolStrip(appProvider: provider, shellProvider: shellProvider),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Opens the color picker from the swatch and picks [_pickedColor] in it.
  Future<void> pickFromSwatch(WidgetTester tester) async {
    await tester.tap(find.byKey(Keys.compactToolStripColor));
    await tester.pumpAndSettle();
    expect(find.byType(ColorPickerDialog), findsOneWidget);
    tester.widget<ColorPickerDialog>(find.byType(ColorPickerDialog)).onColorChanged(_pickedColor);
    await tester.pump();
  }

  testWidgets('the tool button opens the panel overlay', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    await pumpStrip(tester);

    expect(find.byKey(Keys.compactToolStrip), findsOneWidget);
    await tester.tap(find.byKey(Keys.compactToolStripTool));
    await tester.pump();

    expect(shellProvider.showMenu, isTrue);
  });

  testWidgets('a stroking tool shows and changes the brush color', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.brush;
    await pumpStrip(tester);

    await pickFromSwatch(tester);

    expect(appProvider.brushColor, _pickedColor);
  });

  testWidgets('a filling tool shows and changes the fill color', (WidgetTester tester) async {
    await pumpStrip(tester);
    appProvider.selectedTool = ToolKind.fill;
    await tester.pump();

    await pickFromSwatch(tester);

    expect(appProvider.fillColor, _pickedColor);
  });

  testWidgets('tools without a color, and armed effects, show no swatch', (WidgetTester tester) async {
    appProvider.selectedTool = ToolKind.selector;
    await pumpStrip(tester);
    expect(find.byKey(Keys.compactToolStripColor), findsNothing);

    appProvider.selectedTool = ToolKind.brush;
    await tester.pump();
    expect(find.byKey(Keys.compactToolStripColor), findsOneWidget);

    appProvider.armEffectBrush(SelectionEffect.blur);
    await tester.pump();
    expect(find.byKey(Keys.compactToolStripColor), findsNothing);
  });

  testWidgets('follows a replaced app provider', (WidgetTester tester) async {
    await pumpStrip(tester);
    final AppProvider replacement = AppProvider(preferences: preferences);
    replacement.selectedTool = ToolKind.selector;

    await pumpStrip(tester, app: replacement);

    expect(find.byKey(Keys.compactToolStripColor), findsNothing);
  });
}
