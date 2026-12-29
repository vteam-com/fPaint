import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_dialog.dart';
import 'package:fpaint/widgets/brush_size_picker.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/text_attributes_widget.dart';
import 'package:fpaint/widgets/text_formatting_controls.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_test_harness.dart';

const double _newSize = 48;
const Color _newColor = Color(0xFF336699);

void main() {
  late AppPreferences preferences;
  late AppProvider appProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
  });

  Future<void> pumpAttributes(WidgetTester tester, {bool minimal = false}) => tester.pumpWidget(
    provideEditorControllerScopes(
      shell: ShellProvider(),
      preferences: preferences,
      app: appProvider,
      layers: appProvider.layers,
      child: buildLocalizedScaffoldTestApp(
        bodyBuilder: (BuildContext _) => SingleChildScrollView(child: TextAttributesWidget(minimal: minimal)),
      ),
    ),
  );

  testWidgets('in the rail, the size, style and color buttons open dialogs', (WidgetTester tester) async {
    await pumpAttributes(tester, minimal: true);

    await tester.tap(
      find.byWidgetPredicate((Widget widget) => widget is AppButtonIcon && widget.icon == AppIcon.formatSize),
    );
    await tester.pumpAndSettle();
    final Finder picker = find.byType(BrushSizePicker).last;
    expect(ModalRoute.of(tester.element(picker))!.isFirst, isFalse, reason: 'the picker opened over the panel');
    tester.widget<BrushSizePicker>(picker).onChanged(_newSize);
    expect(appProvider.textToolState.size, _newSize);
    Navigator.of(tester.element(picker)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Keys.toolPanelTextStyleButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Keys.textEditorBoldButton));
    await tester.pump();
    expect(appProvider.textToolState.fontWeight, FontWeight.bold);
    Navigator.of(tester.element(find.byType(AppDialog))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Keys.toolPanelFontColor));
    await tester.pumpAndSettle();
    tester.widget<ColorPickerDialog>(find.byType(ColorPickerDialog)).onColorChanged(_newColor);
    expect(appProvider.textToolState.color, _newColor);
  });

  testWidgets('the inline controls edit size, alignment and color', (WidgetTester tester) async {
    await pumpAttributes(tester);

    tester.widget<BrushSizePicker>(find.byType(BrushSizePicker)).onChanged(_newSize);
    tester.widget<TextAlignmentDropdown>(find.byType(TextAlignmentDropdown)).onChanged(TextAlign.right);
    tester.widget<ColorSelector>(find.byType(ColorSelector)).onColorChanged(_newColor);

    expect(appProvider.textToolState.size, _newSize);
    expect(appProvider.textToolState.textAlign, TextAlign.right);
    expect(appProvider.textToolState.color, _newColor);
  });
}
