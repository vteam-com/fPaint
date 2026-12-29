import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/layers_provider.dart';

/// Per-channel slack for rounding between render paths.
const int pixelChannelTolerance = 3;

const int _saveCount = 2;
const Size _translucentCanvasSize = Size(8, 6);
const String _translucentLayerName = 'Translucent';
const Color _translucentLayerColor = Color(0xFFFF0000);
const double _translucentOpacity = 0.5;
const double _opacityTolerance = 0.01;

/// Fills [rect] of [layer] with [color], as the paint bucket does.
void fillLayerRect(LayerProvider layer, Rect rect, Color color) => layer.appendDrawingAction(rectFill(rect, color));

/// A paint-bucket fill of [rect] with [color].
RegionAction rectFill(Rect rect, Color color) => RegionAction(
  positions: <Offset>[rect.topLeft, rect.bottomRight],
  fillColor: color,
  path: ui.Path()..addRect(rect),
);

/// The straight-RGBA pixels of [image], which it disposes.
Future<Uint8List> pixelsOf(ui.Image image) async {
  final Uint8List? bytes = await extractImagePixels(image, format: ui.ImageByteFormat.rawStraightRgba);
  image.dispose();
  return bytes!;
}

/// The color of [layers]' composite at [point], as the eyedropper reads it.
Future<Color> compositeColorAt(LayersProvider layers, Offset point) async => (await layers.getColorAtOffset(point))!;

/// The color [layer] alone holds at [point].
Future<Color> layerColorAt(LayersProvider layers, LayerProvider layer, Offset point) async {
  final Uint8List pixels = await pixelsOf(
    await layers.captureLayerRegion(layers.getLayerIndex(layer), point & const Size(1, 1)),
  );
  return Color.fromARGB(pixels[3], pixels[0], pixels[1], pixels[2]);
}

/// Matches a color within [pixelChannelTolerance] of [expected] per channel.
Matcher isColorNear(Color expected) => predicate<Color>(
  (Color actual) => <double>[
    actual.r - expected.r,
    actual.g - expected.g,
    actual.b - expected.b,
    actual.a - expected.a,
  ].every((double difference) => difference.abs() * 255 <= pixelChannelTolerance),
  'is near $expected',
);

/// Checks that a translucent layer over a white background keeps its look
/// through [_saveCount] saves, each written by [save] and opened by [open].
///
/// A layered file stores the opacity beside the pixels, so a writer that also
/// bakes it into them fades the layer further on every save.
Future<void> expectTranslucentLayerSurvivesSaving({
  required Future<Uint8List> Function(LayersProvider layers) save,
  required Future<void> Function(LayersProvider layers, Uint8List bytes) open,
}) async {
  LayersProvider document = LayersProvider()
    ..clear()
    ..size = _translucentCanvasSize
    ..addWhiteBackgroundLayer();
  final LayerProvider layer = document.addTop(name: _translucentLayerName)..opacity = _translucentOpacity;
  fillLayerRect(layer, Offset.zero & _translucentCanvasSize, _translucentLayerColor);

  for (int i = 0; i < _saveCount; i++) {
    final LayersProvider reopened = LayersProvider();
    await open(reopened, await save(document));
    cancelThumbnailRebuilds(document);
    document = reopened;

    expect(document.list.first.opacity, closeTo(_translucentOpacity, _opacityTolerance));
    expect(
      await compositeColorAt(document, Offset.zero),
      isColorNear(
        Color.alphaBlend(_translucentLayerColor.withValues(alpha: _translucentOpacity), const Color(0xFFFFFFFF)),
      ),
    );
  }
  cancelThumbnailRebuilds(document);
}

/// Cancels the thumbnail rebuilds the edits of [layers] scheduled.
void cancelThumbnailRebuilds(LayersProvider layers) {
  for (final LayerProvider layer in layers.list) {
    layer.cancelPendingThumbnailRebuild();
  }
}
