import 'dart:ui' as ui;

import 'package:fpaint/helpers/image_helper.dart';

/// The four quarters of [createQuartersPicture], opaque and far apart.
const ui.Color quarterTopLeft = ui.Color(0xFFD02020);
const ui.Color quarterTopRight = ui.Color(0xFF20A040);
const ui.Color quarterBottomLeft = ui.Color(0xFF2040C0);
const ui.Color quarterBottomRight = ui.Color(0xFFF0E0A0);

/// A [size]d picture with a plain color in each quarter.
Future<ui.Image> createQuartersPicture(ui.Size size) {
  final ui.Size quarter = size / 2;
  return renderCanvasImage(
    width: size.width.round(),
    height: size.height.round(),
    draw: (ui.Canvas canvas) {
      for (final (ui.Offset corner, ui.Color color) in <(ui.Offset, ui.Color)>[
        (ui.Offset.zero, quarterTopLeft),
        (ui.Offset(quarter.width, 0), quarterTopRight),
        (ui.Offset(0, quarter.height), quarterBottomLeft),
        (ui.Offset(quarter.width, quarter.height), quarterBottomRight),
      ]) {
        canvas.drawRect(corner & quarter, ui.Paint()..color = color);
      }
    },
  );
}
