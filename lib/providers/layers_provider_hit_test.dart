part of 'layers_provider.dart';

/// Region-bounded rendering behind the layer hit-test and region captures,
/// plus the shared visible-layer composite used by full-canvas captures.
///
/// Kept as a part-file extension, like [LayersProviderCanvasGeometry], so the
/// stack owner stays under fCheck's per-class LOC limit.
extension LayersProviderHitTest on LayersProvider {
  /// Renders [layersTopFirst] over [region] (canvas coordinates) into a
  /// region-sized image.
  Future<ui.Image> _renderLayersInRegion(ui.Rect region, List<LayerProvider> layersTopFirst) => this._renderRegion(
    region,
    (ui.Canvas canvas) => this._compositeLayers(canvas, layersTopFirst, region),
  );

  /// Renders what [draw] paints over [region] (canvas coordinates) into a
  /// region-sized image.
  ///
  /// The canvas is clipped to [region] and the region is passed as each
  /// layer's composite bounds. Without that, a recorder canvas has an unbounded
  /// cull rect, so every layer that falls off its cached-raster fast path
  /// (always the case once the display-res projection replaces the full-res
  /// cache) opens a *full-canvas* `saveLayer` — hundreds of MB per layer on a
  /// large document even when only one pixel is read back.
  Future<ui.Image> _renderRegion(ui.Rect region, void Function(ui.Canvas canvas) draw) {
    return renderCanvasImage(
      width: region.width.toInt(),
      height: region.height.toInt(),
      draw: (ui.Canvas canvas) {
        canvas.translate(-region.left, -region.top);
        canvas.clipRect(region);
        draw(canvas);
      },
    );
  }

  /// Composites the visible ones of [layersTopFirst] onto [canvas] within
  /// [bounds], each group of clipped layers as one.
  void _compositeLayers(ui.Canvas canvas, List<LayerProvider> layersTopFirst, ui.Rect bounds) {
    for (final LayerClipGroup group in LayerClipGroup.of(layersTopFirst)) {
      group.paint(
        canvas,
        bounds: bounds,
        paintLayer: (LayerProvider layer, ui.Paint paint) =>
            layer.renderLayer(canvas, compositeBounds: bounds, paint: paint),
      );
    }
  }

  /// Composites every visible layer over [region] and returns the resulting
  /// pixel, or null when it cannot be read.
  Future<Color?> _compositePixel(ui.Rect region) async {
    final ui.Image sample = await this._renderLayersInRegion(region, _list);
    try {
      final ByteData? byteData = await sample.toByteData(format: ui.ImageByteFormat.rawRgba);
      return byteData == null ? null : _colorAtPixelIndex(byteData, 0);
    } finally {
      sample.dispose();
    }
  }

  /// Primes every visible layer's full-res raster cache in parallel, so a
  /// following composite takes [LayerProvider.renderLayer]'s one-blit fast path
  /// instead of replaying each action stack.
  Future<void> primeVisibleLayerCaches() async {
    await Future.wait(
      _list.where((LayerProvider layer) => layer.isVisible).map((LayerProvider layer) => layer.ensureCachePrimed()),
    );
  }

  /// Composites every visible layer onto [canvas], bottom-first, within
  /// [compositeBounds] (the whole canvas by default).
  void renderVisibleLayers(ui.Canvas canvas, {ui.Rect? compositeBounds}) =>
      this._compositeLayers(canvas, _list, compositeBounds ?? ui.Offset.zero & size);

  /// The one-pixel canvas rect containing canvas [offset].
  ui.Rect _pixelRectAt(Offset offset) {
    return ui.Rect.fromLTWH(
      offset.dx.floorToDouble(),
      offset.dy.floorToDouble(),
      AppMath.one.toDouble(),
      AppMath.one.toDouble(),
    );
  }

  /// Resolves [pickPixelAt] for the one-pixel canvas rect [pixel] with a
  /// single render and a single readback.
  ///
  /// Each visible layer's contribution at [pixel] is recorded once as a
  /// picture; a clipped layer's holds its whole clip group up to itself, and so
  /// replaces the pictures of the layers it is clipped with. Column `c` of a
  /// `(visible + 1)`-pixel strip then composites the bottom `c` layers, so
  /// column 0 is the empty canvas and the last column is the full composite. The topmost layer whose column differs from
  /// the one before it owns the pixel. Rendering and reading back one composite
  /// per layer instead cost a GPU round trip each, which kept the picker loupe
  /// from appearing for seconds on many-layer documents.
  Future<LayerPixelPick> _pickPixelInOnePass(ui.Rect pixel) async {
    final List<({LayerProvider layer, ui.Picture picture, bool endsGroup})> contributions =
        <({LayerProvider layer, ui.Picture picture, bool endsGroup})>[
          for (final LayerClipGroup group in LayerClipGroup.of(_list))
            for (final (int index, LayerProvider layer) in group.visibleLayers.indexed)
              (
                layer: layer,
                picture: _recordAtPixel(group.visibleLayers.sublist(AppMath.zero, index + AppMath.one), pixel),
                endsGroup: index == group.visibleLayers.length - AppMath.one,
              ),
        ];
    try {
      final ui.Image strip = await renderCanvasImage(
        width: contributions.length + AppMath.one,
        height: AppMath.one,
        draw: (ui.Canvas canvas) {
          for (int column = AppMath.one; column <= contributions.length; column++) {
            canvas.save();
            canvas.translate(column.toDouble(), AppMath.zero.toDouble());
            canvas.clipRect(ui.Offset.zero & pixel.size);
            for (int below = AppMath.zero; below < column; below++) {
              if (contributions[below].endsGroup || below == column - AppMath.one) {
                canvas.drawPicture(contributions[below].picture);
              }
            }
            canvas.restore();
          }
        },
      );
      final ByteData? bytes;
      try {
        bytes = await strip.toByteData(format: ui.ImageByteFormat.rawRgba);
      } finally {
        strip.dispose();
      }
      if (bytes == null) {
        return (owningLayer: null, color: null);
      }

      LayerProvider? owningLayer;
      Color previous = _colorAtPixelIndex(bytes, AppMath.zero);
      for (int column = AppMath.one; column <= contributions.length; column++) {
        final Color current = _colorAtPixelIndex(bytes, column * AppMath.bytesPerPixel);
        if (current != previous) {
          owningLayer = contributions[column - AppMath.one].layer;
        }
        previous = current;
      }
      return (owningLayer: owningLayer, color: previous);
    } finally {
      for (final ({LayerProvider layer, ui.Picture picture, bool endsGroup}) contribution in contributions) {
        contribution.picture.dispose();
      }
    }
  }

  /// Records the composite of [clipGroupLayers] (bottom-first, all of one clip
  /// group) at [pixel], shifted so the pixel lands at the origin.
  ui.Picture _recordAtPixel(List<LayerProvider> clipGroupLayers, ui.Rect pixel) {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    canvas.translate(-pixel.left, -pixel.top);
    canvas.clipRect(pixel);
    this._compositeLayers(canvas, clipGroupLayers.reversed.toList(), pixel);
    return recorder.endRecording();
  }
}
