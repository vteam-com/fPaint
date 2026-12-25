import 'dart:math';
import 'dart:ui' as ui;

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/draw_path_helper.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/models/hatch_marks_renderer.dart';
import 'package:fpaint/models/render_helper.dart';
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
      final ui.Rect? actionBounds = _estimateActionBoundsForStorage(userAction);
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

  /// Renders the layer directly into [bounds] for cropped export snapshots.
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
        renderLayer(canvas, compositeBounds: normalizedBounds);
      },
    );
  }

  /// Returns a conservative export-bounds estimate for [userAction], covering
  /// every symmetry copy of a stroke.
  ui.Rect? _estimateActionBoundsForStorage(UserActionDrawing userAction) {
    final ui.Rect? bounds = _estimateOwnBoundsForStorage(userAction);
    if (bounds != null && userAction is StrokeAction) {
      return userAction.symmetry?.expandBounds(bounds) ?? bounds;
    }
    return bounds;
  }

  /// Returns a conservative export-bounds estimate for [userAction] as drawn
  /// once, before any symmetry copies.
  ui.Rect? _estimateOwnBoundsForStorage(UserActionDrawing userAction) {
    switch (userAction.action) {
      case ActionType.pencil:
      case ActionType.brush:
      case ActionType.eraser:
      case ActionType.line:
        final MyBrush? brush = userAction.brush;
        if (brush == null) {
          return null;
        }
        return _estimateBoundsFromPositions(
          positions: userAction.positions,
          outset: _estimateStrokeOutset(brush),
        );

      case ActionType.circle:
      case ActionType.rectangle:
        final MyBrush? brush = userAction.brush;
        if (brush == null || userAction.positions.isEmpty) {
          return null;
        }
        final ui.Offset start = userAction.positions.first;
        final ui.Offset end = userAction.positions.length > AppMath.one
            ? userAction.positions.last
            : userAction.positions.first;
        return ui.Rect.fromPoints(start, end).inflate(_estimateStrokeOutset(brush));

      case ActionType.region:
      case ActionType.cut:
        return userAction.path?.getBounds();

      case ActionType.image:
      case ActionType.smudge:
      case ActionType.blurBrush:
        final ui.Image? image = userAction.image;
        if (image == null || userAction.positions.isEmpty) {
          return null;
        }
        final ui.Offset origin = userAction.positions.first;
        return ui.Rect.fromLTWH(
          origin.dx,
          origin.dy,
          image.width.toDouble(),
          image.height.toDouble(),
        );

      case ActionType.text:
        return userAction.textObject?.getBounds();

      case ActionType.fill:
        return null;
    }
  }

  /// Returns the bounds of [positions], inflated by [outset] for stroke width.
  ui.Rect? _estimateBoundsFromPositions({
    required List<ui.Offset> positions,
    required double outset,
  }) {
    return boundsOfPoints(positions)?.inflate(outset);
  }

  /// Estimates the maximum painted distance from a stroke path for [brush].
  double _estimateStrokeOutset(MyBrush brush) {
    switch (brush.style) {
      case BrushStyle.slash:
        return brush.size * AppStroke.dashWidthFactor * AppVisual.half;
      case BrushStyle.soft:
        // The Gaussian feather paints beyond the nominal half-width.
        return softStrokeOutset(brush.size);
      case BrushStyle.hatchMarks:
        // Marks fan out from the path by their full length.
        return hatchMarksOutset(brush.size, brush.marks);
      case BrushStyle.solid:
      case BrushStyle.dash:
      case BrushStyle.dotted:
      case BrushStyle.dashDot:
      case BrushStyle.grain:
      case BrushStyle.hatch:
      case BrushStyle.crossHatch:
        // Grain and hatch mask a solid stroke, so they stay within the nominal
        // half-width.
        return brush.size * AppVisual.half;
    }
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
