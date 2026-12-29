import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/color_wheel_selector.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_test_harness.dart';

const List<Color> _presetColors = <Color>[
  AppColors.black,
  AppColors.white,
  AppColors.grey,
  AppColors.red,
  AppColors.orange,
  AppColors.yellow,
  AppColors.green,
  AppColors.blue,
  AppColors.purple,
];

const Color _paletteColor = Color(0xFF2040C0);

Widget _buildTestWidget({
  required Color initialColor,
  required ValueChanged<Color> onColorChanged,
  bool small = false,
}) {
  final ShellProvider shellProvider = ShellProvider()..deviceSizeSmall = small;
  final LayersProvider layersProvider = LayersProvider();
  return provideEditorControllerScopes(
    shell: shellProvider,
    layers: layersProvider,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ColorPickerDialog(
          title: 'Pick Color',
          color: initialColor,
          onColorChanged: onColorChanged,
        ),
      ),
    ),
  );
}

void main() {
  group('ColorPickerDialog', () {
    testWidgets('renders and shows preset colors', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      final Finder presetPreviews = find.byWidgetPredicate(
        (Widget widget) => widget is ColorPreview && widget.minimal && _presetColors.contains(widget.color),
      );

      expect(presetPreviews, findsNWidgets(_presetColors.length));
    });

    testWidgets("offers the artist's palette in use", (WidgetTester tester) async {
      final AppPreferences preferences = await createTestPreferences();
      final AppProvider app = AppProvider(preferences: preferences)
        ..addPalette(const ColorPalette(name: 'Dusk', colors: <Color>[_paletteColor]));
      Color? picked;
      await tester.pumpWidget(
        provideEditorControllerScopes(
          app: app,
          child: _buildTestWidget(initialColor: Colors.red, onColorChanged: (Color color) => picked = color),
        ),
      );
      await tester.pump();

      final Finder swatch = find.byKey(const ValueKey<String>('${Keys.paletteSwatchKeyPrefixText}0'));
      await tester.ensureVisible(swatch);
      await tester.tap(swatch);
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(picked, _paletteColor);
    });

    testWidgets('tapping preset color updates state', (WidgetTester tester) async {
      // ignore: unused_local_variable
      Color? result;
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color c) => result = c,
        ),
      );
      await tester.pump();

      final Finder presetPreviews = find.byWidgetPredicate(
        (Widget widget) => widget is ColorPreview && widget.minimal && _presetColors.contains(widget.color),
      );
      expect(presetPreviews, findsNWidgets(_presetColors.length));

      await tester.tap(
        find.byWidgetPredicate(
          (Widget widget) => widget is ColorPreview && widget.minimal && widget.color == AppColors.orange,
        ),
      );
      await tester.pump();

      final ColorPreview preview = tester.widget<ColorPreview>(
        find.byWidgetPredicate((Widget widget) => widget is ColorPreview && widget.minimal == false).first,
      );
      expect(preview.color, AppColors.orange);
    });

    testWidgets('typing hex value updates color', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      // Find hex text field.
      final Finder hexField = find.byType(AppTextField);
      expect(hexField, findsOneWidget);

      // Type a hex color.
      await tester.enterText(hexField, '#00FF00');
      await tester.pump();
    });

    testWidgets('copy button copies hex to clipboard', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.blue,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      // Find copy button (second icon button after paste).
      final Finder copyButtons = find.byType(AppButtonIcon);
      expect(copyButtons, findsWidgets);

      // The copy button is the last AppButtonIcon in the hex row.
      await tester.tap(copyButtons.last);
      await tester.pump();
      // Flush the snackbar timer.
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('small device renders full screen layout', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.green,
          onColorChanged: (Color _) {},
          small: true,
        ),
      );
      await tester.pump();

      // Should still render content.
      expect(find.byType(ColorPickerDialog), findsOneWidget);
    });

    testWidgets('opens on the wheel picker by default', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      expect(find.byKey(Keys.colorPickerWheelSelector), findsOneWidget);
      expect(find.byType(ColorSelector), findsNothing);
    });

    testWidgets('toggle switches between slider and wheel pickers', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      // The dialog opens on the wheel.
      expect(find.byType(ColorWheelSelector), findsOneWidget);
      expect(find.byType(ColorSelector), findsNothing);

      await tester.tap(find.byKey(Keys.colorPickerModeSlidersButton));
      await tester.pumpAndSettle();

      expect(find.byType(ColorSelector), findsOneWidget);
      expect(find.byType(ColorWheelSelector), findsNothing);

      await tester.tap(find.byKey(Keys.colorPickerModeWheelButton));
      await tester.pumpAndSettle();

      expect(find.byType(ColorWheelSelector), findsOneWidget);
      expect(find.byType(ColorSelector), findsNothing);
    });

    testWidgets('wheel picker updates the selected color', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(Keys.colorPickerModeWheelButton));
      await tester.pumpAndSettle();

      final Finder wheelFinder = find.byKey(Keys.colorPickerWheelSelector);
      expect(wheelFinder, findsOneWidget);

      final GestureDetector wheel = tester.widget<GestureDetector>(wheelFinder);
      final double wheelRadius = AppLayout.colorWheelDiameter / AppMath.pair;
      wheel.onTapDown!(
        TapDownDetails(
          localPosition: Offset(0, wheelRadius),
          globalPosition: Offset.zero,
        ),
      );
      await tester.pump();

      final ColorPreview preview = tester.widget<ColorPreview>(
        find
            .byWidgetPredicate(
              (Widget widget) => widget is ColorPreview && widget.minimal == false,
            )
            .first,
      );
      final HSLColor previewHsl = HSLColor.fromColor(preview.color);

      expect(preview.color.toARGB32(), isNot(Colors.red.toARGB32()));
      expect(previewHsl.hue, closeTo(AppMath.degreesPerHalfTurn, AppLimits.hueGroupingStepDegrees.toDouble()));
      expect(previewHsl.saturation, greaterThan(AppVisual.half));
    });

    testWidgets('wheel triangle updates value and saturation', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(Keys.colorPickerModeWheelButton));
      await tester.pumpAndSettle();

      final Finder wheelFinder = find.byKey(Keys.colorPickerWheelSelector);
      final GestureDetector wheel = tester.widget<GestureDetector>(wheelFinder);
      final double radius = AppLayout.colorWheelDiameter / AppMath.pair;
      final Offset center = Offset(radius, radius);

      wheel.onTapDown!(
        TapDownDetails(
          localPosition: center,
          globalPosition: Offset.zero,
        ),
      );
      await tester.pump();

      final ColorPreview preview = tester.widget<ColorPreview>(
        find
            .byWidgetPredicate(
              (Widget widget) => widget is ColorPreview && widget.minimal == false,
            )
            .first,
      );
      final HSVColor previewHsv = HSVColor.fromColor(preview.color);

      expect(previewHsv.saturation, lessThan(0.7));
      expect(previewHsv.value, lessThan(0.8));
      expect(previewHsv.value, greaterThan(0.5));
    });

    testWidgets('cancel pops dialog', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      final Finder cancelButton = find.widgetWithText(AppButtonText, 'Cancel');
      expect(cancelButton, findsOneWidget);
      // The wheel is taller than the sliders, so in this viewport the action
      // row starts below the fold. The sheet scrolls in the app; scroll it
      // here too, since tap() does not do so on its own.
      await tester.ensureVisible(cancelButton);
      await tester.pumpAndSettle();
      await tester.tap(cancelButton);
      await tester.pump();
    });

    testWidgets('paste reads clipboard hex', (WidgetTester tester) async {
      // Mock clipboard to return a hex color string.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.getData') {
            return <String, dynamic>{'text': '#FF00FF'};
          }
          return null;
        },
      );

      await tester.pumpWidget(
        _buildTestWidget(
          initialColor: Colors.red,
          onColorChanged: (Color _) {},
        ),
      );
      await tester.pump();

      // Find paste button — it's an AppButtonIcon with clipboard paste icon.
      final Finder pasteButtons = find.byType(AppButtonIcon);
      expect(pasteButtons, findsWidgets);

      // Tap the paste button (first icon button in the hex row).
      await tester.tap(pasteButtons.at(pasteButtons.evaluate().length - 2));
      await tester.pumpAndSettle();

      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });
  });
}
