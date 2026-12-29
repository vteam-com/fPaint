import 'dart:math';
import 'dart:typed_data';

import 'package:fpaint/constants/constants.dart';

/// The pixels a flood fill takes, one byte each, and the box that holds them.
///
/// A pixel is addressed by its key, `y * width + x`. Its byte is zero outside
/// the fill, [AppFloodFill.visitedMarker] inside it, and
/// [AppFloodFill.cutOffMarker] where closing a gap took it out again.
class FillMask {
  FillMask({
    required this.cells,
    required this.width,
    required this.height,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  /// One marker per pixel of the raster.
  final Uint8List cells;

  /// Size of the raster.
  final int width;
  final int height;

  /// First and last column and row that can hold a pixel of the fill.
  int left;
  int top;
  int right;
  int bottom;

  /// Columns in the box.
  int get columns => right - left + AppMath.one;

  /// Rows in the box.
  int get rows => bottom - top + AppMath.one;

  /// Whether the fill takes the pixel at [key].
  @pragma('vm:prefer-inline')
  bool isInside(int key) => cells[key] == AppFloodFill.visitedMarker;

  /// Widens the box by [distance] pixels on every side, within the raster.
  void widenBox(int distance) {
    left = max(AppMath.zero, left - distance);
    top = max(AppMath.zero, top - distance);
    right = min(width - AppMath.one, right + distance);
    bottom = min(height - AppMath.one, bottom + distance);
  }
}
