import 'dart:typed_data';

import 'package:fpaint/constants/constants.dart';

/// Gives [pixels] the transparency of [original], in place: the alpha lock for
/// brushes that compute their result on the CPU (smudge, blur).
///
/// Both hold the same area as straight (un-premultiplied) RGBA. Where the brush
/// thinned a pixel out, the color it left there counts for only as much as is
/// left of it, and the original color makes up the rest.
void restoreAlphaInPlace(Uint8List pixels, Uint8List original) {
  for (int index = AppMath.zero; index < pixels.length; index += AppMath.bytesPerPixel) {
    final int alphaIndex = index + AppEffects.rgbChannelCount;
    final int alpha = pixels[alphaIndex];
    final int originalAlpha = original[alphaIndex];
    if (alpha < originalAlpha) {
      for (int channel = index; channel < alphaIndex; channel++) {
        pixels[channel] = (pixels[channel] * alpha + original[channel] * (originalAlpha - alpha)) ~/ originalAlpha;
      }
    }
    pixels[alphaIndex] = originalAlpha;
  }
}

/// Makes every pixel of [pixels] (straight RGBA) that is not fully transparent
/// opaque, in place.
///
/// An alpha-locked patch is mixed in by the layer's own alpha, so a patch that
/// carried that alpha too would be applied twice.
void makeVisiblePixelsOpaqueInPlace(Uint8List pixels) {
  for (int index = AppEffects.rgbChannelCount; index < pixels.length; index += AppMath.bytesPerPixel) {
    if (pixels[index] != AppMath.zero) {
      pixels[index] = AppLimits.rgbChannelMax;
    }
  }
}
