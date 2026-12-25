import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_effects.dart';
import 'package:material_ui/material_ui.dart';

const int _testImageWidth = 50;
const int _testImageHeight = 50;
const int _transparentNoiseTestSize = 8;
const int _transparentNoiseOpaqueInset = 2;
const double _halfStrength = 0.5;

/// Rounding slack, in 0–255 channel steps, for colour-matrix results.
const int _channelTolerance = 2;

/// A mid gray: every channel equal, so saturation must leave it unchanged.
const Color _neutralGray = Color(0xFF808080);

/// Half-transparent red, for checking that an effect keeps soft-edge alpha.
const Color _translucentRed = Color(0x80FF0000);

/// Creates a solid-color test image.
Future<ui.Image> _createTestImage({
  Color color = Colors.red,
  int width = _testImageWidth,
  int height = _testImageHeight,
}) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = color,
  );
  return recorder.endRecording().toImage(width, height);
}

Future<ui.Image> _createCheckerImage() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);

  for (int y = 0; y < _testImageHeight; y++) {
    for (int x = 0; x < _testImageWidth; x++) {
      final bool isEvenSquare = ((x ~/ AppMath.pair) + (y ~/ AppMath.pair)).isEven;
      canvas.drawRect(
        Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
        Paint()..color = isEvenSquare ? Colors.white : Colors.black,
      );
    }
  }

  return recorder.endRecording().toImage(_testImageWidth, _testImageHeight);
}

/// Creates an image with a transparent border around an opaque center square.
Future<ui.Image> _createTransparentBorderImage() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(
      _transparentNoiseOpaqueInset.toDouble(),
      _transparentNoiseOpaqueInset.toDouble(),
      (_transparentNoiseTestSize - (_transparentNoiseOpaqueInset * AppMath.pair)).toDouble(),
      (_transparentNoiseTestSize - (_transparentNoiseOpaqueInset * AppMath.pair)).toDouble(),
    ),
    Paint()..color = Colors.red,
  );
  return recorder.endRecording().toImage(
    _transparentNoiseTestSize,
    _transparentNoiseTestSize,
  );
}

Future<Uint8List> _imageBytes(ui.Image image) async {
  final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  expect(byteData, isNotNull);
  return byteData!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('applyGaussianBlur', () {
    test('returns original image when strength is zero', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyGaussianBlur(
        original,
        AppEffects.blurSigma,
        strength: AppEffects.minIntensity,
      );
      expect(result, same(original));
    });

    test('returns a new image with same dimensions when strength > 0', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyGaussianBlur(
        original,
        AppEffects.blurSigma,
      );
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('partial strength applies proportional sigma', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyGaussianBlur(
        original,
        AppEffects.blurSigma,
        strength: _halfStrength,
      );
      expect(result.width, original.width);
      expect(result.height, original.height);
    });
  });

  group('applyPixelate', () {
    test('returns original image when strength is zero', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyPixelate(
        original,
        strength: AppEffects.minIntensity,
      );
      expect(result, same(original));
    });

    test('returns new image at full strength', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyPixelate(original);
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('partial strength blends pixelated over original', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyPixelate(
        original,
        strength: _halfStrength,
      );
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('size changes the pixel block size', () async {
      final ui.Image original = await _createCheckerImage();
      final ui.Image fineResult = await applyPixelate(
        original,
        strength: AppEffects.maxIntensity,
        size: AppEffects.minSize,
      );
      final ui.Image coarseResult = await applyPixelate(
        original,
        strength: AppEffects.maxIntensity,
        size: AppEffects.maxSize,
      );

      expect(await _imageBytes(fineResult), isNot(equals(await _imageBytes(coarseResult))));
    });
  });

  group('applyGrayscale', () {
    test('returns original image when strength is zero', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyGrayscale(
        original,
        strength: AppEffects.minIntensity,
      );
      expect(result, same(original));
    });

    test('full strength produces grayscale image', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyGrayscale(original);
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('partial strength blends grayscale', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyGrayscale(
        original,
        strength: _halfStrength,
      );
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('leaves the alpha of soft edges untouched', () async {
      final ui.Image original = await _createTestImage(color: _translucentRed);
      final Uint8List before = await _imageBytes(original);
      final ui.Image result = await applyGrayscale(
        original,
        strength: _halfStrength,
      );
      final Uint8List after = await _imageBytes(result);

      expect(after[AppMath.rgbChannelAlpha], closeTo(before[AppMath.rgbChannelAlpha], _channelTolerance));
    });

    test('full strength produces neutral gray channels', () async {
      final ui.Image result = await applyGrayscale(
        await _createTestImage(),
        strength: AppEffects.maxIntensity,
      );
      final Uint8List bytes = await _imageBytes(result);

      expect(bytes[AppMath.rgbChannelGreen], closeTo(bytes[AppMath.rgbChannelRed], _channelTolerance));
      expect(bytes[AppMath.rgbChannelBlue], closeTo(bytes[AppMath.rgbChannelRed], _channelTolerance));
    });
  });

  group('applySaturation', () {
    test('returns original image when strength is zero', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applySaturation(
        original,
        strength: AppEffects.minIntensity,
      );
      expect(result, same(original));
    });

    for (final double strength in <double>[-AppEffects.maxIntensity, AppEffects.maxIntensity]) {
      test('keeps a neutral gray gray at strength $strength', () async {
        final ui.Image original = await _createTestImage(color: _neutralGray);
        final Uint8List before = await _imageBytes(original);
        final ui.Image result = await applySaturation(original, strength: strength);
        final Uint8List after = await _imageBytes(result);

        for (final int channel in <int>[
          AppMath.rgbChannelRed,
          AppMath.rgbChannelGreen,
          AppMath.rgbChannelBlue,
          AppMath.rgbChannelAlpha,
        ]) {
          expect(after[channel], closeTo(before[channel], _channelTolerance), reason: 'channel $channel');
        }
      });
    }

    test('fully desaturated matches grayscale', () async {
      final ui.Image original = await _createTestImage();
      final Uint8List desaturated = await _imageBytes(
        await applySaturation(original, strength: -AppEffects.maxIntensity),
      );
      final Uint8List grayscale = await _imageBytes(
        await applyGrayscale(original, strength: AppEffects.maxIntensity),
      );

      for (int channel = 0; channel < AppMath.bytesPerPixel; channel++) {
        expect(desaturated[channel], closeTo(grayscale[channel], _channelTolerance), reason: 'channel $channel');
      }
    });
  });

  group('applySharpen', () {
    test('returns original image when strength is zero', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applySharpen(
        original,
        strength: AppEffects.minIntensity,
      );
      expect(result, same(original));
    });

    test('full strength sharpens the image', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applySharpen(original);
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('partial strength applies proportional sharpening', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applySharpen(
        original,
        strength: _halfStrength,
      );
      expect(result.width, original.width);
      expect(result.height, original.height);
    });
  });

  group('applyNoise', () {
    test('returns original image when strength is zero', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyNoise(
        original,
        strength: AppEffects.minIntensity,
      );
      expect(result, same(original));
    });

    test('full strength adds noise', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyNoise(original);
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('partial strength adds proportional noise', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyNoise(
        original,
        strength: _halfStrength,
      );
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('size changes the noise grain', () async {
      final ui.Image original = await _createTestImage(color: Colors.grey);
      final ui.Image fineResult = await applyNoise(
        original,
        strength: AppEffects.maxIntensity,
        size: AppEffects.minSize,
        random: Random(7),
      );
      final ui.Image coarseResult = await applyNoise(
        original,
        strength: AppEffects.maxIntensity,
        size: AppEffects.maxSize,
        random: Random(7),
      );

      expect(await _imageBytes(fineResult), isNot(equals(await _imageBytes(coarseResult))));
    });

    test('preserves fully transparent pixels', () async {
      final ui.Image original = await _createTransparentBorderImage();
      final ui.Image result = await applyNoise(
        original,
        strength: AppEffects.maxIntensity,
        random: Random(7),
      );
      final Uint8List resultBytes = await _imageBytes(result);
      final int topLeftPixelBase = 0;

      expect(resultBytes[topLeftPixelBase], 0);
      expect(resultBytes[topLeftPixelBase + 1], 0);
      expect(resultBytes[topLeftPixelBase + 2], 0);
      expect(resultBytes[topLeftPixelBase + AppMath.rgbChannelAlpha], 0);
    });
  });

  group('applyVignette', () {
    test('returns original image when strength is zero', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyVignette(
        original,
        strength: AppEffects.minIntensity,
      );
      expect(result, same(original));
    });

    test('full strength applies vignette', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyVignette(original);
      expect(result.width, original.width);
      expect(result.height, original.height);
    });

    test('partial strength applies blended vignette', () async {
      final ui.Image original = await _createTestImage();
      final ui.Image result = await applyVignette(
        original,
        strength: _halfStrength,
      );
      expect(result.width, original.width);
      expect(result.height, original.height);
    });
  });

  test('resolveEffectSize maps the clamped size onto the pixel range', () {
    expect(resolveEffectSize(AppEffects.minSize, 2, 10), 2);
    expect(resolveEffectSize(AppEffects.maxSize, 2, 10), 10);
    expect(resolveEffectSize(AppEffects.maxSize * 2, 2, 10), 10);
    expect(pixelateBlockSize(AppEffects.minSize), AppEffects.pixelateMinBlockSize);
    expect(noiseCellSize(AppEffects.maxSize), AppEffects.noiseMaxCellSize);
  });
}
