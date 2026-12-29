import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';

/// Similar pixels of a picture, taken together as one color.
typedef _ColorGroup = ({ui.Color color, double weight});

/// The colors that sum up [picture], from dark to light, or none when it is
/// fully transparent. [picture] stays the caller's to dispose.
Future<List<ui.Color>> extractPaletteFromImage(ui.Image picture) async {
  final ui.Image sample = await shrinkImageToFit(picture, AppPalette.sampleMaxSide);
  final Uint8List? pixels = await extractImagePixels(sample, format: ui.ImageByteFormat.rawStraightRgba);
  sample.dispose();
  return pixels == null ? const <ui.Color>[] : extractPaletteColors(pixels);
}

/// The colors that sum up straight-RGBA [pixels], from dark to light.
///
/// Not the most common ones, which in a photo are many shades of one sky: each
/// color added is common, saturated, and different from the ones before it.
List<ui.Color> extractPaletteColors(Uint8List pixels, {int maxCount = AppPalette.extractedColorCount}) {
  final List<_ColorGroup> groups = _groupSimilarPixels(pixels);
  // How different each group is from every color picked so far.
  final List<double> distances = List<double>.filled(groups.length, AppPalette.farColorDistance);
  final List<ui.Color> picked = <ui.Color>[];

  while (picked.length < maxCount) {
    int? best;
    double bestScore = AppMath.zero.toDouble();
    for (int index = 0; index < groups.length; index++) {
      final double score = groups[index].weight * distances[index];
      if (distances[index] >= AppPalette.minColorDistance && score > bestScore) {
        best = index;
        bestScore = score;
      }
    }
    if (best == null) {
      break;
    }
    final ui.Color color = groups[best].color;
    picked.add(color);
    for (int index = 0; index < groups.length; index++) {
      distances[index] = math.min(distances[index], _colorDistance(groups[index].color, color));
    }
  }

  return picked..sort((ui.Color a, ui.Color b) => a.computeLuminance().compareTo(b.computeLuminance()));
}

/// Groups the opaque pixels of [pixels] by their leading bits, each group with
/// its average color and how much it counts.
List<_ColorGroup> _groupSimilarPixels(Uint8List pixels) {
  const int bits = AppPalette.binBitsPerChannel;
  const int droppedBits = AppPalette.binIgnoredBits;
  const int groupCount = 1 << (bits * AppEffects.rgbChannelCount);
  final Uint32List counts = Uint32List(groupCount);
  final Float64List reds = Float64List(groupCount);
  final Float64List greens = Float64List(groupCount);
  final Float64List blues = Float64List(groupCount);

  for (int offset = 0; offset + AppMath.rgbChannelAlpha < pixels.length; offset += AppMath.bytesPerPixel) {
    if (pixels[offset + AppMath.rgbChannelAlpha] < AppPalette.minAlpha) {
      continue;
    }
    final int red = pixels[offset + AppMath.rgbChannelRed];
    final int green = pixels[offset + AppMath.rgbChannelGreen];
    final int blue = pixels[offset + AppMath.rgbChannelBlue];
    final int group = (((red >> droppedBits) << bits | (green >> droppedBits)) << bits) | (blue >> droppedBits);
    counts[group]++;
    reds[group] += red;
    greens[group] += green;
    blues[group] += blue;
  }

  return <_ColorGroup>[
    for (int group = 0; group < groupCount; group++)
      if (counts[group] > 0)
        _weighedGroup(
          ui.Color.fromARGB(
            AppLimits.rgbChannelMax,
            (reds[group] / counts[group]).round(),
            (greens[group] / counts[group]).round(),
            (blues[group] / counts[group]).round(),
          ),
          counts[group],
        ),
  ];
}

/// The group of [count] pixels around [color]. The square root keeps a large
/// plain background from outweighing everything else.
_ColorGroup _weighedGroup(ui.Color color, int count) {
  final double strongest = math.max(color.r, math.max(color.g, color.b));
  final double weakest = math.min(color.r, math.min(color.g, color.b));
  return (color: color, weight: math.sqrt(count) * (AppPalette.neutralWeight + strongest - weakest));
}

/// How different [a] and [b] look, from 0 (the same) to 1 (black and white).
double _colorDistance(ui.Color a, ui.Color b) {
  final double red = a.r - b.r;
  final double green = a.g - b.g;
  final double blue = a.b - b.b;
  return math.sqrt(
    AppPalette.redDistanceWeight * red * red +
        AppPalette.greenDistanceWeight * green * green +
        AppPalette.blueDistanceWeight * blue * blue,
  );
}
