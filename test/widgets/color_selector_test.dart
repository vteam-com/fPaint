// ignore_for_file: unnecessary_import

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/keys.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ColorSelector Widget Tests', () {
    testWidgets('Initial rendering reflects input color', (WidgetTester tester) async {
      // Using blue as it has a non-zero hue, to avoid potential issues with hue=0 being default/uninitialized for slider
      const Color initialColor = Color.fromARGB(255, 0, 0, 255); // Blue

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ColorSelector(
              color: initialColor,
              onColorChanged: (Color color) {
                //
              },
            ),
          ),
        ),
      );

      // Find sliders (there are 3: Hue, Brightness, Alpha)
      final Finder sliders = find.byType(AppSlider);
      expect(sliders, findsNWidgets(3));

      // Verify slider positions based on initialColor (Red: H=0, S=1, V=1 or L=0.5 for HSL)
      // The ColorSelector uses a custom HSL-like model where brightness is L.
      // Red: H=0, L=0.5, A=1.0
      final HSLColor hslColor = HSLColor.fromColor(initialColor);

      final AppSlider hueSlider = tester.widget(sliders.at(0));
      expect(hueSlider.value, closeTo(hslColor.hue, 0.1));

      final AppSlider brightnessSlider = tester.widget(sliders.at(1));
      expect(brightnessSlider.value, closeTo(hslColor.lightness, 0.01));

      final AppSlider alphaSlider = tester.widget(sliders.at(2));
      expect(alphaSlider.value, closeTo(hslColor.alpha, 0.01));
    });

    testWidgets('Hue slider interaction calls onColorChanged and updates color', (WidgetTester tester) async {
      Color currentColor = const Color.fromARGB(255, 255, 0, 0); // Initial Red
      Color? newColorReported;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return MaterialApp(
              home: Scaffold(
                body: ColorSelector(
                  color: currentColor,
                  onColorChanged: (Color color) {
                    setState(() {
                      newColorReported = color;
                      currentColor = color; // Keep widget updated if it rebuilds with new color
                    });
                  },
                ),
              ),
            );
          },
        ),
      );

      final Finder sliders = find.byType(AppSlider);
      expect(sliders, findsNWidgets(3));

      // Change Hue to 120 (Green)
      await tester.drag(sliders.at(0), const Offset(100.0, 0.0)); // Simulate a drag, precise value is hard
      await tester.pumpAndSettle(); // Let slider animation finish

      // For more precise value setting:
      final Finder hueSliderFinder = sliders.at(0);
      final AppSlider hueSliderWidget = tester.widget(hueSliderFinder);
      const double targetHue = 120.0;
      // Call onChanged directly, as drag is imprecise for exact value verification
      hueSliderWidget.onChanged!(targetHue);
      await tester.pumpAndSettle();

      expect(newColorReported, isNotNull);
      final HSLColor hslNewColor = HSLColor.fromColor(newColorReported!);
      expect(hslNewColor.hue, closeTo(targetHue, 0.5)); // Hue should be approx 120
      // Default S is 1.0, L is 0.5 if not black/white for the hue slider logic
      // Check if brightness was reset to 0.5 if it was 0 or 1
      final HSLColor initialHsl = HSLColor.fromColor(const Color.fromARGB(255, 255, 0, 0));
      if (initialHsl.lightness == 0.0 || initialHsl.lightness == 1.0) {
        expect(hslNewColor.lightness, closeTo(0.5, 0.01));
      } else {
        expect(hslNewColor.lightness, closeTo(initialHsl.lightness, 0.01));
      }
      expect(hslNewColor.alpha, closeTo(initialHsl.alpha, 0.01));
    });

    testWidgets('Brightness slider interaction calls onColorChanged', (WidgetTester tester) async {
      const Color currentColor = Color.fromARGB(255, 255, 0, 0); // Initial Red
      Color? newColorReported;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ColorSelector(
              color: currentColor,
              onColorChanged: (Color color) {
                newColorReported = color;
              },
            ),
          ),
        ),
      );

      final Finder brightnessSliderFinder = find.byType(AppSlider).at(1);
      final AppSlider brightnessSliderWidget = tester.widget(brightnessSliderFinder);
      brightnessSliderWidget.onChanged!(0.8); // Change brightness
      await tester.pumpAndSettle();

      expect(newColorReported, isNotNull);
      expect(HSLColor.fromColor(newColorReported!).lightness, closeTo(0.8, 0.01));
    });

    testWidgets('Alpha slider interaction calls onColorChanged', (WidgetTester tester) async {
      const Color currentColor = Color.fromARGB(255, 255, 0, 0); // Initial Red
      Color? newColorReported;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ColorSelector(
              color: currentColor,
              onColorChanged: (Color color) {
                newColorReported = color;
              },
            ),
          ),
        ),
      );

      final Finder alphaSliderFinder = find.byType(AppSlider).at(2);
      final AppSlider alphaSliderWidget = tester.widget(alphaSliderFinder);
      alphaSliderWidget.onChanged!(0.5); // Change alpha
      await tester.pumpAndSettle();

      expect(newColorReported, isNotNull);
      expect((newColorReported!.a * 255.0).round(), closeTo((0.5 * 255).round(), 1)); // Alpha is 0-255
    });

    testWidgets(
      'didUpdateWidget updates internal HSV and Alpha state',
      (WidgetTester tester) async {
        Color testColor = Colors.cyan; // Start with Cyan (H=180)
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ColorSelector(
                color: testColor,
                onColorChanged: (Color color) {},
              ),
            ),
          ),
        );

        // Verify initial slider state for Colors.cyan.
        Finder sliders = find.byType(AppSlider);
        final HSLColor initialCyanHsl = HSLColor.fromColor(Colors.cyan); // Actual HSL for Colors.cyan
        AppSlider hueSliderWidget = tester.widget(sliders.at(0));
        expect(hueSliderWidget.value, closeTo(initialCyanHsl.hue, 0.1));
        expect(tester.widget<AppSlider>(sliders.at(1)).value, closeTo(initialCyanHsl.lightness, 0.01));
        expect(tester.widget<AppSlider>(sliders.at(2)).value, closeTo(Colors.cyan.a, 0.01));

        // Change color property and rebuild to Orange
        testColor = Colors.orange; // Orange: H~30-38, L~0.5, A=1.0
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ColorSelector(
                color: testColor,
                onColorChanged: (Color color) {},
              ),
            ),
          ),
        );

        sliders = find.byType(AppSlider);
        final HSLColor orangeHsl = HSLColor.fromColor(Colors.orange);
        // Verify state for Colors.orange.
        hueSliderWidget = tester.widget(sliders.at(0)); // Re-fetch slider
        expect(hueSliderWidget.value, closeTo(orangeHsl.hue, 0.1));
        expect(tester.widget<AppSlider>(sliders.at(1)).value, closeTo(orangeHsl.lightness, 0.01));
        expect(tester.widget<AppSlider>(sliders.at(2)).value, closeTo(Colors.orange.a, 0.01));
      },
      // Re-enabled: verify hue/init update behavior directly.
    );
  });

  group('CustomPainters Tests', () {
    testWidgets('HueGradientPainter shouldRepaint is false', (WidgetTester tester) async {
      final HueGradientPainter painter = HueGradientPainter();
      expect(painter.shouldRepaint(HueGradientPainter()), isFalse);
    });

    testWidgets('BrightnessGradientPainter shouldRepaint based on hue', (WidgetTester tester) async {
      final BrightnessGradientPainter painter1 = BrightnessGradientPainter(hue: 0);
      final BrightnessGradientPainter painter2 = BrightnessGradientPainter(hue: 0);
      final BrightnessGradientPainter painter3 = BrightnessGradientPainter(hue: 120);
      expect(painter1.shouldRepaint(painter2), isFalse); // Same hue
      expect(painter1.shouldRepaint(painter3), isTrue); // Different hue
    });

    testWidgets('AlphaGradientPainter spans its color from transparent to opaque', (WidgetTester tester) async {
      final AlphaGradientPainter painter1 = AlphaGradientPainter(color: hslToColor(0, 0.5));
      final AlphaGradientPainter painter2 = AlphaGradientPainter(color: hslToColor(0, 0.5, alpha: 0.3));
      final AlphaGradientPainter painter3 = AlphaGradientPainter(color: hslToColor(120, 0.5));

      expect(painter1.colors.first.a, 0);
      expect(painter2.colors.last.a, 1); // The color's own alpha never caps the strip.
      expect(painter1.shouldRepaint(painter2), isFalse); // Same color, alpha ignored
      expect(painter1.shouldRepaint(painter3), isTrue); // Different color
    });
  });

  group('showColorPicker Utility', () {
    testWidgets(
      'showColorPicker calls showDialog with ColorPickerDialog',
      (WidgetTester tester) async {
        Color selectedColorOut = Colors.transparent;
        const Key titleIconKey = Key('color_picker_title_icon');
        final ShellProvider shellProvider = ShellProvider()..deviceSizeSmall = false;
        final LayersProvider layersProvider = LayersProvider()..topColors = <ColorUsage>[];

        // Set a larger physical size for the test window to avoid overflow
        final Size originalSize = tester.view.physicalSize; // Correct way to get size
        final double originalPixelRatio = tester.view.devicePixelRatio;
        tester.view.physicalSize = const Size(1200 * 3.0, 1200 * 3.0); // Set physical pixels
        tester.view.devicePixelRatio = 3.0; // Set device pixel ratio
        addTearDown(() {
          tester.view.physicalSize = originalSize;
          tester.view.devicePixelRatio = originalPixelRatio;
        });

        await tester.pumpWidget(
          InheritedControllerScope<ShellProvider>(
            controller: shellProvider,
            child: InheritedControllerScope<LayersProvider>(
              controller: layersProvider,
              child: MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                // Added ThemeData
                theme: ThemeData(),
                home: Scaffold(
                  body: Builder(
                    builder: (BuildContext context) {
                      return AppButtonPrimary(
                        onPressed: () {
                          showColorPicker(
                            context: context,
                            title: 'Test Picker',
                            titleIcon: const AppSvgIcon(
                              key: titleIconKey,
                              icon: AppIcon.colorLens,
                            ),
                            color: Colors.red, // Initial color for the dialog's ColorSelector
                            onSelectedColor: (Color color) {
                              selectedColorOut = color;
                            },
                          );
                        },
                        text: 'Show Picker',
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show Picker'));
        await tester.pumpAndSettle(); // Allow dialog to show

        // Check if ColorPickerDialog is shown
        expect(find.byType(ColorPickerDialog), findsOneWidget);
        expect(find.text('Test Picker'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (Widget widget) => widget is AppSvgIcon && widget.key == titleIconKey,
          ),
          findsOneWidget,
        );

        // The dialog opens on the wheel; this test drives the slider picker,
        // so switch to it first.
        await tester.tap(find.byKey(Keys.colorPickerModeSlidersButton));
        await tester.pumpAndSettle();

        // Simulate selecting a color by interacting with the ColorSelector's slider inside the dialog
        final Finder sliderInDialogFinder = find.descendant(
          of: find.byType(ColorPickerDialog),
          matching: find.byType(AppSlider),
        );
        expect(sliderInDialogFinder, findsNWidgets(3)); // Hue, Brightness, Alpha sliders

        final AppSlider hueSliderInDialog = tester.widget(sliderInDialogFinder.at(0));

        // Simulate changing hue to 120.0 (Greenish) while preserving
        // saturation, lightness and alpha from the input color.
        final HSLColor initialHsl = HSLColor.fromColor(Colors.red);
        final Color expectedSelectedColor = initialHsl.withHue(120.0).toColor();

        hueSliderInDialog.onChanged!(120.0);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        expect(selectedColorOut.toARGB32(), expectedSelectedColor.toARGB32());
        expect(find.byType(ColorPickerDialog), findsNothing);
      },
      // Re-enabled: verify dialog callback flow end-to-end.
    );
  });

  group('ColorSelector saturation', () {
    Future<List<Color>> pumpSelector(WidgetTester tester, Color color) async {
      final List<Color> reported = <Color>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ColorSelector(color: color, onColorChanged: reported.add),
          ),
        ),
      );
      return reported;
    }

    testWidgets('alpha and brightness edits keep a muted color muted', (WidgetTester tester) async {
      const Color dustyBlue = Color(0xFF6A7B8C);
      final double saturation = HSLColor.fromColor(dustyBlue).saturation;
      final List<Color> reported = await pumpSelector(tester, dustyBlue);
      final Finder sliders = find.byType(AppSlider);

      tester.widget<AppSlider>(sliders.at(2)).onChanged!(0.5);
      tester.widget<AppSlider>(sliders.at(1)).onChanged!(0.4);
      await tester.pump();

      for (final Color color in reported) {
        expect(HSLColor.fromColor(color).saturation, closeTo(saturation, 0.02));
      }
    });

    testWidgets('a hue pick on grey moves to the pure hue', (WidgetTester tester) async {
      final List<Color> reported = await pumpSelector(tester, const Color(0xFF808080));

      tester.widget<AppSlider>(find.byType(AppSlider).at(0)).onChanged!(120);
      await tester.pump();

      expect(HSLColor.fromColor(reported.last).saturation, closeTo(1, 0.01));
      expect(HSLColor.fromColor(reported.last).hue, closeTo(120, 0.5));
    });
  });
}
