import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ColorHelper Actual Tests', () {
    group('Hex String Conversions', () {
      test('colorToHexString', () {
        expect(colorToHexString(const Color(0xFF112233)), '#FF112233');
        expect(colorToHexString(const Color(0x80AABBCC), includeAlpha: true, alphaFirst: true), '#80AABBCC');
        expect(colorToHexString(const Color(0x80AABBCC), includeAlpha: true, alphaFirst: false), '#AABBCC80');
        expect(colorToHexString(const Color(0xFFCCDDEE), includeAlpha: false), '#CCDDEE');
        expect(colorToHexString(const Color(0xFF445566), separator: '-'), '#FF-44-55-66');
      });

      test('getColorComponentsAsHex', () {
        expect(getColorComponentsAsHex(const Color(0xFF123456)), <String>['FF', '12', '34', '56']);
        expect(getColorComponentsAsHex(const Color(0xAB785634), true, false), <String>['78', '56', '34', 'AB']);
        expect(getColorComponentsAsHex(const Color(0xFFCDEEFF), false), <String>['CD', 'EE', 'FF']);
      });

      test('getColorFromString', () {
        expect(getColorFromString('#FF112233'), const Color(0xFF112233));
        expect(getColorFromString('FF112233'), const Color(0xFF112233));
        expect(getColorFromString('#112233'), const Color(0xFF112233)); // Assumes FF alpha
        expect(getColorFromString('112233'), const Color(0xFF112233)); // Assumes FF alpha
        expect(getColorFromString('invalid'), Colors.transparent);
        expect(getColorFromString(''), Colors.transparent);
      });
    });

    group('Color Properties and Conversions', () {
      test('hslToColor defaults to a fully saturated, opaque color', () {
        expect(hslToColor(0, 0.5), const Color.fromARGB(255, 255, 0, 0));
        expect(hslToColor(120, 0.5), const Color.fromARGB(255, 0, 255, 0));
        expect(hslToColor(240, 0.5), const Color.fromARGB(255, 0, 0, 255));
      });

      test('hslToColor honors saturation and alpha', () {
        expect(hslToColor(0, 0.5, saturation: 0), const Color.fromARGB(255, 128, 128, 128));
        expect(hslToColor(120, 0.5, alpha: 0.5).a, closeTo(0.5, 0.01));
      });

      test('pureHueColor is the full-saturation, full-value hue', () {
        expect(pureHueColor(0), const Color(0xFFFF0000));
        expect(pureHueColor(240), const Color(0xFF0000FF));
      });
    });
  });
}
