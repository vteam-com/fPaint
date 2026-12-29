import 'dart:math';
import 'dart:typed_data';

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/fill_mask.dart';

/// Grows a flood fill under the lines around it, so no pale rim is left between
/// the color and the soft edge of a line.
///
/// It stops at the middle of a line: a pixel that stands out from the filled
/// color clearly less than the ones crossed to reach it is the far side, where
/// the fill has no business. A thin line is therefore never painted across,
/// however far the fill is told to grow.
class FillExpander {
  FillExpander(this._mask, this._pixels, {required this._seedKey});

  /// Every other step takes the diagonal neighbours too, which rounds the
  /// corners the fill grows around.
  static const List<(int, int)> _edgeSteps = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
  static const List<(int, int)> _ringSteps = <(int, int)>[..._edgeSteps, (1, 1), (-1, 1), (1, -1), (-1, -1)];

  final FillMask _mask;

  /// The raster the fill was sampled from, as straight RGBA.
  final Uint8List _pixels;
  final int _seedKey;
  late final int _seedAlpha = _alphaAt(_seedKey);
  late final int _seedInk = _inkAt(_seedKey);

  /// Grows the fill by [distance] pixels. Pixels that closing a gap cut off stay
  /// out of it.
  void expand(int distance) {
    List<int> edge = _edgeOfFill();
    // The most each pixel's way there stood out from the filled color.
    List<int> peaks = List<int>.filled(edge.length, AppMath.zero);
    for (int step = AppMath.zero; step < distance && edge.isNotEmpty; step += AppMath.one) {
      final List<int> nextEdge = <int>[];
      final List<int> nextPeaks = <int>[];
      final List<(int, int)> steps = step.isEven ? _edgeSteps : _ringSteps;
      for (int index = AppMath.zero; index < edge.length; index += AppMath.one) {
        final int peak = peaks[index];
        for (final (int dx, int dy) in steps) {
          final int? next = _neighbour(edge[index], dx, dy);
          if (next == null || _mask.cells[next] != AppMath.zero) {
            continue;
          }
          final int contrast = _contrastAt(next);
          if (contrast < peak - AppFloodFill.expandContrastDropMax) {
            continue;
          }
          _mask.cells[next] = AppFloodFill.visitedMarker;
          nextEdge.add(next);
          nextPeaks.add(max(peak, contrast));
        }
      }
      edge = nextEdge;
      peaks = nextPeaks;
    }
    _mask.widenBox(distance);
  }

  int _alphaAt(int key) => _pixels[key * AppMath.bytesPerPixel + AppMath.rgbChannelAlpha];

  /// How much the pixel at [key] stands out from the filled color (0–255), by
  /// how dark and how opaque it is.
  int _contrastAt(int key) => ((_inkAt(key) - _seedInk).abs() + (_alphaAt(key) - _seedAlpha).abs()) ~/ AppMath.pair;

  /// The pixels of the fill with a pixel outside it beside them.
  List<int> _edgeOfFill() {
    final List<int> edge = <int>[];
    for (int y = _mask.top; y <= _mask.bottom; y += AppMath.one) {
      for (int x = _mask.left; x <= _mask.right; x += AppMath.one) {
        final int key = y * _mask.width + x;
        if (_mask.isInside(key) && _touchesOutside(key, x, y)) {
          edge.add(key);
        }
      }
    }
    return edge;
  }

  /// How dark the pixel at [key] is (0–255); a transparent one is not at all.
  int _inkAt(int key) {
    final int index = key * AppMath.bytesPerPixel;
    final int brightness =
        (_pixels[index + AppMath.rgbChannelRed] * AppFloodFill.brightnessWeightRed +
            _pixels[index + AppMath.rgbChannelGreen] * AppFloodFill.brightnessWeightGreen +
            _pixels[index + AppMath.rgbChannelBlue] * AppFloodFill.brightnessWeightBlue) ~/
        AppFloodFill.brightnessWeightTotal;
    return (AppLimits.rgbChannelMax - brightness) * _alphaAt(key) ~/ AppLimits.rgbChannelMax;
  }

  /// The key of the pixel [dx], [dy] away from [key], or null off the raster.
  int? _neighbour(int key, int dx, int dy) {
    final int x = key % _mask.width + dx;
    final int y = key ~/ _mask.width + dy;
    return x < AppMath.zero || y < AppMath.zero || x >= _mask.width || y >= _mask.height ? null : y * _mask.width + x;
  }

  /// Whether a pixel beside the one at [key], in column [x] and row [y], is
  /// outside the fill. Inlined: it runs for every pixel of the fill.
  @pragma('vm:prefer-inline')
  bool _touchesOutside(int key, int x, int y) {
    final Uint8List cells = _mask.cells;
    return (x > AppMath.zero && cells[key - AppMath.one] == AppMath.zero) ||
        (x < _mask.width - AppMath.one && cells[key + AppMath.one] == AppMath.zero) ||
        (y > AppMath.zero && cells[key - _mask.width] == AppMath.zero) ||
        (y < _mask.height - AppMath.one && cells[key + _mask.width] == AppMath.zero);
  }
}
