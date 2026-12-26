import 'dart:typed_data';

import 'package:fpaint/files/webp_encoder_shared.dart';
import 'package:fpaint/files/webp_huffman_codec.dart';
import 'package:fpaint/models/webp_bit_writer.dart';

/// Applies and writes VP8L spatial transforms (subtract-green, predictor).
class WebPTransformCodec {
  WebPTransformCodec(this._huffmanCodec);

  final WebPHuffmanCodec _huffmanCodec;

  /// Applies the subtract-green transform, subtracting green from red and blue.
  void applySubtractGreenTransform(
    Uint8List r,
    Uint8List g,
    Uint8List b,
    int numPixels,
  ) {
    for (int i = 0; i < numPixels; i++) {
      r[i] = (r[i] - g[i]) & WebPEncodingConstants.byteMask;
      b[i] = (b[i] - g[i]) & WebPEncodingConstants.byteMask;
    }
  }

  /// Selects the best predictor mode per block to minimise residual cost.
  ///
  /// Each candidate is scored with the same RGBA prediction
  /// [applyPredictorTransform] applies, so the chosen mode is the one that
  /// actually yields the smallest residuals.
  List<int> selectPredictorModes(
    Uint8List r,
    Uint8List g,
    Uint8List b,
    Uint8List a,
    int width,
    int height,
    int blockW,
    int blockH,
    int blockSize,
  ) {
    final List<int> candidates = <int>[
      WebPEncodingConstants.predictorModeLeft,
      WebPEncodingConstants.predictorModeTop,
      WebPEncodingConstants.predictorModeAverage,
      WebPEncodingConstants.predictorModeSelect,
    ];
    final List<int> modes = List<int>.filled(
      blockW * blockH,
      WebPEncodingConstants.predictorModeSelect,
    );

    for (int by = 0; by < blockH; by++) {
      for (int bx = 0; bx < blockW; bx++) {
        final int x0 = bx * blockSize;
        final int y0 = by * blockSize;
        final int x1 = (x0 + blockSize).clamp(0, width);
        final int y1 = (y0 + blockSize).clamp(0, height);

        int bestMode = WebPEncodingConstants.predictorModeSelect;
        int bestCost = WebPEncodingConstants.maxCostSentinel;

        for (final int m in candidates) {
          int cost = 0;
          for (int y = y0; y < y1; y++) {
            for (int x = x0; x < x1; x++) {
              final int idx = y * width + x;
              final int source = _predictorSource(r, g, b, a, m, idx, x, y, width);
              cost +=
                  _residualCost(r[idx] - _predictedValue(r, source, idx, width, 0)) +
                  _residualCost(g[idx] - _predictedValue(g, source, idx, width, 0)) +
                  _residualCost(b[idx] - _predictedValue(b, source, idx, width, 0)) +
                  _residualCost(
                    a[idx] - _predictedValue(a, source, idx, width, WebPEncodingConstants.maxChannelValue),
                  );
            }
          }
          if (cost < bestCost) {
            bestCost = cost;
            bestMode = m;
          }
        }
        modes[by * blockW + bx] = bestMode;
      }
    }

    return modes;
  }

  /// Applies the predictor transform in-place, replacing pixels with residuals.
  void applyPredictorTransform(
    Uint8List r,
    Uint8List g,
    Uint8List b,
    Uint8List a,
    int width,
    int height,
    int blockW,
    int blockSize,
    List<int> modes,
  ) {
    final Uint8List origR = Uint8List.fromList(r);
    final Uint8List origG = Uint8List.fromList(g);
    final Uint8List origB = Uint8List.fromList(b);
    final Uint8List origA = Uint8List.fromList(a);
    final int shift = blockSize.bitLength - 1;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final int i = y * width + x;
        final int mode = modes[(y >> shift) * blockW + (x >> shift)];
        final int source = _predictorSource(origR, origG, origB, origA, mode, i, x, y, width);
        r[i] = (origR[i] - _predictedValue(origR, source, i, width, 0)) & WebPEncodingConstants.byteMask;
        g[i] = (origG[i] - _predictedValue(origG, source, i, width, 0)) & WebPEncodingConstants.byteMask;
        b[i] = (origB[i] - _predictedValue(origB, source, i, width, 0)) & WebPEncodingConstants.byteMask;
        a[i] =
            (origA[i] - _predictedValue(origA, source, i, width, WebPEncodingConstants.maxChannelValue)) &
            WebPEncodingConstants.byteMask;
      }
    }
  }

  /// Returns which neighbour the VP8L [mode] predictor copies for pixel [i]
  /// at ([x], [y]) of a [width]-wide image: a pixel index, or
  /// [WebPEncodingConstants.predictorSourceAverage] when it averages the left
  /// and top pixels, or [WebPEncodingConstants.predictorSourceOpaqueBlack] for
  /// the first pixel.
  ///
  /// The top row always predicts from the left and the left column from the
  /// top, as the VP8L spec requires. Select compares all four channels.
  int _predictorSource(
    Uint8List r,
    Uint8List g,
    Uint8List b,
    Uint8List a,
    int mode,
    int i,
    int x,
    int y,
    int width,
  ) {
    final int left = i - 1;
    final int top = i - width;
    if (y == 0) {
      return x == 0 ? WebPEncodingConstants.predictorSourceOpaqueBlack : left;
    }
    if (x == 0) {
      return top;
    }
    switch (mode) {
      case WebPEncodingConstants.predictorModeLeft:
        return left;
      case WebPEncodingConstants.predictorModeTop:
        return top;
      case WebPEncodingConstants.predictorModeAverage:
        return WebPEncodingConstants.predictorSourceAverage;
      default:
        final int topLeft = top - 1;
        final int leftDistance =
            (r[left] - r[topLeft]).abs() +
            (g[left] - g[topLeft]).abs() +
            (b[left] - b[topLeft]).abs() +
            (a[left] - a[topLeft]).abs();
        final int topDistance =
            (r[top] - r[topLeft]).abs() +
            (g[top] - g[topLeft]).abs() +
            (b[top] - b[topLeft]).abs() +
            (a[top] - a[topLeft]).abs();
        return leftDistance <= topDistance ? top : left;
    }
  }

  /// Returns [channel]'s predicted value for pixel [i] from a
  /// [_predictorSource] result; [firstPixelValue] is the opaque-black value
  /// for this channel (0 for colour, 255 for alpha).
  int _predictedValue(Uint8List channel, int source, int i, int width, int firstPixelValue) {
    if (source >= 0) {
      return channel[source];
    }
    if (source == WebPEncodingConstants.predictorSourceAverage) {
      return (channel[i - 1] + channel[i - width]) >> 1;
    }
    return firstPixelValue;
  }

  /// Returns the magnitude of a wrapped 8-bit residual (its distance from 0).
  int _residualCost(int difference) {
    final int residual = difference & WebPEncodingConstants.byteMask;
    return residual < WebPEncodingConstants.signedWrapThreshold
        ? residual
        : WebPEncodingConstants.channelRange - residual;
  }

  /// Writes the predictor sub-image (mode grid) into the VP8L bitstream.
  void writePredictorSubImage(
    WebPBitWriter bw,
    int blockW,
    int blockH,
    List<int> modes,
  ) {
    final int n = blockW * blockH;
    final List<int> greenFreq = List<int>.filled(WebPEncodingConstants.greenAlphabetSize, 0);
    for (final int m in modes) {
      greenFreq[m]++;
    }

    final WebPHuffmanTable green = _huffmanCodec.buildTable(greenFreq, WebPEncodingConstants.greenAlphabetSize);

    bw.writeBits(0, 1);
    _huffmanCodec.writeHuffmanCode(
      bw,
      WebPEncodingConstants.greenAlphabetSize,
      green.lengths,
    );

    bw
      ..writeBits(1, 1)
      ..writeBits(0, 1)
      ..writeBits(0, 1)
      ..writeBits(0, 1)
      ..writeBits(1, 1)
      ..writeBits(0, 1)
      ..writeBits(0, 1)
      ..writeBits(0, 1)
      ..writeBits(1, 1)
      ..writeBits(0, 1)
      ..writeBits(1, 1)
      ..writeBits(
        WebPEncodingConstants.maxChannelValue,
        WebPEncodingConstants.simpleSymbolEightBitWidth,
      )
      ..writeBits(1, 1)
      ..writeBits(0, 1)
      ..writeBits(0, 1)
      ..writeBits(0, 1);

    for (int i = 0; i < n; i++) {
      final int mode = modes[i];
      bw.writeBits(green.codes[mode], green.lengths[mode]);
    }
  }
}
