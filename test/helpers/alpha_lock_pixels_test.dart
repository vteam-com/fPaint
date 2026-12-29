import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/alpha_lock_pixels.dart';

void main() {
  test('a pixel keeps its transparency, and its color as far as it was thinned', () {
    final Uint8List original = Uint8List.fromList(<int>[
      ...<int>[200, 100, 0, 255], // Solid: smeared thin.
      ...<int>[200, 100, 0, 255], // Solid: smeared solid.
      ...<int>[10, 20, 30, 0], // Empty: smeared into.
      ...<int>[200, 100, 0, 100], // Translucent: made denser.
    ]);
    final Uint8List pixels = Uint8List.fromList(<int>[
      ...<int>[0, 0, 0, 51],
      ...<int>[0, 50, 90, 255],
      ...<int>[200, 100, 0, 128],
      ...<int>[0, 50, 90, 200],
    ]);

    restoreAlphaInPlace(pixels, original);

    expect(pixels, <int>[
      ...<int>[160, 80, 0, 255],
      ...<int>[0, 50, 90, 255],
      ...<int>[200, 100, 0, 0],
      ...<int>[0, 50, 90, 100],
    ]);
  });

  test('only pixels that show become opaque', () {
    final Uint8List pixels = Uint8List.fromList(<int>[1, 2, 3, 0, 4, 5, 6, 1, 7, 8, 9, 255]);
    makeVisiblePixelsOpaqueInPlace(pixels);
    expect(pixels, <int>[1, 2, 3, 0, 4, 5, 6, 255, 7, 8, 9, 255]);
  });
}
