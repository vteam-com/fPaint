import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/files/package_image_bridge.dart';
import 'package:fpaint/files/webp_encoder.dart';
import 'package:image/image.dart' as img;

const int _width = 37;
const int _height = 23;
const int _bytesPerPixel = 4;
const int _channelMax = 255;
const int _stripeHeight = 6;

/// Builds RGBA pixels with gradients, varying alpha, a flat run (for LZ77
/// back-references) and noise, so every predictor mode and both literal and
/// back-reference tokens are exercised.
Uint8List _testPixels() {
  final Uint8List rgba = Uint8List(_width * _height * _bytesPerPixel);
  int seed = 7;
  for (int y = 0; y < _height; y++) {
    for (int x = 0; x < _width; x++) {
      final int index = (y * _width + x) * _bytesPerPixel;
      seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
      final bool flatStripe = y < _stripeHeight;
      rgba[index] = flatStripe ? 40 : (x * 7) & _channelMax;
      rgba[index + 1] = flatStripe ? 120 : (y * 11 + x) & _channelMax;
      rgba[index + 2] = flatStripe ? 200 : seed & _channelMax;
      rgba[index + 3] = flatStripe ? _channelMax : (x * y * 3) & _channelMax;
    }
  }
  return rgba;
}

void main() {
  test('WebPEncoder round-trips every pixel exactly', () {
    final Uint8List rgba = _testPixels();

    final Uint8List encoded = WebPEncoder().encode(packageImageFromRgbaBytes(rgba, _width, _height));
    final img.Image? decoded = img.decodeWebP(encoded);

    expect(decoded, isNotNull);
    expect(decoded!.width, _width);
    expect(decoded.height, _height);
    for (int y = 0; y < _height; y++) {
      for (int x = 0; x < _width; x++) {
        final int index = (y * _width + x) * _bytesPerPixel;
        final img.Pixel pixel = decoded.getPixel(x, y);
        expect(
          <int>[pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt(), pixel.a.toInt()],
          rgba.sublist(index, index + _bytesPerPixel),
          reason: 'pixel ($x, $y)',
        );
      }
    }
  });
}
