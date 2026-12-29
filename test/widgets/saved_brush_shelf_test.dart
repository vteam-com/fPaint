import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/brush_style_picker.dart';
import 'package:fpaint/widgets/material_free.dart';

import '../helpers/widget_test_harness.dart';

const String _openLabel = 'Open';
const String _brushName = 'Inker';
const double _inkSize = 4;
const Key _firstTile = ValueKey<String>('${Keys.savedBrushTileKeyPrefixText}0');
const Key _firstMenu = ValueKey<String>('${Keys.savedBrushMenuKeyPrefixText}0');

void main() {
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));
  late AppPreferences preferences;
  late AppProvider appProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
    appProvider.selectedTool = ToolKind.brush;
    appProvider.brushSize = _inkSize;
  });

  Future<void> openLibrary(WidgetTester tester) async {
    await tester.pumpWidget(
      buildLocalizedScaffoldTestApp(
        bodyBuilder: (BuildContext context) => AppButtonText(
          text: _openLabel,
          onPressed: () => showBrushStylePicker(
            context,
            appProvider.brushStyle,
            (BrushStyle style) => appProvider.brushStyle = style,
            savedBrushesOf: appProvider,
          ),
        ),
      ),
    );
    await tester.tap(find.text(_openLabel));
    await tester.pumpAndSettle();
  }

  Future<void> chooseFromMenu(WidgetTester tester, String item) async {
    await tester.tap(find.byKey(_firstMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  testWidgets('saves the current settings under the name given', (WidgetTester tester) async {
    appProvider.brushStyle = BrushStyle.soft;
    await openLibrary(tester);

    await tester.tap(find.byKey(Keys.savedBrushSaveButton));
    await tester.pumpAndSettle();
    expect(
      find.text(l10n.savedBrushDefaultName(l10n.brushStyleSoft, _inkSize.round())),
      findsOneWidget,
      reason: 'the suggested name',
    );
    await tester.enterText(find.byKey(Keys.nameDialogTextField), _brushName);
    await tester.tap(find.byKey(Keys.nameDialogApplyButton));
    await tester.pumpAndSettle();

    expect(find.byKey(_firstTile), findsOneWidget);
    expect(preferences.savedBrushes.single.name, _brushName);
    expect(preferences.savedBrushes.single.style, BrushStyle.soft);
  });

  testWidgets('an empty name saves nothing', (WidgetTester tester) async {
    await openLibrary(tester);
    await tester.tap(find.byKey(Keys.savedBrushSaveButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(Keys.nameDialogTextField), '  ');
    await tester.tap(find.byKey(Keys.nameDialogApplyButton));
    await tester.pumpAndSettle();

    expect(preferences.savedBrushes, isEmpty);
  });

  testWidgets('tapping a saved brush takes it up and selects its style', (WidgetTester tester) async {
    appProvider.brushStyle = BrushStyle.soft;
    appProvider.saveCurrentBrush(_brushName);
    appProvider.brushStyle = BrushStyle.solid;
    await openLibrary(tester);

    await tester.tap(find.byKey(_firstTile));
    await tester.pumpAndSettle();

    expect(appProvider.brushStyle, BrushStyle.soft);
    expect(tester.widget<BrushLibrary>(find.byType(BrushLibrary)).value, BrushStyle.soft);
    await tester.pump(AppDefaults.brushSizePreviewDuration);
  });

  testWidgets('renames, and deletes with an undo', (WidgetTester tester) async {
    appProvider.saveCurrentBrush(_brushName);
    await openLibrary(tester);

    await chooseFromMenu(tester, l10n.savedBrushRename);
    await tester.enterText(find.byKey(Keys.nameDialogTextField), 'Liner');
    await tester.tap(find.byKey(Keys.nameDialogApplyButton));
    await tester.pumpAndSettle();
    expect(preferences.savedBrushes.single.name, 'Liner');

    await chooseFromMenu(tester, l10n.delete);
    expect(preferences.savedBrushes, isEmpty);
    expect(find.text(l10n.savedBrushDeleted('Liner')), findsOneWidget);

    await tester.tap(find.byKey(Keys.notificationAction));
    await tester.pumpAndSettle();
    expect(preferences.savedBrushes.single.name, 'Liner');
  });
}
