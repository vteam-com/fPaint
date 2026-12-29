import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/fill_region_options.dart';
import 'package:fpaint/providers/fill_service.dart';
import 'package:fpaint/providers/flood_fill.dart';

/// Pictures the fill is run on: `.` paper, `#` ink, `+` the soft edge of a line,
/// `r` a flat red. In the expected result, `o` is what the fill takes.
const Map<String, Color> _colors = <String, Color>{
  '.': Color(0xFFFFFFFF),
  '#': Color(0xFF000000),
  '+': Color(0xFF808080),
  'r': Color(0xFFFF0000),
};
const Map<String, Color> _colorsOnTransparent = <String, Color>{
  '.': Color(0x00000000),
  '#': Color(0xFF000000),
  '+': Color(0x80000000),
  'r': Color(0xFFFF0000),
};
const String _filled = 'o';
const double _pixelCenter = 0.5;
const int _tolerance = 10;

Uint8List _raster(List<String> picture, Map<String, Color> colors) {
  final BytesBuilder bytes = BytesBuilder();
  for (final String row in picture) {
    for (final String pixel in row.split('')) {
      final int argb = colors[pixel]!.toARGB32();
      bytes.add(<int>[argb >> 16 & 0xFF, argb >> 8 & 0xFF, argb & 0xFF, argb >> 24]);
    }
  }
  return bytes.toBytes();
}

/// Fills [picture] from [seed] and draws the pixels it took over it as `o`.
Future<List<String>> _fill(
  List<String> picture, {
  required (int, int) seed,
  int closeGap = 0,
  int expand = 0,
  Map<String, Color> colors = _colors,
}) async {
  final Region region = await extractRegionByColorEdgeAndOffsetFromPixels(
    pixels: _raster(picture, colors),
    width: picture.first.length,
    height: picture.length,
    x: seed.$1,
    y: seed.$2,
    tolerance: _tolerance,
    closeGap: closeGap,
    expand: expand,
  );
  return <String>[
    for (int y = 0; y < picture.length; y++)
      <String>[
        for (int x = 0; x < picture[y].length; x++)
          region.path.contains(Offset(x + _pixelCenter, y + _pixelCenter) - region.offset) ? _filled : picture[y][x],
      ].join(),
  ];
}

void main() {
  group('closing gaps', () {
    const List<String> openBox = <String>[
      '...............',
      '.#########.....',
      '.#.......#.....',
      '.#.......#.....',
      '.#.............',
      '.#.............',
      '.#.......#.....',
      '.#.......#.....',
      '.#########.....',
      '...............',
    ];

    test('leaks through a gap when it is off', () async {
      final List<String> result = await _fill(openBox, seed: (5, 4));
      expect(result.first, 'o' * openBox.first.length);
    });

    test('stays inside a shape with a gap, corners included', () async {
      expect(await _fill(openBox, seed: (5, 4), closeGap: 2), <String>[
        '...............',
        '.#########.....',
        '.#ooooooo#.....',
        '.#ooooooo#.....',
        '.#oooooooo.....',
        '.#oooooooo.....',
        '.#ooooooo#.....',
        '.#ooooooo#.....',
        '.#########.....',
        '...............',
      ]);
    });

    test('a corner of the shape is as good a place to tap as its middle', () async {
      final List<String> fromMiddle = await _fill(openBox, seed: (5, 4), closeGap: 2);
      expect(await _fill(openBox, seed: (2, 2), closeGap: 2), fromMiddle);
      expect(await _fill(openBox, seed: (8, 7), closeGap: 2), fromMiddle);
    });

    test('keeps out of the shape when the outside is filled', () async {
      final List<String> result = await _fill(openBox, seed: (13, 4), closeGap: 2);
      expect(result[4].substring(0, 9), 'o#.......', reason: 'Only the margin beside the shape is outside it');
      expect(result.first, 'o' * openBox.first.length);
    });

    test('a gap wider than the setting stays open', () async {
      const List<String> wideOpen = <String>[
        '.............',
        '.#######.....',
        '.#...........',
        '.#...........',
        '.#...........',
        '.#...........',
        '.#...........',
        '.#######.....',
        '.............',
      ];
      expect((await _fill(wideOpen, seed: (4, 4), closeGap: 2)).first, 'ooooooooooooo');
    });

    test('a gap between a line and the edge of the canvas closes too', () async {
      const List<String> shortLine = <String>[
        '.......#.......',
        '.......#.......',
        '.......#.......',
        '.......#.......',
        '.......#.......',
        '.......#.......',
        '...............',
        '...............',
      ];
      final List<String> result = await _fill(shortLine, seed: (2, 3), closeGap: 2);
      for (final String row in result) {
        expect(row.substring(9), '......');
        expect(row.substring(0, 6), 'oooooo');
      }
    });

    test('an area narrower than the setting still fills', () async {
      const List<String> strip = <String>[
        '..............',
        '##############',
        '..............',
        '..............',
        '..............',
        '##############',
        '..............',
      ];
      final List<String> result = await _fill(strip, seed: (6, 3), closeGap: AppFloodFill.closeGapMax);
      expect(result.sublist(2, 5), everyElement('oooooooooooooo'));
      expect(result.first, strip.first);
    });

    test('a shape that only gets thinner on its way fills to the end', () async {
      const List<String> bottle = <String>[
        '###################',
        '#.......###.......#',
        '#.................#',
        '#.................#',
        '#.................#',
        '#.................#',
        '#.................#',
        '#.......###.......#',
        '###################',
      ];
      final List<String> result = await _fill(bottle, seed: (3, 4), closeGap: 10);
      expect(result.join(), isNot(contains('.')));
    });

    test('blank paper fills to its edges', () async {
      const List<String> paper = <String>['......', '......', '......', '......'];
      expect(await _fill(paper, seed: (0, 0), closeGap: 2), everyElement('oooooo'));
    });
  });

  group('expanding', () {
    test('covers the soft edge of a line and stops at its core', () async {
      const List<String> line = <String>['......+#+......'];
      expect(await _fill(line, seed: (1, 0)), <String>['oooooo+#+......']);
      expect(await _fill(line, seed: (1, 0), expand: 1), <String>['ooooooo#+......']);
      expect(await _fill(line, seed: (1, 0), expand: 2), <String>['oooooooo+......']);
      expect(await _fill(line, seed: (1, 0), expand: AppFloodFill.expandMax), <String>['oooooooo+......']);
    });

    test('works the same for ink on a transparent layer', () async {
      const List<String> line = <String>['......+#+......'];
      expect(
        await _fill(line, seed: (1, 0), expand: AppFloodFill.expandMax, colors: _colorsOnTransparent),
        <String>['oooooooo+......'],
      );
    });

    test('never crosses a line into the color on the other side', () async {
      const List<String> beside = <String>['.....+#rrrrr'];
      expect(await _fill(beside, seed: (1, 0), expand: 5), <String>['ooooooorrrrr']);
    });

    test('grows the set distance into a flat color, with rounded corners', () async {
      const List<String> square = <String>[
        'rrrrrrrrr',
        'rrrrrrrrr',
        'rrrrrrrrr',
        'rrr...rrr',
        'rrr...rrr',
        'rrr...rrr',
        'rrrrrrrrr',
        'rrrrrrrrr',
        'rrrrrrrrr',
      ];
      expect(await _fill(square, seed: (4, 4), expand: 2), <String>[
        'rrrrrrrrr',
        'rrooooorr',
        'rooooooor',
        'rooooooor',
        'rooooooor',
        'rooooooor',
        'rooooooor',
        'rrooooorr',
        'rrrrrrrrr',
      ]);
    });

    test('does not reach through a gap it was told to close', () async {
      const List<String> gap = <String>[
        '......#......',
        '......#......',
        '......#......',
        '.............',
        '......#......',
        '......#......',
        '......#......',
      ];
      final List<String> result = await _fill(gap, seed: (2, 3), closeGap: 2, expand: 6);
      for (final String row in result) {
        expect(row.substring(7), '......');
      }
      expect(result.first, 'ooooooo......');
    });
  });

  test('distances are in canvas pixels, whatever the size of the raster', () async {
    const List<String> line = <String>['....+##+....'];
    final FillRegion region = await FillService().getRegionPathFromImage(
      imageData: FillImageData(
        pixels: _raster(line, _colors),
        width: line.first.length,
        height: line.length,
        canvasScaleX: 0.5,
        canvasScaleY: 0.5,
      ),
      position: const Offset(2, 1),
      tolerance: _tolerance,
      options: const FillRegionOptions(expand: 4),
    );
    expect(region.path.getBounds().shift(region.offset), const Rect.fromLTRB(0, 0, 12, 2));
  });
}
