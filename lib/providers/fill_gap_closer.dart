import 'dart:math';
import 'dart:typed_data';

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/fill_mask.dart';

/// Keeps a flood fill from leaking through small gaps in the line art.
///
/// A gap is a passage that is narrow beside the areas on both sides of it: a
/// place where a shape merely gets a little thinner is not one, and fills like
/// the rest. The areas behind the gaps are found by exploring the fill from the
/// tapped pixel, widest passages first. Then the tapped area and those spread
/// over the fill, again widest places first, so they meet at the gaps.
///
/// It works on a copy of the fill's box with a frame of empty pixels around it.
/// The frame stops the fill like a line does, so a gap between a line and the
/// edge of the canvas closes too, and no step needs a bounds check.
class FillGapCloser {
  /// Closes the gaps up to [gap] pixels wide in the lines around a fill.
  FillGapCloser(this._mask, {required int gap})
    : _stride = _mask.columns + AppMath.pair,
      _distance = Uint8List((_mask.columns + AppMath.pair) * (_mask.rows + AppMath.pair)),
      // The middle of a passage is this far from its sides at most.
      _reach = (gap / AppMath.pair).ceil() * AppFloodFill.straightStep;

  static const int _seedSide = 1;
  static const int _otherSide = 2;

  /// Distance of each pixel to the nearest one outside the fill, in
  /// [AppFloodFill.straightStep] units, up to [_farthest]. Zero outside the fill.
  final Uint8List _distance;

  /// Distances past this one make no difference: the place is wide enough to
  /// have the widest gap beside it.
  late final int _farthest = (_reach * AppFloodFill.gapShareDenominator / AppFloodFill.gapShareNumerator).ceil();

  final FillMask _mask;

  /// Pixels waiting to be visited, by how wide the way to them is.
  late final List<List<int>> _open = List<List<int>>.generate(_farthest + AppMath.one, (int _) => <int>[]);
  int _openWidest = AppMath.zero;

  /// Distance to the lines in the middle of the widest gap to close.
  final int _reach;

  /// The area each pixel belongs to: none yet, [_seedSide] or [_otherSide].
  late final Uint8List _side = Uint8List(_distance.length);

  /// Steps to the four pixels that share an edge with a pixel.
  late final List<int> _steps = <int>[AppMath.one, -AppMath.one, _stride, -_stride];

  /// Pixels in one row of the framed copy.
  final int _stride;

  /// Cuts from the fill everything that the pixel at ([seedX], [seedY]) reaches
  /// only through a gap.
  void close({required int seedX, required int seedY}) {
    _measureDistances();
    _findAreas((seedY - _mask.top + AppMath.one) * _stride + seedX - _mask.left + AppMath.one);
    _spreadAreas();
    _cutOtherSide();
  }

  /// Takes the areas behind the gaps out of the fill.
  void _cutOtherSide() {
    _forEachRow((int key, int maskKey) {
      for (int column = AppMath.zero; column < _mask.columns; column += AppMath.one) {
        if (_side[key + column] == _otherSide) {
          _mask.cells[maskKey + column] = AppFloodFill.cutOffMarker;
        }
      }
    });
  }

  /// The distance of the pixel at [key] judging by its four neighbours before
  /// it, or after it, as [direction] is -1 or 1.
  @pragma('vm:prefer-inline')
  int _distanceFrom(int key, int direction) {
    final int row = key + direction * _stride;
    final int straight = min(_distance[key + direction], _distance[row]);
    final int diagonal = min(_distance[row - AppMath.one], _distance[row + AppMath.one]);
    return min(straight + AppFloodFill.straightStep, diagonal + AppFloodFill.diagonalStep);
  }

  /// Marks the widest place around the pixel at [seed], and the first wide place
  /// behind every gap, in [_side], and leaves them in [_open] to spread from.
  void _findAreas(int seed) {
    // The narrowest passage on the widest way to each pixel.
    final Uint8List passages = Uint8List(_distance.length)..[seed] = _distance[seed];
    final Uint8List visited = Uint8List(_distance.length);
    final List<int> behindGaps = <int>[];
    int widest = seed;
    _push(seed, _distance[seed]);
    for (int? key = _popWidest(); key != null; key = _popWidest()) {
      if (visited[key] != AppMath.zero) {
        continue;
      }
      visited[key] = AppMath.one;
      for (final int step in _steps) {
        final int next = key + step;
        final int distance = _distance[next];
        if (distance == AppMath.zero || visited[next] != AppMath.zero) {
          continue;
        }
        int passage = min(passages[key], distance);
        if (passage <= _reach && _isGap(passage, distance) && _isGap(passage, _distance[widest])) {
          visited[next] = AppMath.one;
          behindGaps.add(next);
          continue;
        }
        if (distance > _distance[widest]) {
          // Still climbing out of the corner that was tapped.
          widest = next;
          passage = distance;
        }
        if (passage > passages[next]) {
          passages[next] = passage;
          _push(next, passage);
        }
      }
    }

    _side[widest] = _seedSide;
    _push(widest, _distance[widest]);
    for (final int key in behindGaps) {
      _side[key] = _otherSide;
      _push(key, _distance[key]);
    }
  }

  /// Calls [visit] with the first pixel of each row, as addressed here and in
  /// the mask.
  void _forEachRow(void Function(int key, int maskKey) visit) {
    for (int row = AppMath.zero; row < _mask.rows; row += AppMath.one) {
      visit(
        (row + AppMath.one) * _stride + AppMath.one,
        (_mask.top + row) * _mask.width + _mask.left,
      );
    }
  }

  /// Whether a [passage] is narrow enough beside an area to be a gap in its
  /// outline, both given as the distance from their middle to the lines.
  @pragma('vm:prefer-inline')
  bool _isGap(int passage, int area) =>
      passage * AppFloodFill.gapShareDenominator <= area * AppFloodFill.gapShareNumerator;

  /// Fills [_distance]: one pass carries the distances down and to the right,
  /// the second one back.
  void _measureDistances() {
    _forEachRow((int key, int maskKey) {
      for (int column = AppMath.zero; column < _mask.columns; column += AppMath.one) {
        if (_mask.isInside(maskKey + column)) {
          _distance[key + column] = min(_farthest, _distanceFrom(key + column, -AppMath.one));
        }
      }
    });
    for (int key = _distance.length - _stride - AppMath.one; key > _stride; key -= AppMath.one) {
      if (_distance[key] > AppMath.zero) {
        _distance[key] = min(_distance[key], _distanceFrom(key, AppMath.one));
      }
    }
  }

  /// Takes the pixel with the widest way to it from [_open]; null when none is
  /// left.
  int? _popWidest() {
    while (_openWidest > AppMath.zero && _open[_openWidest].isEmpty) {
      _openWidest -= AppMath.one;
    }
    return _open[_openWidest].isEmpty ? null : _open[_openWidest].removeLast();
  }

  /// Leaves the pixel at [key] in [_open], with a way [width] wide to it.
  void _push(int key, int width) {
    _open[width].add(key);
    _openWidest = max(_openWidest, width);
  }

  /// Spreads the areas in [_open] over the whole fill, widest places first.
  void _spreadAreas() {
    for (int? key = _popWidest(); key != null; key = _popWidest()) {
      for (final int step in _steps) {
        final int next = key + step;
        if (_side[next] == AppMath.zero && _distance[next] > AppMath.zero) {
          _side[next] = _side[key];
          _push(next, _distance[next]);
        }
      }
    }
  }
}
