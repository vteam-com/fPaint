import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/models/color_palette.dart';

const Color _red = Color(0xFFD02020);
const Color _glow = Color(0x66D9784A);
const ColorPalette _palette = ColorPalette(name: 'Dusk', colors: <Color>[_red, _glow]);

void main() {
  test('survives being written and read, transparency included', () {
    final ColorPalette? read = ColorPalette.decode(_palette.encode());
    expect(read?.name, _palette.name);
    expect(read?.colors, _palette.colors);
  });

  test('reads nothing from text that holds no palette, and skips bad colors', () {
    expect(ColorPalette.decode('not json'), isNull);
    expect(ColorPalette.decode('{"colors":[1]}'), isNull, reason: 'no name');
    expect(ColorPalette.decode('{"name":"Bare"}')?.colors, isEmpty);
    expect(ColorPalette.decode('{"name":"Odd","colors":["x",4291829792]}')?.colors, <Color>[_red]);
  });

  test('changes come back as a new palette', () {
    expect(_palette.renamed('Dawn').name, 'Dawn');
    expect(_palette.withoutColorAt(0).colors, <Color>[_glow]);
    expect(_palette.colors, <Color>[_red, _glow]);
  });

  test('holds a color once', () {
    const Color blue = Color(0xFF2040C0);
    expect(_palette.withColor(_red), same(_palette));
    expect(_palette.withColor(blue).colors, <Color>[_red, _glow, blue]);
  });
}
