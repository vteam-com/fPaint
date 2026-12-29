import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/palette_extraction.dart';

import 'layer_pixel_test_helpers.dart';
import 'picture_test_helpers.dart';

const ui.Size _pictureSize = ui.Size(400, 300);
const ui.Color _accent = ui.Color(0xFFE02060);

/// Straight-RGBA pixels: [count] of each color.
Uint8List _pixels(Map<ui.Color, int> counts) => Uint8List.fromList(<int>[
  for (final MapEntry<ui.Color, int>(:ui.Color key, :int value) in counts.entries)
    for (int pixel = 0; pixel < value; pixel++) ...<int>[
      (key.r * 255).round(),
      (key.g * 255).round(),
      (key.b * 255).round(),
      (key.a * 255).round(),
    ],
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a picture of a few colors gives those colors, from dark to light', () async {
    final ui.Image picture = await createQuartersPicture(_pictureSize);
    final List<ui.Color> colors = await extractPaletteFromImage(picture);

    // Reading the colors leaves the picture to its owner.
    expect(picture.debugDisposed, isFalse);
    picture.dispose();

    expect(colors, hasLength(4));
    expect(colors, <Matcher>[
      isColorNear(quarterBottomLeft),
      isColorNear(quarterTopLeft),
      isColorNear(quarterTopRight),
      isColorNear(quarterBottomRight),
    ]);
  });

  test('a small accent beats yet another shade of the background', () {
    final Map<ui.Color, int> counts = <ui.Color, int>{
      for (int shade = 40; shade < 220; shade += 4) ui.Color.fromARGB(255, shade, shade, shade): 1000,
      _accent: 20,
    };
    final List<ui.Color> colors = extractPaletteColors(_pixels(counts));

    expect(colors.map((ui.Color color) => color.toARGB32()), contains(_accent.toARGB32()));
  });

  test('never gives more colors than asked, nor two that look the same', () {
    final Map<ui.Color, int> rainbow = <ui.Color, int>{
      for (int hue = 0; hue < 256; hue += 2) ui.Color.fromARGB(255, hue, 255 - hue, (hue * 3) % 256): 10,
    };
    expect(extractPaletteColors(_pixels(rainbow)), hasLength(AppPalette.extractedColorCount));

    final Map<ui.Color, int> nearlyTheSame = <ui.Color, int>{
      const ui.Color(0xFF406080): 50,
      const ui.Color(0xFF446484): 50,
    };
    expect(extractPaletteColors(_pixels(nearlyTheSame)), hasLength(1));
  });

  test('transparent pixels count for nothing', () async {
    expect(extractPaletteColors(_pixels(<ui.Color, int>{const ui.Color(0x20FF0000): 100})), isEmpty);
    expect(
      extractPaletteColors(_pixels(<ui.Color, int>{const ui.Color(0x20FF0000): 100, _accent: 1})).single.toARGB32(),
      _accent.toARGB32(),
    );

    final ui.Image empty = await renderCanvasImage(width: 4, height: 4, draw: (ui.Canvas _) {});
    expect(await extractPaletteFromImage(empty), isEmpty);
    empty.dispose();
  });
}
