import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:imclipboard/imclipboard.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger(logNameImageHelper);

/// The image clipboard. Handles every platform we ship, including web, so no
/// part of this file needs a platform branch.
const ImClipboard _clipboard = ImClipboard();

/// The last image this app put on the clipboard.
///
/// A fallback for hosts whose clipboard we cannot read back (a sandboxed or
/// headless target where [ImClipboard] reports itself unsupported). It is only
/// ever consulted after the real clipboard declines, so an image copied from
/// another app always wins over a stale in-process copy.
Uint8List? _sessionClipboardImageBytes;

/// Forgets this session's own last copy, so tests start with nothing to paste.
@visibleForTesting
void clearSessionClipboardImage() => _sessionClipboardImageBytes = null;

/// Extracts pixel bytes from [image] using the requested [format].
Future<Uint8List?> extractImagePixels(
  ui.Image image, {
  ui.ImageByteFormat format = ui.ImageByteFormat.rawRgba,
}) async {
  final ByteData? byteData = await image.toByteData(format: format);
  return byteData?.buffer.asUint8List();
}

/// Encodes [image] as PNG bytes, or returns null when the engine yields no data.
///
/// Callers that must fail loudly should use `requireImageByteData` instead.
Future<Uint8List?> encodeImageToPng(ui.Image image) {
  return extractImagePixels(image, format: ui.ImageByteFormat.png);
}

/// The pixel size of a thumbnail of a [source]-sized image: scaled to exactly
/// [AppLayout.thumbnailMaxHeight] tall (small canvases are enlarged so every
/// thumbnail shares one height), keeping the aspect ratio, and at least one
/// pixel on each axis. Shared by the layer panel and file previews.
({int width, int height}) thumbnailPixelSize(ui.Size source) {
  return scaledPixelSize(source.width, source.height, AppLayout.thumbnailMaxHeight / source.height);
}

/// A [width]×[height] raster's pixel size at [scale], rounded, and at least
/// one pixel on each axis.
({int width, int height}) scaledPixelSize(num width, num height, double scale) => (
  width: math.max(AppMath.one, (width * scale).round()),
  height: math.max(AppMath.one, (height * scale).round()),
);

/// The scale that fits a raster whose longest side is [longestSide] px within
/// [maxSide] px: below 1 when it is larger, never above 1 (no upscaling).
double scaleToFitLongestSide(int longestSide, int maxSide) =>
    longestSide > maxSide ? maxSide / longestSide : AppVisual.full;

/// A [width]×[height] raster scaled down (never up) so its longest side fits
/// [maxSide]: the resulting pixel size and the scale applied.
({int width, int height, double scale}) fitLongestSide(int width, int height, int maxSide) {
  final double scale = scaleToFitLongestSide(math.max(width, height), maxSide);
  final ({int width, int height}) fitted = scaledPixelSize(width, height, scale);
  return (width: fitted.width, height: fitted.height, scale: scale);
}

/// Draws all of [source] scaled to fill a [width]×[height] target with a
/// medium-quality filter: cheap, and perceptually identical to a high-quality
/// resize at thumbnail size. [paint] (plain by default) carries any
/// opacity/blend the caller wants applied.
void drawImageDownscaled(
  ui.Canvas canvas,
  ui.Image source,
  int width,
  int height, {
  ui.Paint? paint,
}) {
  canvas.drawImageRect(
    source,
    ui.Offset.zero & ui.Size(source.width.toDouble(), source.height.toDouble()),
    ui.Offset.zero & ui.Size(width.toDouble(), height.toDouble()),
    (paint ?? ui.Paint())..filterQuality = ui.FilterQuality.medium,
  );
}

/// A copy of [source] scaled down (never up) so its longest side fits [maxSide].
/// [source] stays the caller's to dispose.
Future<ui.Image> shrinkImageToFit(ui.Image source, int maxSide) {
  final ({int width, int height, double scale}) target = fitLongestSide(source.width, source.height, maxSide);
  return renderCanvasImage(
    width: target.width,
    height: target.height,
    draw: (ui.Canvas canvas) => drawImageDownscaled(canvas, source, target.width, target.height),
  );
}

/// Renders drawing commands into a new [ui.Image] with the given dimensions.
Future<ui.Image> renderCanvasImage({
  required int width,
  required int height,
  required void Function(ui.Canvas) draw,
}) {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(recorder);
  draw(canvas);
  return recorder.endRecording().toImage(width, height);
}

/// Renders drawing commands into a new [ui.Image] synchronously.
///
/// Mirrors [renderCanvasImage] for callers on synchronous paint/export paths
/// that need the image without awaiting.
ui.Image renderCanvasImageSync({
  required int width,
  required int height,
  required void Function(ui.Canvas) draw,
}) {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(recorder);
  draw(canvas);
  return recorder.endRecording().toImageSync(width, height);
}

/// Creates a [ui.Image] from straight RGBA pixel data via [ui.decodeImageFromPixels].
///
/// The [ui.ImageDescriptor.raw] + `instantiateCodec` path is pathologically slow
/// for large raster buffers on Impeller (multi-second for ~1 MP). This direct
/// decode path avoids the codec abstraction and uploads the texture directly.
Future<ui.Image> imageFromPixelsDecode(
  Uint8List pixels,
  int width,
  int height,
) {
  final Completer<ui.Image> completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

/// Extracts the dominant colors from a given [image].
///
/// Returns a list of [ColorUsage] objects, each representing a color and its
/// usage percentage in the image.
Future<List<ColorUsage>> getImageColors(ui.Image image) async {
  final Uint8List? pixels = await extractImagePixels(image);
  if (pixels == null) {
    return <ColorUsage>[];
  }
  final Map<int, int> colorCount = <int, int>{};
  final int length = pixels.length;
  final int totalPixels = length ~/ AppMath.bytesPerPixel;

  // Count color occurrences using packed ARGB integer
  for (int i = 0; i < length; i += AppMath.bytesPerPixel) {
    final int alpha = pixels[i + AppMath.rgbChannelAlpha];
    if (alpha > 0) {
      final int packedColor =
          (alpha << 24) |
          (pixels[i + AppMath.rgbChannelRed] << 16) |
          (pixels[i + AppMath.rgbChannelGreen] << 8) |
          pixels[i + AppMath.rgbChannelBlue];
      colorCount[packedColor] = (colorCount[packedColor] ?? 0) + 1;
    }
  }

  // Convert to ColorUsage list with pre-allocated capacity
  final List<ColorUsage> colorUsages = List<ColorUsage>.filled(
    colorCount.length,
    ColorUsage(const ui.Color(0x00000000), 0),
  );

  int index = 0;
  colorCount.forEach((int packedColor, int count) {
    final ui.Color color = ui.Color(packedColor);
    colorUsages[index++] = ColorUsage(color, count / totalPixels);
  });

  // Sort in-place
  colorUsages.sort(
    (ColorUsage a, ColorUsage b) => b.percentage.compareTo(a.percentage),
  );

  if (colorUsages.length <= AppLimits.topColorCount) {
    return colorUsages;
  }

  // Take top 20 colors
  return colorUsages.sublist(0, AppLimits.topColorCount);
}

/// Converts a [Uint8List] of image data to a [ui.Image].
///
/// The [Uint8List] should contain the raw bytes of the image.
Future<ui.Image> fromBytesToImage(Uint8List list) async {
  // Decode the image
  final ui.Codec codec = await ui.instantiateImageCodec(list);
  final ui.FrameInfo frameInfo = await codec.getNextFrame();

  return frameInfo.image;
}

/// Converts a [ui.Image] to a [Uint8List] of raw RGBA data.
Future<Uint8List?> convertImageToUint8List(ui.Image image) async {
  return extractImagePixels(
    image,
    format: ui.ImageByteFormat.rawStraightRgba,
  );
}

/// Copies a [ui.Image] to the system clipboard as a PNG.
Future<void> copyImageToClipboard(ui.Image image) async {
  final Uint8List? pngBytes = await encodeImageToPng(image);
  if (pngBytes == null) {
    return;
  }

  _sessionClipboardImageBytes = pngBytes;
  await copyImageBytesToClipboard(pngBytes);
}

/// Copies PNG [imageBytes] to the system clipboard.
Future<void> copyImageBytesToClipboard(Uint8List imageBytes) async {
  _sessionClipboardImageBytes = imageBytes;
  try {
    await _clipboard.writeImage(imageBytes).timeout(AppDefaults.clipboardAccessTimeout);
  } catch (e) {
    _log.warning('Failed to copy image to clipboard: $e');
  }
}

/// Retrieves an image from the clipboard.
///
/// Returns a [ui.Image] if an image is found on the clipboard, otherwise returns null.
Future<ui.Image?> getImageFromClipboard() async {
  Uint8List? bytes;

  try {
    final ClipboardReadResult<ClipboardImage> result = await _clipboard.readImage().timeout(
      AppDefaults.clipboardAccessTimeout,
    );
    bytes = result.value?.pngBytes;
  } catch (e) {
    _log.warning('Failed to retrieve image from clipboard: $e');
  }

  // Only when the platform gave us nothing: an image copied in another app is
  // always preferred over this session's own last copy.
  bytes ??= _sessionClipboardImageBytes;

  if (bytes != null) {
    try {
      return await fromBytesToImage(bytes);
    } catch (e) {
      _log.severe('Failed to decode clipboard image', e);
    }
  }
  return null;
}

/// Checks if the clipboard contains an image.
///
/// Returns true if the clipboard contains an image, otherwise returns false.
Future<bool> clipboardHasImage() async {
  try {
    // Reads dimensions only, so probing for a paste target never transfers a
    // full-resolution image off the clipboard.
    final ClipboardReadResult<ClipboardImageInfo> result = await _clipboard.readImageInfo().timeout(
      AppDefaults.clipboardAccessTimeout,
    );
    return result.value != null || _sessionClipboardImageBytes != null;
  } catch (e) {
    _log.warning('Failed to check clipboard for image: $e');
    return _sessionClipboardImageBytes != null;
  }
}

/// Box-average downscale of a straight-RGBA buffer from [srcWidth]x[srcHeight]
/// to [destWidth]x[destHeight].
///
/// A cheap CPU pass that shrinks a pixel buffer before a (slow) GPU upload; the
/// result is GPU-upscaled back for display. Each destination pixel averages the
/// source pixels that map into it, so soft content (smudge/blur) loses no
/// perceptible detail.
///
/// The colour channels are averaged **weighted by each sample's alpha** (the
/// sums divided by the summed alpha rather than the sample count), while alpha
/// itself is a plain count average. The input is straight (un-premultiplied)
/// RGBA, where a transparent pixel's RGB is undefined — often the white of a
/// cleared buffer. A plain per-channel average would pull that meaningless
/// white into any destination pixel straddling an alpha edge, washing the rim
/// of a smudge dab lighter and leaving a white fringe. Alpha-weighting recovers
/// the correct straight colour, matching the premultiplied interpolation the GPU
/// performs. This mirrors the handling in the blur step of [smudge_helper].
Uint8List downsampleRgbaBox(
  Uint8List src,
  int srcWidth,
  int srcHeight,
  int destWidth,
  int destHeight,
) {
  final Uint8List out = Uint8List(destWidth * destHeight * AppMath.bytesPerPixel);
  for (int dy = AppMath.zero; dy < destHeight; dy++) {
    final int sy0 = (dy * srcHeight) ~/ destHeight;
    final int sy1 = math.max(sy0 + AppMath.one, ((dy + AppMath.one) * srcHeight) ~/ destHeight);
    for (int dx = AppMath.zero; dx < destWidth; dx++) {
      final int sx0 = (dx * srcWidth) ~/ destWidth;
      final int sx1 = math.max(sx0 + AppMath.one, ((dx + AppMath.one) * srcWidth) ~/ destWidth);
      int r = AppMath.zero, g = AppMath.zero, b = AppMath.zero, a = AppMath.zero, count = AppMath.zero;
      for (int sy = sy0; sy < sy1 && sy < srcHeight; sy++) {
        int si = ((sy * srcWidth) + sx0) * AppMath.bytesPerPixel;
        for (int sx = sx0; sx < sx1 && sx < srcWidth; sx++) {
          final int sampleAlpha = src[si + AppMath.rgbChannelAlpha];
          r += src[si + AppMath.rgbChannelRed] * sampleAlpha;
          g += src[si + AppMath.rgbChannelGreen] * sampleAlpha;
          b += src[si + AppMath.rgbChannelBlue] * sampleAlpha;
          a += sampleAlpha;
          count++;
          si += AppMath.bytesPerPixel;
        }
      }
      if (count == AppMath.zero) {
        count = AppMath.one;
      }
      final int oi = ((dy * destWidth) + dx) * AppMath.bytesPerPixel;
      // When every source sample is fully transparent the colour is undefined;
      // fall back to zero so nothing bleeds in.
      out[oi + AppMath.rgbChannelRed] = a > AppMath.zero ? r ~/ a : AppMath.zero;
      out[oi + AppMath.rgbChannelGreen] = a > AppMath.zero ? g ~/ a : AppMath.zero;
      out[oi + AppMath.rgbChannelBlue] = a > AppMath.zero ? b ~/ a : AppMath.zero;
      out[oi + AppMath.rgbChannelAlpha] = a ~/ count;
    }
  }
  return out;
}

/// Copies the [width]×[height] RGBA rectangle at [left]/[top] of [pixels]
/// (row stride [imageWidth] pixels) into a new tightly packed buffer.
Uint8List copyRgbaRect({
  required Uint8List pixels,
  required int imageWidth,
  required int left,
  required int top,
  required int width,
  required int height,
}) {
  final Uint8List result = Uint8List(width * height * AppMath.bytesPerPixel);
  final int rowByteCount = width * AppMath.bytesPerPixel;
  for (int row = AppMath.zero; row < height; row++) {
    final int sourceOffset = (((top + row) * imageWidth) + left) * AppMath.bytesPerPixel;
    final int destinationOffset = row * rowByteCount;
    result.setRange(destinationOffset, destinationOffset + rowByteCount, pixels, sourceOffset);
  }
  return result;
}

/// Writes the tightly packed [width]×[height] RGBA [source] rectangle into
/// [destination] (row stride [imageWidth] pixels) at [left]/[top].
void blitRgbaRect({
  required Uint8List source,
  required Uint8List destination,
  required int imageWidth,
  required int left,
  required int top,
  required int width,
  required int height,
}) {
  final int rowByteCount = width * AppMath.bytesPerPixel;
  for (int row = AppMath.zero; row < height; row++) {
    final int destinationOffset = (((top + row) * imageWidth) + left) * AppMath.bytesPerPixel;
    final int sourceOffset = row * rowByteCount;
    destination.setRange(destinationOffset, destinationOffset + rowByteCount, source, sourceOffset);
  }
}

/// Converts a straight (un-premultiplied) RGBA buffer to premultiplied RGBA
/// **in place**, returning the same buffer for convenient chaining.
///
/// [ui.PixelFormat.rgba8888] — the format [imageFromPixelsDecode] uploads with —
/// is defined as premultiplied. Handing it straight bytes makes the engine
/// divide the colour by alpha a second time, blowing every partially
/// transparent pixel toward white: a 50%-opaque mid grey (128,128,128,128)
/// round-trips as (255,255,255,128). That is invisible in fully opaque regions
/// and glaring on the feathered rim of a brush dab.
Uint8List premultiplyRgbaInPlace(Uint8List pixels) => _rescaleColorByAlphaInPlace(pixels, premultiply: true);

/// Converts a premultiplied RGBA buffer to straight (un-premultiplied) RGBA
/// **in place**, returning the same buffer for convenient chaining.
///
/// The inverse of [premultiplyRgbaInPlace]: fully transparent pixels get a zero
/// colour, fully opaque pixels are left untouched, and every other colour
/// channel is divided by its alpha and clamped to the channel range.
Uint8List unpremultiplyRgbaInPlace(Uint8List pixels) => _rescaleColorByAlphaInPlace(pixels, premultiply: false);

/// Shared body of [premultiplyRgbaInPlace] and [unpremultiplyRgbaInPlace]:
/// scales every colour channel by `alpha / max` when [premultiply], else by
/// `max / alpha`, zeroing fully transparent pixels and skipping opaque ones.
Uint8List _rescaleColorByAlphaInPlace(Uint8List pixels, {required bool premultiply}) {
  for (int index = AppMath.zero; index < pixels.length; index += AppMath.bytesPerPixel) {
    final int alpha = pixels[index + AppMath.rgbChannelAlpha];
    if (alpha >= AppLimits.rgbChannelMax) {
      continue;
    }
    if (alpha <= AppMath.zero) {
      pixels[index + AppMath.rgbChannelRed] = AppMath.zero;
      pixels[index + AppMath.rgbChannelGreen] = AppMath.zero;
      pixels[index + AppMath.rgbChannelBlue] = AppMath.zero;
      continue;
    }
    final int numerator = premultiply ? alpha : AppLimits.rgbChannelMax;
    final int denominator = premultiply ? AppLimits.rgbChannelMax : alpha;
    for (int channel = AppMath.zero; channel < AppMath.rgbChannelAlpha; channel++) {
      pixels[index + channel] = (pixels[index + channel] * numerator / denominator).round().clamp(
        AppMath.zero,
        AppLimits.rgbChannelMax,
      );
    }
  }
  return pixels;
}

/// Flips an [image] horizontally or vertically.
///
/// When [isHorizontal] is `true` the image is mirrored left ↔ right;
/// otherwise it is mirrored top ↔ bottom.
Future<ui.Image> flipImage(
  ui.Image image, {
  required bool isHorizontal,
}) async {
  final double w = image.width.toDouble();
  final double h = image.height.toDouble();
  return renderCanvasImage(
    width: w.toInt(),
    height: h.toInt(),
    draw: (ui.Canvas canvas) {
      if (isHorizontal) {
        canvas.translate(w, 0);
        canvas.scale(-1, 1);
      } else {
        canvas.translate(0, h);
        canvas.scale(1, -1);
      }
      canvas.drawImage(image, ui.Offset.zero, ui.Paint());
    },
  );
}

/// Rotates an [image] 90 degrees clockwise.
///
/// The returned image has its width and height swapped.
Future<ui.Image> rotateImage90(ui.Image image) async {
  final double w = image.width.toDouble();
  final double h = image.height.toDouble();
  return renderCanvasImage(
    width: h.toInt(),
    height: w.toInt(),
    draw: (ui.Canvas canvas) {
      // Rotate 90° CW: translate to new width (old height), then rotate.
      canvas.translate(h, 0);
      canvas.rotate(math.pi / AppMath.pair);
      canvas.drawImage(image, ui.Offset.zero, ui.Paint());
    },
  );
}

/// Renders [source] clipped to [clipPath] into a new image sized to [bounds].
///
/// [clipPath] and [bounds] are in [source] pixel coordinates; the result's
/// origin maps to `bounds.topLeft`. The returned image is fully rasterized,
/// so the caller may dispose [source] as soon as this future completes.
/// [source] is never disposed here — ownership stays with the caller.
Future<ui.Image> clipImageToPath(
  ui.Image source,
  ui.Path clipPath,
  ui.Rect bounds,
) {
  return renderCanvasImage(
    width: bounds.width.toInt(),
    height: bounds.height.toInt(),
    draw: (ui.Canvas canvas) {
      canvas.translate(-bounds.left, -bounds.top);
      canvas.clipPath(clipPath);
      canvas.drawImage(source, ui.Offset.zero, ui.Paint());
    },
  );
}

/// Crops a [ui.Image] to a specified [Rect].
///
/// The [image] parameter is the image to crop, and [rect] is the rectangle to crop to.
ui.Image cropImage(ui.Image image, ui.Rect rect) {
  return renderCanvasImageSync(
    width: rect.width.toInt(),
    height: rect.height.toInt(),
    draw: (ui.Canvas canvas) => canvas.drawImageRect(image, rect, ui.Offset.zero & rect.size, ui.Paint()),
  );
}

/// Returns the tight bounding box of non-transparent pixels in [image].
///
/// Returns `null` when the image is fully transparent.
Future<ui.Rect?> getNonTransparentBounds(ui.Image image) async {
  final Uint8List? pixels = await extractImagePixels(image);
  if (pixels == null) {
    return null;
  }
  final int width = image.width;
  final int height = image.height;

  int minX = width;
  int minY = height;
  int maxX = -1;
  int maxY = -1;

  for (int y = 0; y < height; y++) {
    final int rowStart = y * width * AppMath.bytesPerPixel;
    for (int x = 0; x < width; x++) {
      final int alphaIndex = rowStart + (x * AppMath.bytesPerPixel) + AppMath.rgbChannelAlpha;
      if (pixels[alphaIndex] > 0) {
        if (x < minX) {
          minX = x;
        }
        if (y < minY) {
          minY = y;
        }
        if (x > maxX) {
          maxX = x;
        }
        if (y > maxY) {
          maxY = y;
        }
      }
    }
  }

  if (maxX < minX || maxY < minY) {
    return null;
  }

  return ui.Rect.fromLTRB(
    minX.toDouble(),
    minY.toDouble(),
    (maxX + 1).toDouble(),
    (maxY + 1).toDouble(),
  );
}

/// A utility class that debounces a function call.
class Debouncer {
  /// Creates a [Debouncer] with an optional [duration].
  /// Defaults to [AppDefaults.debounceDuration] if no duration is provided.
  Debouncer([this.duration = AppDefaults.debounceDuration]);

  final Duration duration;
  Timer? _timer;

  /// The callback [suspend] cancelled, owed to the next [resume].
  VoidCallback? _suspendedCallback;

  /// The callback of the pending timer, kept so [suspend] can defer it.
  VoidCallback? _pendingCallback;

  /// Calls the [callback] after the specified [duration].
  /// If the method is called again before the duration elapses,
  /// the previous timer is canceled and a new one is started.
  void run(VoidCallback callback) {
    _suspendedCallback = null;
    _timer?.cancel(); // Cancel any existing timer
    _pendingCallback = callback;
    _timer = Timer(duration, () {
      _pendingCallback = null;
      callback();
    }); // Start a new timer
  }

  /// Cancels the current timer if it is active, forgetting any callback a
  /// [suspend] deferred.
  void cancel() {
    _timer?.cancel();
    _timer = null;
    _pendingCallback = null;
    _suspendedCallback = null;
  }

  /// Whether a callback is scheduled and has not run yet.
  bool get isPending => _timer?.isActive ?? false;

  /// Cancels a pending callback but keeps it for [resume]. Does nothing when
  /// no callback is pending.
  void suspend() {
    if (!isPending) {
      return;
    }
    final VoidCallback? deferred = _pendingCallback;
    cancel();
    _suspendedCallback = deferred;
  }

  /// Restarts the full [duration] for the callback [suspend] deferred, if any.
  void resume() {
    final VoidCallback? deferred = _suspendedCallback;
    if (deferred != null) {
      run(deferred);
    }
  }
}
