import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/models/reference_window_model.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/picture_test_helpers.dart';

const Size _pictureSize = Size(200, 100);

/// Twice as wide as the picture's shape needs, so it has a gap on each side.
const Size _viewport = Size(400, 100);
const Rect _area = Rect.fromLTWH(50, 20, 800, 600);
const Size _minimumSize = Size(120, 90);
const double _titleBarHeight = 30;
const double _sideTolerance = 0.001;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ReferenceWindowModel model;

  setUp(() async {
    model = ReferenceWindowModel();
    await model.show(await createQuartersPicture(_pictureSize));
  });

  tearDown(() => model.dispose());

  Rect frame([Rect area = _area]) => model.frameIn(area, minimumSize: _minimumSize, titleBarHeight: _titleBarHeight);

  group('opening', () {
    test('there is nothing to open until a picture is chosen', () {
      final ReferenceWindowModel empty = ReferenceWindowModel()..open();
      expect(empty.isOpen, isFalse);
      expect(empty.pictureRect(_viewport).isEmpty, isTrue);
      expect(empty.colorAt(_viewport.center(Offset.zero), _viewport), isNull);
      // Moving nothing does nothing.
      empty
        ..zoomBy(2, Offset.zero, _viewport)
        ..panBy(const Offset(5, 5), _viewport);
      expect(empty.isZoomed, isFalse);
      empty.dispose();
    });

    test('closing keeps the picture for the next time', () {
      expect(model.isOpen, isTrue);
      model.close();
      expect(model.isOpen, isFalse);
      expect(model.picture, isNotNull);
      model.open();
      expect(model.isOpen, isTrue);
    });

    test('a large picture is kept smaller, and the original is let go', () async {
      final ui.Image large = await renderCanvasImage(
        width: AppReferenceWindow.pictureMaxSide * 2,
        height: 10,
        draw: (ui.Canvas canvas) => canvas.drawColor(quarterTopLeft, ui.BlendMode.src),
      );
      final ui.Image before = model.picture!;
      await model.show(large);

      expect(large.debugDisposed, isTrue);
      expect(before.debugDisposed, isTrue);
      expect(model.picture!.width, AppReferenceWindow.pictureMaxSide);
    });

    test('a picture that arrives after the editor closed is let go', () async {
      final ReferenceWindowModel closing = ReferenceWindowModel();
      final Future<void> showing = closing.show(await createQuartersPicture(_pictureSize));
      closing.dispose();
      await showing;
      expect(closing.picture, isNull);
    });
  });

  group('frame', () {
    test('opens in the top right corner, in the shape of the picture', () {
      expect(frame().topRight, _area.topRight);
      expect(frame().width, AppReferenceWindow.defaultWidth);
      expect(frame().height, _titleBarHeight + AppReferenceWindow.defaultWidth / _pictureSize.aspectRatio);
    });

    test('opens without gaps beside the picture in a narrow view', () {
      const Rect narrow = Rect.fromLTWH(0, 0, 150, 600);
      expect(frame(narrow).size, Size(120, _titleBarHeight + 120 / _pictureSize.aspectRatio));
    });

    test('goes where it is put, but never out of view', () {
      const Rect wanted = Rect.fromLTWH(100, 100, 200, 150);
      model.setFrame(wanted);
      expect(frame(), wanted);

      model.setFrame(wanted.shift(const Offset(5000, -5000)));
      expect(frame(), Rect.fromLTWH(_area.right - 200, _area.top, 200, 150));
    });

    test('is never smaller than its controls nor larger than the view', () {
      model.setFrame(_area.topLeft & const Size(1, 1));
      expect(frame().size, _minimumSize);

      model.setFrame(_area.topLeft & const Size(5000, 5000));
      expect(frame(), _area);

      const Rect tiny = Rect.fromLTWH(0, 0, 100, 60);
      expect(frame(tiny), tiny);
    });

    test('is back where it was put once there is room again', () {
      const Rect wanted = Rect.fromLTWH(600, 400, 200, 150);
      model.setFrame(wanted);
      expect(frame(const Rect.fromLTWH(0, 0, 300, 300)).right, 300);
      expect(frame(), wanted);
    });
  });

  group('picture', () {
    test('is whole and in the middle at first', () {
      expect(model.isZoomed, isFalse);
      expect(model.pictureRect(_viewport), const Rect.fromLTWH(100, 0, 200, 100));
    });

    test('gives the color under a point, and none beside it', () {
      expect(model.colorAt(const Offset(110, 10), _viewport), isColorNear(quarterTopLeft));
      expect(model.colorAt(const Offset(299, 10), _viewport), isColorNear(quarterTopRight));
      expect(model.colorAt(const Offset(110, 99), _viewport), isColorNear(quarterBottomLeft));
      expect(model.colorAt(const Offset(299, 99), _viewport), isColorNear(quarterBottomRight));
      expect(model.colorAt(const Offset(50, 50), _viewport), isNull);
    });

    test('gives no color where it is transparent', () async {
      await model.show(await renderCanvasImage(width: 4, height: 1, draw: (ui.Canvas _) {}));
      expect(model.colorAt(_viewport.center(Offset.zero), _viewport), isNull);
    });

    test('zooms around the pointer', () {
      const Size square = Size(200, 200);
      const Offset focus = Offset(60, 80);
      final Color before = model.colorAt(focus, square)!;
      final Rect shown = model.pictureRect(square);
      final double fraction = (focus.dx - shown.left) / shown.width;

      model.zoomBy(4, focus, square);

      expect(model.isZoomed, isTrue);
      final Rect zoomed = model.pictureRect(square);
      expect((focus.dx - zoomed.left) / zoomed.width, closeTo(fraction, _sideTolerance));
      expect(model.colorAt(focus, square), before);
    });

    test('zooms no closer than the limit, and out to the whole picture', () {
      final Offset middle = _viewport.center(Offset.zero);
      model.zoomBy(1000, middle, _viewport);
      expect(model.pictureRect(_viewport).width, closeTo(200 * AppReferenceWindow.maxZoom, _sideTolerance));
      model.zoomBy(0.0001, middle, _viewport);
      expect(model.isZoomed, isFalse);
      expect(model.pictureRect(_viewport), const Rect.fromLTWH(100, 0, 200, 100));
    });

    test('moves up to its edges, and only when zoomed', () {
      model.panBy(const Offset(40, 40), _viewport);
      expect(model.pictureRect(_viewport), const Rect.fromLTWH(100, 0, 200, 100));

      model.zoomBy(4, _viewport.center(Offset.zero), _viewport);
      model.panBy(const Offset(10, 0), _viewport);
      expect(model.pictureRect(_viewport).left, closeTo(-190, _sideTolerance));
      model.panBy(const Offset(5000, 5000), _viewport);
      expect(model.pictureRect(_viewport).left, closeTo(0, _sideTolerance));
      expect(model.pictureRect(_viewport).top, closeTo(0, _sideTolerance));

      model.fit();
      expect(model.isZoomed, isFalse);
    });

    test('another picture is shown whole', () async {
      model.zoomBy(4, Offset.zero, _viewport);
      await model.show(await createQuartersPicture(_pictureSize));
      expect(model.isZoomed, isFalse);
    });
  });
}
