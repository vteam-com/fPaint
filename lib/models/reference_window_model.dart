import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';

/// The reference window: a picture to look at and pick colors from while
/// painting.
///
/// It floats over the canvas and is no part of the document, so it is never
/// painted on, saved or exported. It lasts for the session, across documents.
class ReferenceWindowModel extends ChangeNotifier {
  static const Offset _middle = Offset(AppVisual.half, AppVisual.half);

  /// The point of the picture shown in the middle, as a fraction of its size.
  Offset _center = _middle;

  /// Where the artist put the window, or null while it is where it opened.
  Rect? _frame;
  bool _isDisposed = false;
  bool _isOpen = false;
  ui.Image? _picture;
  Uint8List? _pixels;
  double _zoom = AppVisual.full;

  @override
  void dispose() {
    _isDisposed = true;
    _picture?.dispose();
    _picture = null;
    super.dispose();
  }

  /// Whether the window shows.
  bool get isOpen => _isOpen && _picture != null;

  /// Whether only part of the picture shows.
  bool get isZoomed => _zoom > AppVisual.full;

  /// The picture, or null until one is chosen.
  ui.Image? get picture => _picture;

  /// Hides the window. The picture stays, for [open].
  void close() {
    _isOpen = false;
    notifyListeners();
  }

  /// The color at [position] in a [viewport] the picture is shown in, or null
  /// beside it or where it is transparent.
  Color? colorAt(Offset position, Size viewport) {
    final ui.Image? picture = _picture;
    final Uint8List? pixels = _pixels;
    final Rect shown = pictureRect(viewport);
    if (picture == null || pixels == null || !shown.contains(position)) {
      return null;
    }
    final int x = ((position.dx - shown.left) / shown.width * picture.width).floor();
    final int y = ((position.dy - shown.top) / shown.height * picture.height).floor();
    final int offset = AppMath.rgbaOffset(x, y, picture.width);
    if (pixels[offset + AppMath.rgbChannelAlpha] == AppMath.zero) {
      return null;
    }
    return Color.fromARGB(
      AppLimits.rgbChannelMax,
      pixels[offset + AppMath.rgbChannelRed],
      pixels[offset + AppMath.rgbChannelGreen],
      pixels[offset + AppMath.rgbChannelBlue],
    );
  }

  /// Shows the whole picture.
  void fit() {
    _zoom = AppVisual.full;
    _center = _middle;
    notifyListeners();
  }

  /// Where the window goes within [area]: where the artist put it, or else in
  /// the top right corner, and always inside, however small [area] became.
  /// [minimumSize] keeps its controls usable; [titleBarHeight] is what the
  /// picture does not get.
  Rect frameIn(Rect area, {required Size minimumSize, required double titleBarHeight}) {
    final Rect wanted = _frame ?? _openingFrame(area, minimumSize.width, titleBarHeight);
    final Size size = Size(
      _clampSide(wanted.width, minimumSize.width, area.width),
      _clampSide(wanted.height, minimumSize.height, area.height),
    );
    return Rect.fromLTWH(
      wanted.left.clamp(area.left, math.max(area.left, area.right - size.width)),
      wanted.top.clamp(area.top, math.max(area.top, area.bottom - size.height)),
      size.width,
      size.height,
    );
  }

  /// Moves or resizes the window to [frame]; [frameIn] keeps it in view.
  void setFrame(Rect frame) {
    _frame = frame;
    notifyListeners();
  }

  /// Shows the window again with the picture it had.
  void open() {
    _isOpen = true;
    notifyListeners();
  }

  /// Moves the picture by [delta] in its [viewport].
  void panBy(Offset delta, Size viewport) => _show(
    zoom: _zoom,
    center: _center - _fractionOf(delta, pictureRect(viewport).size),
    viewport: viewport,
  );

  /// Where the whole picture goes in a [viewport] showing it, which clips it.
  Rect pictureRect(Size viewport) {
    final Size size = _pictureSize(viewport, _zoom);
    return viewport.center(Offset.zero) - Offset(_center.dx * size.width, _center.dy * size.height) & size;
  }

  /// Shows [picture] in place of the one before, no larger than it needs to be.
  /// Takes [picture] over from the caller.
  Future<void> show(ui.Image picture) async {
    final ui.Image shrunk = await shrinkImageToFit(picture, AppReferenceWindow.pictureMaxSide);
    picture.dispose();
    final Uint8List? pixels = await extractImagePixels(shrunk, format: ui.ImageByteFormat.rawStraightRgba);
    if (_isDisposed) {
      shrunk.dispose();
      return;
    }
    _picture?.dispose();
    _picture = shrunk;
    _pixels = pixels;
    _isOpen = true;
    fit();
  }

  /// Zooms by [factor], keeping what is under [focus] in the [viewport] there.
  void zoomBy(double factor, Offset focus, Size viewport) {
    final Rect before = pictureRect(viewport);
    if (before.isEmpty) {
      return;
    }
    final double zoom = (_zoom * factor).clamp(AppVisual.full, AppReferenceWindow.maxZoom);
    final Offset focusedPoint = _fractionOf(focus - before.topLeft, before.size);
    _show(
      zoom: zoom,
      center: focusedPoint + _fractionOf(viewport.center(Offset.zero) - focus, _pictureSize(viewport, zoom)),
      viewport: viewport,
    );
  }

  /// [wanted] kept from [least] to [most]; [most] wins when both cannot be.
  static double _clampSide(double wanted, double least, double most) => math.min(math.max(wanted, least), most);

  /// Keeps one axis of the picture's center where no gap shows beside a picture
  /// that is larger than the viewport, and in the middle when it is smaller.
  static double _clampCenter(double center, double pictureSide, double viewportSide) {
    final double halfShown = viewportSide / pictureSide / AppMath.pair;
    return halfShown >= AppVisual.half ? AppVisual.half : center.clamp(halfShown, AppVisual.full - halfShown);
  }

  static Offset _fractionOf(Offset offset, Size size) => Offset(offset.dx / size.width, offset.dy / size.height);

  /// The frame the window opens with: the picture's shape, in the corner
  /// farthest from the panels, and at least [minimumWidth] wide.
  Rect _openingFrame(Rect area, double minimumWidth, double titleBarHeight) {
    final ui.Image? picture = _picture;
    final double width = _clampSide(
      math.min(AppReferenceWindow.defaultWidth, area.width * AppReferenceWindow.defaultMaxWidthFraction),
      minimumWidth,
      area.width,
    );
    final double pictureHeight = picture == null ? width : width * picture.height / picture.width;
    final double height =
        titleBarHeight + math.min(pictureHeight, area.height * AppReferenceWindow.defaultMaxHeightFraction);
    return Rect.fromLTWH(area.right - width, area.top, width, height);
  }

  /// The size of the whole picture at [zoom] in a [viewport].
  Size _pictureSize(Size viewport, double zoom) {
    final ui.Image? picture = _picture;
    if (picture == null) {
      return Size.zero;
    }
    final double scale = math.min(viewport.width / picture.width, viewport.height / picture.height) * zoom;
    return Size(picture.width * scale, picture.height * scale);
  }

  /// Shows the picture at [zoom] with [center] in the middle, or as near to it
  /// as leaves no gap.
  void _show({required double zoom, required Offset center, required Size viewport}) {
    final Size size = _pictureSize(viewport, zoom);
    if (size.isEmpty) {
      return;
    }
    _zoom = zoom;
    _center = Offset(
      _clampCenter(center.dx, size.width, viewport.width),
      _clampCenter(center.dy, size.height, viewport.height),
    );
    notifyListeners();
  }
}
