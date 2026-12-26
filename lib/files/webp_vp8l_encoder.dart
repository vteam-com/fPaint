import 'dart:typed_data';

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/files/webp_encoder_shared.dart';
import 'package:fpaint/files/webp_huffman_codec.dart';
import 'package:fpaint/files/webp_transform_codec.dart';
import 'package:fpaint/models/webp_bit_writer.dart';
import 'package:image/image.dart' as img;

/// Encodes image data into the VP8L lossless bitstream format.
class WebPVp8LEncoder {
  WebPVp8LEncoder() : _huffmanCodec = WebPHuffmanCodec(), _transformCodec = WebPTransformCodec(WebPHuffmanCodec());

  final WebPHuffmanCodec _huffmanCodec;
  final WebPTransformCodec _transformCodec;

  /// Encodes the [image] pixels into VP8L bytes with transforms and LZ77.
  Uint8List encode(img.Image image, int width, int height) {
    final img.OutputBuffer out = img.OutputBuffer();

    final bool hasAlpha = image.numChannels >= AppMath.bytesPerPixel;
    final int header = (width - 1) | ((height - 1) << 14) | ((hasAlpha ? 1 : 0) << 28);
    out
      ..writeByte(WebPEncodingConstants.vp8lSignatureByte)
      ..writeUint32(header);

    final int predBlockW = (width + WebPEncodingConstants.predBlockSize - 1) ~/ WebPEncodingConstants.predBlockSize;
    final int predBlockH = (height + WebPEncodingConstants.predBlockSize - 1) ~/ WebPEncodingConstants.predBlockSize;
    final int numPixels = width * height;
    final Uint8List g = Uint8List(numPixels);
    final Uint8List r = Uint8List(numPixels);
    final Uint8List b = Uint8List(numPixels);
    final Uint8List a = Uint8List(numPixels);

    int i = 0;
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final img.Pixel p = image.getPixel(x, y);
        g[i] = p.g.toInt().clamp(0, WebPEncodingConstants.maxChannelValue);
        r[i] = p.r.toInt().clamp(0, WebPEncodingConstants.maxChannelValue);
        b[i] = p.b.toInt().clamp(0, WebPEncodingConstants.maxChannelValue);
        a[i] = hasAlpha
            ? p.a.toInt().clamp(0, WebPEncodingConstants.maxChannelValue)
            : WebPEncodingConstants.maxChannelValue;
        i++;
      }
    }

    _transformCodec.applySubtractGreenTransform(r, g, b, numPixels);

    final List<int> predModes = _transformCodec.selectPredictorModes(
      r,
      g,
      b,
      a,
      width,
      height,
      predBlockW,
      predBlockH,
      WebPEncodingConstants.predBlockSize,
    );

    _transformCodec.applyPredictorTransform(
      r,
      g,
      b,
      a,
      width,
      height,
      predBlockW,
      WebPEncodingConstants.predBlockSize,
      predModes,
    );

    final WebPBitWriter bw = WebPBitWriter()
      ..writeBits(1, 1)
      ..writeBits(
        WebPEncodingConstants.transformTypeSubtractGreen,
        WebPEncodingConstants.transformTypeBits,
      )
      ..writeBits(1, 1)
      ..writeBits(0, WebPEncodingConstants.transformTypeBits)
      ..writeBits(
        WebPEncodingConstants.predSizeBits - WebPEncodingConstants.predSizeBitsOffset,
        WebPEncodingConstants.predSizeBitsWidth,
      );

    _transformCodec.writePredictorSubImage(bw, predBlockW, predBlockH, predModes);

    bw
      ..writeBits(0, 1)
      ..writeBits(0, 1)
      ..writeBits(0, 1);

    final _WebPTokenStream tokens = _tokenize(r, g, b, a, numPixels);

    final List<int> greenFreq = List<int>.filled(WebPEncodingConstants.greenAlphabetSize, 0);
    final List<int> redFreq = List<int>.filled(WebPEncodingConstants.colorAlphabetSize, 0);
    final List<int> blueFreq = List<int>.filled(WebPEncodingConstants.colorAlphabetSize, 0);
    final List<int> alphaFreq = List<int>.filled(WebPEncodingConstants.colorAlphabetSize, 0);
    final List<int> distFreq = List<int>.filled(WebPEncodingConstants.distAlphabetSize, 0);

    int litPtr = 0;
    int refPtr = 0;
    for (final bool isLit in tokens.tokenIsLit) {
      if (isLit) {
        final int idx = tokens.tokenLitIdx[litPtr++];
        greenFreq[g[idx]]++;
        redFreq[r[idx]]++;
        blueFreq[b[idx]]++;
        alphaFreq[a[idx]]++;
      } else {
        final int len = tokens.tokenLen[refPtr];
        final int dist = tokens.tokenDist[refPtr];
        refPtr++;
        greenFreq[_lengthSymbol(len)]++;
        final int planeCode = _distToPlaneCode(width, dist);
        distFreq[_prefixCode(planeCode)]++;
      }
    }

    final WebPHuffmanTable green = _huffmanCodec.buildTable(greenFreq, WebPEncodingConstants.greenAlphabetSize);
    final WebPHuffmanTable red = _huffmanCodec.buildTable(redFreq, WebPEncodingConstants.colorAlphabetSize);
    final WebPHuffmanTable blue = _huffmanCodec.buildTable(blueFreq, WebPEncodingConstants.colorAlphabetSize);
    final WebPHuffmanTable alpha = _huffmanCodec.buildTable(alphaFreq, WebPEncodingConstants.colorAlphabetSize);
    final WebPHuffmanTable distance = _huffmanCodec.buildTable(distFreq, WebPEncodingConstants.distAlphabetSize);

    _huffmanCodec.writeHuffmanCode(bw, WebPEncodingConstants.greenAlphabetSize, green.lengths);
    _huffmanCodec.writeHuffmanCode(bw, WebPEncodingConstants.colorAlphabetSize, red.lengths);
    _huffmanCodec.writeHuffmanCode(bw, WebPEncodingConstants.colorAlphabetSize, blue.lengths);
    _huffmanCodec.writeHuffmanCode(bw, WebPEncodingConstants.colorAlphabetSize, alpha.lengths);
    _huffmanCodec.writeHuffmanCode(bw, WebPEncodingConstants.distAlphabetSize, distance.lengths);

    litPtr = 0;
    refPtr = 0;
    for (final bool isLit in tokens.tokenIsLit) {
      if (isLit) {
        final int idx = tokens.tokenLitIdx[litPtr++];
        _writeSymbol(bw, green, g[idx]);
        _writeSymbol(bw, red, r[idx]);
        _writeSymbol(bw, blue, b[idx]);
        _writeSymbol(bw, alpha, a[idx]);
      } else {
        final int len = tokens.tokenLen[refPtr];
        final int dist = tokens.tokenDist[refPtr];
        refPtr++;

        _writeSymbol(bw, green, _lengthSymbol(len));
        _writePrefixExtraBits(bw, len);

        final int planeCode = _distToPlaneCode(width, dist);
        _writeSymbol(bw, distance, _prefixCode(planeCode));
        _writePrefixExtraBits(bw, planeCode);
      }
    }

    bw.flush();
    out.writeBytes(bw.getBytes());
    return out.getBytes();
  }

  /// Tokenises pixel data using hash-chain LZ77 back-reference matching.
  _WebPTokenStream _tokenize(
    Uint8List r,
    Uint8List g,
    Uint8List b,
    Uint8List a,
    int numPixels,
  ) {
    final List<bool> tokenIsLit = <bool>[];
    final List<int> tokenLitIdx = <int>[];
    final List<int> tokenLen = <int>[];
    final List<int> tokenDist = <int>[];

    final Map<int, List<int>> hashChain = <int, List<int>>{};

    int pixelKey(int pos) =>
        (g[pos] << WebPEncodingConstants.byteShift3) |
        (r[pos] << WebPEncodingConstants.byteShift2) |
        (b[pos] << WebPEncodingConstants.byteShift1) |
        a[pos];

    void addToHash(int pos) {
      final List<int> list = hashChain.putIfAbsent(pixelKey(pos), () => <int>[]);
      if (list.length >= WebPEncodingConstants.maxHashChainLength) {
        list.removeAt(0);
      }
      list.add(pos);
    }

    int j = 0;
    while (j < numPixels) {
      int bestLen = 0;
      int bestDist = 0;
      final List<int>? candidates = hashChain[pixelKey(j)];
      if (j > 0 && candidates != null) {
        for (int ci = candidates.length - 1; ci >= 0; ci--) {
          final int c = candidates[ci];
          final int dist = j - c;
          if (dist > WebPEncodingConstants.maxVp8lBackRefDistance) {
            break;
          }

          int len = 1;
          while (len < WebPEncodingConstants.maxMatchLength &&
              j + len < numPixels &&
              g[j + len] == g[c + len] &&
              r[j + len] == r[c + len] &&
              b[j + len] == b[c + len] &&
              a[j + len] == a[c + len]) {
            len++;
          }
          if (len > bestLen || (len == bestLen && dist < bestDist)) {
            bestLen = len;
            bestDist = dist;
          }
        }
      }

      if (bestLen >= WebPEncodingConstants.minMatchLength) {
        tokenIsLit.add(false);
        tokenLen.add(bestLen);
        tokenDist.add(bestDist);
        for (int k = 0; k < bestLen; k++) {
          addToHash(j + k);
        }
        j += bestLen;
      } else {
        tokenIsLit.add(true);
        tokenLitIdx.add(j);
        addToHash(j);
        j++;
      }
    }

    return _WebPTokenStream(tokenIsLit, tokenLitIdx, tokenLen, tokenDist);
  }

  /// Returns the green-alphabet symbol for a back-reference [length]: the
  /// length's VP8L prefix code, after the literal symbols.
  int _lengthSymbol(int length) {
    assert(length >= 1 && length <= WebPEncodingConstants.maxMatchLength);
    return WebPEncodingConstants.lengthPrefixSymbolBase + _prefixCode(length);
  }

  /// Writes the symbol [symbol] with its code from [table].
  void _writeSymbol(WebPBitWriter bw, WebPHuffmanTable table, int symbol) {
    bw.writeBits(table.codes[symbol], table.lengths[symbol]);
  }

  /// Writes the extra bits that follow the prefix code of [value], if any.
  void _writePrefixExtraBits(WebPBitWriter bw, int value) {
    final (int extraBits, int extraValue) = _prefixExtra(value);
    if (extraBits > 0) {
      bw.writeBits(extraValue, extraBits);
    }
  }

  /// Converts a pixel distance to a VP8L plane code using the lookup table.
  int _distToPlaneCode(int width, int dist) {
    final int yoff = dist ~/ width;
    final int xoff = dist - yoff * width;
    if (xoff <= WebPEncodingConstants.planeLutWindow && yoff < WebPEncodingConstants.planeLutWindow) {
      return WebPEncodingConstants.planeLut[yoff * WebPEncodingConstants.planeLutCols +
              WebPEncodingConstants.planeLutWindow -
              xoff] +
          1;
    } else if (xoff > width - WebPEncodingConstants.planeLutWindow && yoff < WebPEncodingConstants.planeLutMaxYoff) {
      return WebPEncodingConstants.planeLut[(yoff + 1) * WebPEncodingConstants.planeLutCols +
              WebPEncodingConstants.planeLutWindow +
              width -
              xoff] +
          1;
    }
    return dist + WebPEncodingConstants.distancePlaneOffset;
  }

  /// Returns the VP8L prefix code of the 1-based [v] (a length or a
  /// distance plane code).
  int _prefixCode(int v) {
    final int val = v - 1;
    if (val < WebPEncodingConstants.prefixDirectCodes) {
      return val;
    }
    final int msb = _log2Floor(val);
    final int half = val >> (msb - 1) & 1;
    return WebPEncodingConstants.prefixBaseMultiplier * msb + half;
  }

  /// Returns the extra-bits count and value for the VP8L prefix code of [v].
  (int extraBits, int extraValue) _prefixExtra(int v) {
    final int val = v - 1;
    if (val < WebPEncodingConstants.prefixDirectCodes) {
      return (0, 0);
    }
    final int msb = _log2Floor(val);
    final int half = val >> (msb - 1) & 1;
    final int eb = msb - 1;
    final int base = (WebPEncodingConstants.prefixBaseMultiplier + half) << eb;
    return (eb, val - base);
  }

  int _log2Floor(int v) {
    int log = 0;
    int remaining = v;
    while (remaining > 1) {
      remaining >>= 1;
      log++;
    }
    return log;
  }
}

class _WebPTokenStream {
  _WebPTokenStream(
    this.tokenIsLit,
    this.tokenLitIdx,
    this.tokenLen,
    this.tokenDist,
  );

  final List<bool> tokenIsLit;
  final List<int> tokenLitIdx;
  final List<int> tokenLen;
  final List<int> tokenDist;
}
