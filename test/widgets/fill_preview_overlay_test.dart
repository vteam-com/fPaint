import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/fill_preview_overlay.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

const Size _canvasSize = Size(100, 100);
const Rect _paintedHalf = Rect.fromLTWH(0, 0, 50, 100);
const Rect _wholeCanvas = Rect.fromLTWH(0, 0, 100, 100);
const Offset _painted = Offset(25, 50);
const Offset _unpainted = Offset(75, 50);
const Color _paint = Color(0xFF2266AA);
const Color _fill = Color(0xFFCC3311);
const Color _nothing = Color(0x00000000);
const Key _boundaryKey = Key('fill-preview-boundary');

void main() {
  late AppProvider app;
  late LayerProvider layer;

  setUp(() async {
    app = AppProvider(preferences: await createTestPreferences());
    app.layers.size = _canvasSize;
    layer = app.layers.addTop(name: 'Shape');
    app.layers.selectedLayerIndex = 0;
    fillLayerRect(layer, _paintedHalf, _paint);
  });

  /// Pumps the preview of a whole-canvas fill and reads the overlay's colors at
  /// [_painted] and [_unpainted].
  Future<(Color, Color)> previewColors(WidgetTester tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: _boundaryKey,
            child: SizedBox.fromSize(
              size: _canvasSize,
              child: FillPreviewOverlay(
                action: rectFill(_wholeCanvas, _fill),
                viewport: ViewportTransform.identity(),
                masks: app.paintMasks,
              ),
            ),
          ),
        ),
      ),
    );
    final RenderRepaintBoundary boundary = tester.renderObject(find.byKey(_boundaryKey));
    final (Color, Color) colors = (await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage();
      final List<int> pixels = await pixelsOf(image);
      Color colorAt(Offset point) {
        final int index = (point.dy.toInt() * _canvasSize.width.toInt() + point.dx.toInt()) * 4;
        return Color.fromARGB(pixels[index + 3], pixels[index], pixels[index + 1], pixels[index + 2]);
      }

      return (colorAt(_painted), colorAt(_unpainted));
    }))!;
    cancelThumbnailRebuilds(app.layers);
    return colors;
  }

  testWidgets('covers the whole region on an ordinary layer', (WidgetTester tester) async {
    final (Color painted, Color unpainted) = await previewColors(tester);
    expect(painted, isColorNear(_fill));
    expect(unpainted, isColorNear(_fill));
  });

  testWidgets('stays within the pixels of a layer with locked transparency', (WidgetTester tester) async {
    layer.preserveAlpha = true;

    final (Color painted, Color unpainted) = await previewColors(tester);
    expect(painted, isColorNear(_fill));
    expect(unpainted, isColorNear(_nothing));
  });

  testWidgets('stays within the layer below on a clipped layer', (WidgetTester tester) async {
    app.layers.addTop(name: 'Shade').isClippedToBelow = true;
    app.layers.selectedLayerIndex = 0;

    final (Color painted, Color unpainted) = await previewColors(tester);
    expect(painted, isColorNear(_fill));
    expect(unpainted, isColorNear(_nothing));
  });
}
