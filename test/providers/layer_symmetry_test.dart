import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/layer_provider.dart';
import 'package:fpaint/providers/layer_provider_storage_export.dart';

const int _width = 40;
const Size _size = Size(40, 20);

LayerProvider _layer() => LayerProvider(name: 'L', size: _size, onThumbnailChanged: () {});

/// A short horizontal pencil stroke near the left edge, mirrored across the
/// canvas's vertical midline.
StrokeAction _mirroredStroke({ActionType type = ActionType.pencil}) {
  return StrokeAction(
    action: type,
    positions: <Offset>[const Offset(4, 10), const Offset(8, 10)],
    brush: MyBrush(color: AppColors.black, size: 2),
    fillColor: AppColors.black,
    symmetry: StrokeSymmetry.around(mode: SymmetryMode.vertical, center: const Offset(20, 10), angle: 0),
  );
}

Future<Uint8List> _renderBytes(LayerProvider layer, {Size size = _size}) async {
  final ui.Image image = layer.toImageForStorage(size);
  final Uint8List? pixels = await extractImagePixels(image, format: ui.ImageByteFormat.rawStraightRgba);
  image.dispose();
  return pixels!;
}

int _alphaAt(Uint8List rgba, int x, int y, {int width = _width}) =>
    rgba[((y * width) + x) * AppMath.bytesPerPixel + AppMath.rgbChannelAlpha];

void main() {
  test('a symmetric stroke is drawn on both sides of the axis', () async {
    final LayerProvider layer = _layer()..actionStack.add(_mirroredStroke());
    final Uint8List pixels = await _renderBytes(layer);
    expect(_alphaAt(pixels, 6, 10), greaterThan(0), reason: 'original');
    expect(_alphaAt(pixels, 33, 10), greaterThan(0), reason: 'mirror');
    expect(_alphaAt(pixels, 20, 10), 0, reason: 'nothing between them');
  });

  test('every stroke kind mirrors, a brush included', () async {
    for (final ActionType type in <ActionType>[ActionType.brush, ActionType.line, ActionType.rectangle]) {
      final LayerProvider layer = _layer()..actionStack.add(_mirroredStroke(type: type));
      final Uint8List pixels = await _renderBytes(layer);
      expect(_alphaAt(pixels, 33, 10), greaterThan(0), reason: '$type mirror');
    }
  });

  test('export bounds cover the mirrored copy', () {
    final LayerProvider layer = _layer()..actionStack.add(_mirroredStroke());
    final Rect bounds = layer.estimateContentBoundsForStorage();
    expect(bounds.left, lessThanOrEqualTo(4));
    expect(bounds.right, greaterThanOrEqualTo(36));
  });

  test('moving the layer content moves the mirror with it', () async {
    final LayerProvider layer = _layer()..actionStack.add(_mirroredStroke());
    layer.offset(const Offset(0, -6));
    final Uint8List pixels = await _renderBytes(layer);
    expect(_alphaAt(pixels, 33, 4), greaterThan(0));
    expect(_alphaAt(pixels, 33, 10), 0);
  });

  test('scaling the layer content scales the mirror with it', () async {
    final LayerProvider layer = LayerProvider(name: 'L', size: const Size(80, 40), onThumbnailChanged: () {})
      ..actionStack.add(_mirroredStroke());
    layer.scale(2);
    final Uint8List pixels = await _renderBytes(layer, size: const Size(80, 40));
    expect(_alphaAt(pixels, 66, 20, width: 80), greaterThan(0));
  });

  test('flipping the canvas keeps the copies mirrored around the flipped axis', () async {
    final LayerProvider layer = _layer()
      ..actionStack.add(
        StrokeAction(
          action: ActionType.pencil,
          positions: const <Offset>[Offset(4, 4), Offset(8, 4)],
          brush: MyBrush(color: AppColors.black, size: 2),
          symmetry: StrokeSymmetry.around(mode: SymmetryMode.horizontal, center: const Offset(20, 10), angle: 0),
        ),
      );
    await layer.flipHorizontal(_size);
    final Uint8List pixels = await _renderBytes(layer);
    expect(_alphaAt(pixels, 33, 4), greaterThan(0), reason: 'original, flipped');
    expect(_alphaAt(pixels, 33, 16), greaterThan(0), reason: 'mirror, flipped');
    expect(_alphaAt(pixels, 6, 16), 0, reason: 'nothing left where the mirror was');
  });

  test('copyWith keeps the symmetry', () {
    final StrokeAction stroke = _mirroredStroke();
    final UserActionDrawing copy = stroke.copyWith(positions: const <Offset>[Offset.zero]);
    expect((copy as StrokeAction).symmetry, same(stroke.symmetry));
  });
}
