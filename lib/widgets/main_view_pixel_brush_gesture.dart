part of 'main_view.dart';

/// Minimum on-screen width of the swept smudge/blur band (px).
const double _kPixelBrushBandMinWidth = 1.5;

/// A round-ended stroke [width] pixels wide; the caller sets its colour or
/// shader.
Paint _pixelBrushBandPaint(double width) {
  return Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
}

/// A smudge/blur gesture as the canvas shows it: its canvas-space [points], the
/// [brushSize] it sweeps, and the [viewport] that maps both to the screen.
@immutable
class _PixelBrushGesture {
  const _PixelBrushGesture({
    required this.points,
    required this.brushSize,
    required this.viewport,
    required this.symmetry,
  });

  /// The gesture [appProvider] is tracking or committing.
  factory _PixelBrushGesture.of(AppProvider appProvider) => _PixelBrushGesture(
    points: appProvider.pixelBrushGesturePoints!,
    brushSize: appProvider.pixelBrushGestureSize,
    viewport: appProvider.viewportTransform,
    symmetry: appProvider.pixelBrushGestureSymmetry,
  );

  final List<Offset> points;
  final double brushSize;
  final ViewportTransform viewport;
  final StrokeSymmetry? symmetry;

  /// On-screen width of the band the brush sweeps.
  double get bandWidth => math.max(_kPixelBrushBandMinWidth, brushSize * viewport.scale);

  /// Builds the on-screen centre-line path, with one sub-path per [symmetry]
  /// copy. A single point yields a zero-length segment so a round cap renders
  /// the footprint.
  Path strokePath() {
    final Path path = Path();
    for (final List<Offset> stroke in symmetry?.pointsForEachCopy(points) ?? <List<Offset>>[points]) {
      final Offset first = viewport.toScreen(stroke.first);
      path.moveTo(first.dx, first.dy);
      if (stroke.length == AppMath.one) {
        path.lineTo(first.dx, first.dy);
        continue;
      }
      for (final Offset point in stroke.skip(AppMath.one)) {
        final Offset local = viewport.toScreen(point);
        path.lineTo(local.dx, local.dy);
      }
    }
    return path;
  }

  /// The points and symmetry are replaced, never changed in place, so their
  /// identity tells them apart without walking them.
  @override
  bool operator ==(Object other) =>
      other is _PixelBrushGesture &&
      identical(other.points, points) &&
      identical(other.symmetry, symmetry) &&
      other.brushSize == brushSize &&
      other.viewport == viewport;

  @override
  int get hashCode => Object.hash(identityHashCode(points), identityHashCode(symmetry), brushSize, viewport);
}

/// Draws the in-progress smudge/blur gesture as a swept brush-width band with a
/// thin outline, in main-view space. Points are in canvas coordinates and are
/// mapped to screen through [ViewportTransform] — the same transform the canvas
/// panel uses — so the band tracks the pixels that will be affected.
class _PixelBrushGestureMarqueePainter extends CustomPainter {
  const _PixelBrushGestureMarqueePainter({
    required this.gesture,
  });

  final _PixelBrushGesture gesture;

  /// Alpha of the soft dark band edge (0–255) — for definition on any content,
  /// deliberately lighter than a hard outline.
  static const int _edgeAlpha = 70;

  /// Alpha of the translucent light band fill (0–255).
  static const int _fillAlpha = 70;

  /// On-screen width of the thin dashed marquee centre line (px).
  static const double _marqueeLineWidth = 2.0;

  /// Length of each marquee dash and of the gap between successive dashes (px).
  /// The light dashes are phase-shifted by one dash length to fill the gaps, so
  /// the two interleave into a continuous dark/light "marching ants" line.
  static const double _dashLength = 6.0;

  /// Alpha of the dark marquee dashes (0–255).
  static const int _dashDarkAlpha = 160;

  /// Alpha of the light marquee dashes interleaved with the dark ones (0–255).
  static const int _dashLightAlpha = 190;

  @override
  void paint(Canvas canvas, Size size) {
    if (gesture.points.isEmpty) {
      return;
    }

    final Path path = gesture.strokePath();
    final double bandWidth = gesture.bandWidth;

    // A soft translucent band showing the affected brush-width area, with a
    // faint edge for definition on any content. A single swept stroke per paint
    // (no per-frame outline math), so cost matches the plain band.
    canvas.drawPath(path, _pixelBrushBandPaint(bandWidth)..color = AppColors.black.withAlpha(_edgeAlpha));

    final double fillWidth = math.max(
      AppMath.zero.toDouble(),
      bandWidth - (AppMath.pair * _kPixelBrushBandMinWidth),
    );
    canvas.drawPath(path, _pixelBrushBandPaint(fillWidth)..color = AppColors.white.withAlpha(_fillAlpha));

    // A thin dark/light dashed marquee tracing the stroke centre — the "marching
    // ants" cue. Kept thin (not swept at brush width) so dashes never fan out on
    // a dense freehand path; dashing the centre line is cheap (one PathMetrics
    // walk, no per-frame outline computation).
    _drawDashedCentreLine(canvas, path);
  }

  /// Draws [path] as a thin dark/light dashed line: dark dashes occupy the first
  /// half of each `2·_dashLength` period, light dashes the second, so together
  /// they read as a continuous marching-ants marquee. A zero-length path (a
  /// tap) yields no dashes, leaving just the footprint band.
  void _drawDashedCentreLine(Canvas canvas, Path path) {
    drawTwoToneDashedPath(
      canvas,
      path,
      dashLength: _dashLength,
      firstPaint: _dashPaint(AppColors.black.withAlpha(_dashDarkAlpha)),
      secondPaint: _dashPaint(AppColors.white.withAlpha(_dashLightAlpha)),
    );
  }

  Paint _dashPaint(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = _marqueeLineWidth
    ..strokeCap = StrokeCap.butt
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(covariant _PixelBrushGestureMarqueePainter oldDelegate) {
    return oldDelegate.gesture != gesture;
  }
}

/// Processing overlay shown over the affected region while a smudge/blur commit
/// generates the image: a light "shimmer" sweeps across the swept band (à la
/// iOS Photos Clean Up). [LoopingPaint] isolates it in a [RepaintBoundary] so
/// its per-frame repaint re-runs only this tiny painter and never
/// re-rasterizes the canvas.
class _PixelBrushProcessingShimmer extends StatelessWidget {
  const _PixelBrushProcessingShimmer({
    required this.gesture,
  });
  static const Duration _sweepPeriod = Duration(milliseconds: 1100);
  final _PixelBrushGesture gesture;
  @override
  Widget build(BuildContext context) {
    return LoopingPaint(
      duration: _sweepPeriod,
      size: Size.infinite,
      painterBuilder: (Animation<double> loop) => _PixelBrushProcessingShimmerPainter(
        loop,
        gesture: gesture,
      ),
    );
  }
}

/// Paints the smudge/blur processing shimmer: a faint base band over the
/// affected area plus a bright light stripe swept across it by [progress]
/// (0→1, looping). The stripe is masked to the band by using it as the stroke
/// shader, so the shimmer only lights up the pixels being generated.
class _PixelBrushProcessingShimmerPainter extends LoopingPainter {
  _PixelBrushProcessingShimmerPainter(
    super.animation, {
    required this.gesture,
  });

  final _PixelBrushGesture gesture;

  /// Alpha of the faint base band so the region stays visible between sweeps.
  static const int _baseAlpha = 45;

  /// Alpha of the bright shimmer stripe at its centre.
  static const int _shimmerAlpha = 140;

  /// Width of the sweeping stripe as a fraction of the band's bounding width.
  static const double _stripeFraction = 0.35;

  @override
  void paint(Canvas canvas, Size size) {
    if (gesture.points.isEmpty) {
      return;
    }

    final Path path = gesture.strokePath();
    final double bandWidth = gesture.bandWidth;

    // Faint base band so the affected region reads as "busy" between sweeps.
    canvas.drawPath(path, _pixelBrushBandPaint(bandWidth)..color = AppColors.white.withAlpha(_baseAlpha));

    // Bright stripe swept across the band's bounds, masked to the band by using
    // the gradient as the stroke's shader.
    final Rect bounds = path.getBounds().inflate(bandWidth / AppMath.pair);
    if (bounds.width <= AppMath.zero || bounds.height <= AppMath.zero) {
      return;
    }
    final double stripeWidth = math.max(bandWidth, bounds.width * _stripeFraction);
    final double startX = bounds.left - stripeWidth;
    final double stripeX = startX + ((bounds.right - startX) * progress);
    final Rect stripeRect = Rect.fromLTWH(stripeX, bounds.top, stripeWidth, bounds.height);
    final Shader shimmer = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: <Color>[
        AppColors.white.withAlpha(AppMath.zero),
        AppColors.white.withAlpha(_shimmerAlpha),
        AppColors.white.withAlpha(AppMath.zero),
      ],
    ).createShader(stripeRect);
    canvas.drawPath(path, _pixelBrushBandPaint(bandWidth)..shader = shimmer);
  }

  @override
  bool shouldRepaint(covariant _PixelBrushProcessingShimmerPainter oldDelegate) {
    return !identical(oldDelegate.animation, animation) || oldDelegate.gesture != gesture;
  }
}
