import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/text_object.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/layer_provider.dart';

const int _canvasWidth = 64;
const int _canvasHeight = 48;
const Size _canvasSize = Size(64, 48);
const double _displayScale = 0.5;
const double _patchSide = 20;

LayerProvider _layer({
  Size size = _canvasSize,
  void Function() onThumbnailChanged = _noop,
}) => LayerProvider(name: 'L', size: size, onThumbnailChanged: onThumbnailChanged);

void _noop() {}

/// Longest real-time wait for a thumbnail render, in [_thumbnailPollStep]s.
const int _thumbnailPollCount = 25;
const Duration _thumbnailPollStep = Duration(milliseconds: 4);

/// Runs the thumbnail debounce out on the fake clock, then gives a rebuild it
/// may have started real time to render, returning early once [until] holds.
Future<void> _passThumbnailDebounce(WidgetTester tester, {required bool Function() until}) async {
  await tester.pump(AppDefaults.thumbnailDebounceDuration);
  for (int poll = 0; poll < _thumbnailPollCount && !until(); poll++) {
    await tester.runAsync(() => Future<void>.delayed(_thumbnailPollStep));
    await tester.pump();
  }
}

Future<ui.Image> _solid(
  Color color, {
  int width = _canvasWidth,
  int height = _canvasHeight,
}) => renderCanvasImage(
  width: width,
  height: height,
  draw: (ui.Canvas canvas) =>
      canvas.drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), Paint()..color = color),
);

UserActionDrawing _imageAction(ui.Image image) => ImageAction(
  positions: <Offset>[Offset.zero, Offset(image.width.toDouble(), image.height.toDouble())],
  image: image,
);

UserActionDrawing _textAction() => TextAction(
  positions: const <Offset>[Offset(4, 4)],
  textObject: TextObject(
    text: 'fPaint',
    position: const Offset(4, 4),
    color: const Color(0xFF012B08),
    size: 12,
  ),
);

/// Renders [layer] for display at [scale] into a throwaway target and returns
/// how many times a cache rebuild was requested during the paint.
Future<int> _renderForDisplay(LayerProvider layer, double scale) async {
  int rebuilds = 0;
  final ui.Image out = await renderCanvasImage(
    width: _canvasWidth,
    height: _canvasHeight,
    draw: (ui.Canvas canvas) => layer.renderLayerForViewportDisplay(
      canvas,
      scale,
      () => rebuilds++,
      viewportBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
      viewport: ViewportTransform.identity(),
      visibleCanvasBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
      filterQuality: FilterQuality.medium,
    ),
  );
  out.dispose();
  return rebuilds;
}

/// Alpha of a fully opaque channel byte.
const int _fullyOpaqueAlpha = 255;

/// Renders [layer] for display at [scale] and returns the minimum alpha byte
/// across all pixels — used to detect a transparent seam.
Future<int> _minDisplayAlpha(LayerProvider layer, double scale) async {
  final ui.Image out = await renderCanvasImage(
    width: _canvasWidth,
    height: _canvasHeight,
    draw: (ui.Canvas canvas) => layer.renderLayerForViewportDisplay(
      canvas,
      scale,
      () {},
      viewportBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
      viewport: ViewportTransform.identity(),
      visibleCanvasBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
      filterQuality: FilterQuality.medium,
    ),
  );
  final ByteData? bytes = await out.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  out.dispose();
  int minAlpha = _fullyOpaqueAlpha;
  for (int i = 3; i < bytes!.lengthInBytes; i += 4) {
    final int alpha = bytes.getUint8(i);
    if (alpha < minAlpha) {
      minAlpha = alpha;
    }
  }
  return minAlpha;
}

/// Layer opacity used by the translucent-layer tests.
const double _halfOpacity = 0.5;

/// Expected alpha byte of an opaque pixel composited at [_halfOpacity].
const int _halfAlpha = 127;

/// Rounding slack for the alpha comparisons.
const int _alphaTolerance = 1;

/// Renders [layer] through the full-resolution viewport path (no display
/// cache) and returns the minimum alpha byte.
Future<int> _minViewportAlpha(LayerProvider layer) async {
  final ui.Image out = await renderCanvasImage(
    width: _canvasWidth,
    height: _canvasHeight,
    draw: (ui.Canvas canvas) => layer.renderLayerInViewport(
      canvas,
      viewportBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
      viewport: ViewportTransform.identity(),
      visibleCanvasBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
    ),
  );
  final ByteData? bytes = await out.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  out.dispose();
  int minAlpha = _fullyOpaqueAlpha;
  for (int i = 3; i < bytes!.lengthInBytes; i += 4) {
    minAlpha = minAlpha < bytes.getUint8(i) ? minAlpha : bytes.getUint8(i);
  }
  return minAlpha;
}

/// Folds an opaque patch covering [patchBounds] into a fully opaque layer's
/// display cache (built at [scale]) and returns the minimum alpha of the
/// re-rendered display. A fully opaque layer + opaque patch must stay opaque
/// everywhere; any value below [_fullyOpaqueAlpha] is a transparent seam.
Future<int> _foldedPatchMinDisplayAlpha(Rect patchBounds, double scale) async {
  final LayerProvider layer = _layer();
  layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00AA00))));
  await layer.buildDisplayCache(scale);
  final ui.Image patch = await _solid(
    const Color(0xFFFF0000),
    width: patchBounds.width.toInt(),
    height: patchBounds.height.toInt(),
  );
  await layer.updateDisplayCacheWithPatch(patchImage: patch, patchBounds: patchBounds);
  patch.dispose();
  return _minDisplayAlpha(layer, scale);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LayerDisplayCache', () {
    test('a translucent layer is served from its display cache with opacity applied once', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
      layer.opacity = _halfOpacity;
      await layer.buildDisplayCache(_displayScale);

      expect(await _renderForDisplay(layer, _displayScale), 0);
      expect(await _minDisplayAlpha(layer, _displayScale), closeTo(_halfAlpha, _alphaTolerance));
    });

    test('the full-res cache holds raw content so opacity is not applied twice', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
      layer.opacity = _halfOpacity;
      final int uncachedAlpha = await _minViewportAlpha(layer);

      await layer.updateThumbnail();

      expect(layer.cachedImage, isNotNull);
      expect(await _minViewportAlpha(layer), uncachedAlpha);
    });

    test('a build that races an edit is discarded instead of pinning stale pixels', () async {
      // A file load paints the empty layer (starting a build), then appends its
      // image before that build lands. The stale empty projection must not win.
      final LayerProvider layer = _layer();
      final ui.Image decoded = await _solid(const Color(0xFF00FF00));
      final Future<bool> build = layer.buildDisplayCache(_displayScale);
      layer.addImage(imageToAdd: decoded);

      expect(await build, isTrue);
      expect(await _minDisplayAlpha(layer, _displayScale), _fullyOpaqueAlpha);
    });

    test('changing opacity keeps the display cache', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
      await layer.buildDisplayCache(_displayScale);

      layer.opacity = _halfOpacity;

      expect(layer.hasDisplayCache, isTrue);
      expect(await _minDisplayAlpha(layer, _displayScale), closeTo(_halfAlpha, _alphaTolerance));
    });

    test('a sufficient display cache is drawn without requesting a rebuild', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));

      await layer.buildDisplayCache(_displayScale);

      expect(await _renderForDisplay(layer, _displayScale), 0);
    });

    test('a cache build reports whether it produced a new projection', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));

      final Future<bool> firstBuild = layer.buildDisplayCache(_displayScale);
      expect(await layer.buildDisplayCache(_displayScale), isFalse);
      expect(await firstBuild, isTrue);
      expect(await layer.buildDisplayCache(_displayScale), isFalse);
    });

    test('a missing cache renders full-res and requests one rebuild', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF0000FF))));

      expect(await _renderForDisplay(layer, _displayScale), 1);
    });

    test('a text layer is excluded from the display cache and never requests a rebuild', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_textAction());

      // Text must rasterize through the live (font-loaded) paint pass, not a
      // downscaled projection built off the main paint — otherwise glyphs can
      // render as empty boxes. So a text layer always renders full-res and never
      // asks for a display-cache rebuild (unlike the image layer above).
      expect(await _renderForDisplay(layer, _displayScale), 0);

      // Even if a cache was somehow built, it must not be drawn for text.
      await layer.buildDisplayCache(_displayScale);
      expect(await _renderForDisplay(layer, _displayScale), 0);
    });

    test('invalidateDisplayCache forces a rebuild on the next display render', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
      await layer.buildDisplayCache(_displayScale);

      layer.invalidateDisplayCache();

      expect(await _renderForDisplay(layer, _displayScale), 1);
    });

    test('updateDisplayCacheWithPatch folds a patch into an existing cache', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
      await layer.buildDisplayCache(_displayScale);

      final ui.Image patch = await _solid(
        const Color(0xFFFF0000),
        width: _patchSide.toInt(),
        height: _patchSide.toInt(),
      );
      await layer.updateDisplayCacheWithPatch(
        patchImage: patch,
        patchBounds: const Rect.fromLTWH(0, 0, _patchSide, _patchSide),
      );
      patch.dispose();

      // The cache is still present and sufficient, so no rebuild is requested.
      expect(await _renderForDisplay(layer, _displayScale), 0);
    });

    test('folding a patch never leaves a transparent seam around the patch bounds', () async {
      // Regression guard for the "white rectangle around the blur/smudge stroke":
      // updateDisplayCacheWithPatch erases (anti-aliased clear) then redraws the
      // patch. When the patch bounds scaled into the display cache landed off
      // pixel boundaries, the clear feathered ~1px wider than the redraw covered,
      // leaving a transparent ring the canvas backdrop showed through as white.
      //
      // The seam magnitude depends on the sub-pixel fraction of the scaled edges,
      // so sweep several scales and offsets: an opaque layer + opaque patch must
      // stay fully opaque (no alpha < 255) in every case.
      const List<Rect> boundsCases = <Rect>[
        Rect.fromLTWH(11, 11, 22, 16),
        Rect.fromLTWH(7, 5, 19, 21),
        Rect.fromLTWH(9, 13, 25, 17),
        Rect.fromLTWH(3, 7, 30, 27),
        Rect.fromLTWH(5, 9, 21, 23),
      ];
      const List<double> scaleCases = <double>[0.5, 0.375, 0.6, 0.7];

      for (final double scale in scaleCases) {
        for (final Rect bounds in boundsCases) {
          expect(
            await _foldedPatchMinDisplayAlpha(bounds, scale),
            _fullyOpaqueAlpha,
            reason: 'transparent seam for bounds=$bounds scale=$scale',
          );
        }
      }
    });

    test('a committed smudge/blur patch replaces its region (src), not composites (srcOver)', () async {
      // The patch holds the final content for its region, so smudge/blurBrush
      // renders it with BlendMode.src (replace) — including alpha, so a fully
      // transparent patch punches through instead of letting the layer below
      // show. srcOver (the old behaviour, which required a separate `cut`) would
      // leave the opaque base visible; src replaces cleanly and needs no cut,
      // which is what removes the fractional-scale white-rectangle seam.
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00AA00))));
      final ui.Image transparentPatch = await _solid(const Color(0x00000000), width: 20, height: 20);
      layer.actionStack.add(
        ImageAction(
          action: ActionType.blurBrush,
          positions: const <Offset>[Offset(10, 10), Offset(30, 30)],
          image: transparentPatch,
        ),
      );

      final ui.Image out = await renderCanvasImage(
        width: _canvasWidth,
        height: _canvasHeight,
        draw: (ui.Canvas canvas) => layer.renderLayer(canvas),
      );
      final ByteData? bytes = await out.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      out.dispose();
      // Centre of the patch (20, 20) must be transparent — src replaced the base.
      final int centreAlpha = bytes!.getUint8((((20 * _canvasWidth) + 20) * 4) + 3);
      expect(centreAlpha, 0, reason: 'src patch must replace its region, including transparency');
    });

    test('updateDisplayCacheWithPatch is a no-op when there is no cache yet', () async {
      final LayerProvider layer = _layer();
      final ui.Image patch = await _solid(
        const Color(0xFFFF0000),
        width: _patchSide.toInt(),
        height: _patchSide.toInt(),
      );

      await layer.updateDisplayCacheWithPatch(
        patchImage: patch,
        patchBounds: const Rect.fromLTWH(0, 0, _patchSide, _patchSide),
      );
      patch.dispose();

      // With no cache built, the next display render still asks for a rebuild.
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
      expect(await _renderForDisplay(layer, _displayScale), 1);
    });

    test('ensureCachePrimed is idempotent and re-primes after invalidation', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));

      await layer.ensureCachePrimed();
      await layer.ensureCachePrimed(); // no-op: already primed
      layer.invalidateFullResCache();
      await layer.ensureCachePrimed(); // re-primes

      expect(layer.size, _canvasSize);
    });

    test('ensureCachePrimed discards a render an edit overtook', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));

      final Future<void> priming = layer.ensureCachePrimed();
      // A pixel-brush commit lands while the full-res render is in flight.
      layer.invalidateFullResCache();
      await priming;

      // Regression: the pre-edit render was installed after the await, so the
      // renderLayer fast path kept drawing content without the edit.
      expect(layer.cachedImage, isNull);
    });

    test('ensureCachePrimed never replaces a cache installed during its render', () async {
      final LayerProvider layer = _layer();
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));

      final Future<void> first = layer.ensureCachePrimed();
      final Future<void> second = layer.ensureCachePrimed();
      await first;
      final ui.Image? installed = layer.cachedImage;
      await second;

      expect(installed, isNotNull);
      expect(layer.cachedImage, same(installed));
      expect(installed!.debugDisposed, isFalse);
    });

    test('ensureCachePrimed keeps no full-res cache past the pixel limit', () async {
      // Just over the limit: priming every layer of a canvas this size is what
      // held gigabytes on iPad, so the layer must stay on the replay path.
      final LayerProvider layer = _layer(size: const Size(5000, 4000));
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));

      await layer.ensureCachePrimed();

      expect(layer.size.width * layer.size.height, greaterThan(AppLimits.fullResolutionCacheMaxPixels));
      expect(layer.cachedImage, isNull);
    });

    test('buildDisplayCache caps the projection scale for very large canvases', () async {
      // longestSide (3000) * requiredScale (1.0) exceeds the display-cache side
      // budget, so the builder must clamp instead of caching at full res.
      final LayerProvider layer = _layer(size: const Size(3000, 2000));
      layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));

      await layer.buildDisplayCache(1.0);

      // The capped cache is treated as sufficient for the (unreachable) 1.0
      // request, so no perpetual rebuild is requested.
      int rebuilds = 0;
      final ui.Image out = await renderCanvasImage(
        width: _canvasWidth,
        height: _canvasHeight,
        draw: (ui.Canvas canvas) => layer.renderLayerForViewportDisplay(
          canvas,
          1.0,
          () => rebuilds++,
          viewportBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
          viewport: ViewportTransform.identity(),
          visibleCanvasBounds: Rect.fromLTWH(0, 0, _canvasWidth.toDouble(), _canvasHeight.toDouble()),
          filterQuality: FilterQuality.medium,
        ),
      );
      out.dispose();
      expect(rebuilds, 0);
    });

    testWidgets('refreshThumbnailFromDisplayCache rebuilds the panel thumbnail from the cache', (
      WidgetTester tester,
    ) async {
      bool thumbnailChanged = false;
      final LayerProvider layer = _layer(onThumbnailChanged: () => thumbnailChanged = true);
      await tester.runAsync(() async {
        layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
        await layer.buildDisplayCache(_displayScale);
      });

      layer.refreshThumbnailFromDisplayCache();
      await _passThumbnailDebounce(tester, until: () => thumbnailChanged);

      expect(thumbnailChanged, isTrue);
    });

    testWidgets('refreshThumbnailFromDisplayCache is a no-op without a display cache', (WidgetTester tester) async {
      bool thumbnailChanged = false;
      final LayerProvider layer = _layer(onThumbnailChanged: () => thumbnailChanged = true);

      layer.refreshThumbnailFromDisplayCache();
      await _passThumbnailDebounce(tester, until: () => thumbnailChanged);

      expect(thumbnailChanged, isFalse);
    });

    testWidgets('toggling isVisible keeps the display cache and schedules no thumbnail rebuild', (
      WidgetTester tester,
    ) async {
      bool thumbnailChanged = false;
      final LayerProvider layer = _layer(onThumbnailChanged: () => thumbnailChanged = true);
      await tester.runAsync(() async {
        layer.actionStack.add(_imageAction(await _solid(const Color(0xFF00FF00))));
        await layer.buildDisplayCache(_displayScale);
      });
      expect(layer.hasDisplayCache, isTrue);

      // Visibility is a compositing flag, not content. Dropping the projection
      // here forced the next paint to replay the action stack at full
      // resolution, stalling the frame that shows the toggled eye icon.
      layer.isVisible = false;
      expect(layer.hasDisplayCache, isTrue);
      layer.isVisible = true;
      expect(layer.hasDisplayCache, isTrue);

      await _passThumbnailDebounce(tester, until: () => thumbnailChanged);
      expect(thumbnailChanged, isFalse);
    });
  });
}
