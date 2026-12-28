import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/fill_service.dart';
import 'package:fpaint/providers/flood_fill.dart';

const int _opaque = 255;
const int _tolerance = 0;
const double _pixelCenter = 0.5;

/// Wide enough that a comb of one-pixel teeth overflows both the initial span
/// stack ([AppFloodFill.initialSpanStackCapacity]) and run buffer.
const int _combWidth = 4096;
const int _combHeight = 6;

/// A black-and-white raster: [isWall] pixels are black, the rest white.
Uint8List _raster(int width, int height, bool Function(int x, int y) isWall) {
  final Uint8List pixels = Uint8List(width * height * AppMath.bytesPerPixel)
    ..fillRange(0, width * height * AppMath.bytesPerPixel, _opaque);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      if (isWall(x, y)) {
        final int offset = (y * width + x) * AppMath.bytesPerPixel;
        pixels.fillRange(offset, offset + AppMath.bytesPerPixel - 1, 0);
      }
    }
  }
  return pixels;
}

/// Expects [region] to hold exactly the open pixels of the raster.
void _expectCoversOpenPixels(Region region, int width, int height, bool Function(int x, int y) isWall, {int step = 1}) {
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x += step) {
      final Offset point = Offset(x + _pixelCenter, y + _pixelCenter) - region.offset;
      expect(region.path.contains(point), !isWall(x, y), reason: 'pixel ($x, $y)');
    }
  }
}

void main() {
  test('a spiral corridor is filled along its whole length and nowhere else', () async {
    // Two one-pixel corridors joined at alternating ends, so rows hold several
    // runs that are found out of left-to-right order.
    const List<String> maze = <String>[
      '.........',
      '#######..',
      '.....#..#',
      '.###.#.##',
      '.#...#..#',
      '.####.#..',
      '.........',
    ];
    bool isWall(int x, int y) => maze[y][x] == '#';
    final int width = maze.first.length;

    for (final Offset seed in <Offset>[Offset.zero, const Offset(8, 6), const Offset(4, 2)]) {
      final Region region = await extractRegionByColorEdgeAndOffsetFromPixels(
        pixels: _raster(width, maze.length, isWall),
        width: width,
        height: maze.length,
        x: seed.dx.toInt(),
        y: seed.dy.toInt(),
        tolerance: _tolerance,
      );
      _expectCoversOpenPixels(region, width, maze.length, isWall);
    }
  });

  test('a region with thousands of separate runs outgrows the initial buffers intact', () async {
    // A comb: the top row is open and every other column hangs below it.
    bool isWall(int x, int y) => y > 0 && x.isOdd;

    final Region region = await extractRegionByColorEdgeAndOffsetFromPixels(
      pixels: _raster(_combWidth, _combHeight, isWall),
      width: _combWidth,
      height: _combHeight,
      x: 0,
      y: 0,
      tolerance: _tolerance,
    );

    expect(region.offset, Offset.zero);
    // An odd step, so both teeth and gaps are sampled along the full width.
    _expectCoversOpenPixels(region, _combWidth, _combHeight, isWall, step: 501);
  });

  test('a seed outside the raster fills nothing', () async {
    final Region region = await extractRegionByColorEdgeAndOffsetFromPixels(
      pixels: _raster(2, 2, (int _, int _) => false),
      width: 2,
      height: 2,
      x: 2,
      y: 0,
      tolerance: _tolerance,
    );
    expect(region.path.getBounds().isEmpty, isTrue);
  });

  test('a fill sampled from a reduced raster comes back in canvas coordinates', () async {
    const double rasterScale = 0.5;
    const int side = 8;
    const int wallColumn = 4;
    final FillRegion region = await FillService().getRegionPathFromImage(
      image: await _blankImage(),
      imageData: FillImageData(
        pixels: _raster(side, side, (int x, int _) => x < wallColumn),
        width: side,
        height: side,
        canvasScaleX: rasterScale,
        canvasScaleY: rasterScale,
      ),
      position: const Offset(12, 6),
      tolerance: _tolerance,
    );

    expect(region.path.getBounds().shift(region.offset), const Rect.fromLTRB(8, 0, 16, 16));
  });
}

Future<Image> _blankImage() {
  final PictureRecorder recorder = PictureRecorder();
  Canvas(recorder);
  return recorder.endRecording().toImage(1, 1);
}
