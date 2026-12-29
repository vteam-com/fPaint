import 'dart:math';
import 'dart:ui' as ui;

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/draw_path_helper.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/models/action_bounds.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/layer_provider.dart';

/// Export-oriented raster helpers for [LayerProvider].
extension LayerProviderStorageExport on LayerProvider {
  /// Estimates conservative content bounds for export and storage snapshots.
  ///
  /// The returned rectangle is guaranteed to stay within the canvas. When the
  /// layer has no visible content, this falls back to a minimal transparent
  /// export rect so save paths do not need to rasterize the full canvas.
  ui.Rect estimateContentBoundsForStorage() {
    final ui.Rect canvasRect = ui.Offset.zero & size;
    if (backgroundColor != null) {
      return canvasRect;
    }

    ui.Rect? estimatedBounds;
    for (final UserActionDrawing userAction in actionStack) {
      final ui.Rect? actionBounds = estimateActionBounds(userAction);
      if (actionBounds == null || actionBounds.isEmpty) {
        continue;
      }

      estimatedBounds = estimatedBounds == null ? actionBounds : estimatedBounds.expandToInclude(actionBounds);
    }

    if (estimatedBounds == null) {
      return _minimumStorageBounds();
    }

    final ui.Rect clippedBounds = estimatedBounds.intersect(canvasRect);
    if (clippedBounds.isEmpty) {
      return _minimumStorageBounds();
    }

    return roundOutToPixels(clippedBounds);
  }

  /// Renders the layer's own pixels directly into [bounds] for cropped export
  /// snapshots.
  ///
  /// Its opacity and blend mode are left out: a layered file stores them beside
  /// the pixels, and applying them here too would fade the layer again each
  /// time the file is saved and opened.
  ///
  /// The canvas is clipped to [bounds], which also bound the layer's composite.
  /// A recorder canvas is otherwise unclipped, so a layer without a full-res
  /// cache (the norm once the display-res projection replaces it) would open
  /// a full-canvas `saveLayer` however small the exported crop is — on every
  /// autosave, for every layer.
  ui.Image toImageForStorageBounds(ui.Rect bounds) {
    final ui.Rect normalizedBounds = roundOutToPixels(bounds);
    return renderCanvasImageSync(
      width: max(normalizedBounds.width.ceil(), AppMath.one),
      height: max(normalizedBounds.height.ceil(), AppMath.one),
      draw: (ui.Canvas canvas) {
        canvas.translate(-normalizedBounds.left, -normalizedBounds.top);
        canvas.clipRect(normalizedBounds);
        renderLayer(canvas, compositeBounds: normalizedBounds, paint: ui.Paint());
      },
    );
  }

  /// Returns a minimal transparent export rect for empty layers.
  ui.Rect _minimumStorageBounds() {
    return ui.Rect.fromLTWH(
      AppMath.zero.toDouble(),
      AppMath.zero.toDouble(),
      AppVisual.full,
      AppVisual.full,
    );
  }
}
