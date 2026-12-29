part of 'layer_provider.dart';

/// Draws the committed and in-progress actions of a [LayerProvider].
///
/// A part-file extension, like [LayerStrokeFold], so the layer class stays
/// within fCheck's per-class LOC limit.
extension LayerActionRender on LayerProvider {
  /// Renders a single [userAction] onto [canvas], within the layer's existing
  /// pixels when it was painted under the alpha lock.
  void _renderAction(Canvas canvas, UserActionDrawing userAction) =>
      _paintWithinAlphaLock(canvas, userAction, () => _drawAction(canvas, userAction));

  /// Runs [draw] for [action]. An alpha-locked action is painted apart and laid
  /// over the layer with `srcATop`, which mixes its colors in by the layer's
  /// own alpha and leaves that alpha as it was.
  ///
  /// The group is bounded by the action's footprint and the visible canvas, so
  /// replaying many locked strokes costs what they cover, not the canvas.
  void _paintWithinAlphaLock(Canvas canvas, UserActionDrawing action, void Function() draw) {
    if (!action.alphaLocked) {
      draw();
      return;
    }
    final Rect? bounds = estimateActionBounds(
      action,
    )?.intersect(Offset.zero & size).intersect(canvas.getLocalClipBounds());
    if (bounds == null || bounds.isEmpty) {
      return;
    }
    canvas.saveLayer(bounds, Paint()..blendMode = ui.BlendMode.srcATop);
    draw();
    canvas.restore();
  }

  /// Draws [userAction] onto [canvas] using the matching draw helper.
  ///
  /// Dispatches on the sealed action variant, so each branch reads exactly the
  /// payload its variant guarantees — no nullable re-checks, and the compiler
  /// flags any new variant that is not handled here.
  void _drawAction(Canvas canvas, UserActionDrawing userAction) {
    switch (userAction) {
      case StrokeAction():
        _renderStrokeAction(canvas, userAction, userAction.positions, userAction.pressures);

      case RegionAction():
        applyAction(
          canvas,
          userAction.clipPath,
          (Canvas theCanvasToUse) => renderRegion(
            theCanvasToUse,
            userAction.path,
            userAction.fillColor,
            userAction.gradient,
            userAction.halftoneFill,
            hatchPattern: userAction.hatchPattern,
          ),
        );

      case CutAction():
        renderRegionErase(canvas, userAction.path);

      case ImageAction():
        _renderImageAction(canvas, userAction);

      case TextAction():
        applyAction(
          canvas,
          userAction.clipPath,
          (Canvas theCanvasToUse) => renderText(theCanvasToUse, userAction.textObject),
        );

      case NonRenderingAction():
        // Paint bucket commits as a RegionAction; the selector renders through
        // the selection overlay. Nothing to draw here.
        break;
    }
  }

  /// Renders a [StrokeAction] over [points], which is the whole stroke or the
  /// unrendered tail of one, once per symmetry copy. [pressures] are the
  /// per-point pressures of [points] for a Brush stroke (null for none).
  void _renderStrokeAction(Canvas canvas, StrokeAction action, List<Offset> points, [List<double>? pressures]) {
    final void Function(Canvas)? draw = _strokeDrawer(action, points, pressures);
    if (draw == null) {
      return;
    }
    // The selection clip stays in canvas space: every copy is clipped by it.
    applyAction(canvas, action.clipPath, (Canvas target) => paintWithSymmetry(target, action.symmetry, draw));
  }

  /// The draw call that renders [action] over [points], or null for record
  /// types that are not stroke-rendered (they arrive as their own variants).
  void Function(Canvas)? _strokeDrawer(StrokeAction action, List<Offset> points, List<double>? pressures) {
    final MyBrush brush = action.brush;
    // Shape strokes are always constructed with a fill; falling back to the
    // brush color keeps a malformed action from crashing a whole-stack replay.
    final Color fillColor = action.fillColor ?? brush.color;
    return switch (action.action) {
      ActionType.pencil => (Canvas target) => renderPencilStroke(target, points, brush),
      ActionType.eraser => (Canvas target) => renderPencilEraserStroke(target, points, brush),
      ActionType.brush => (Canvas target) => renderPath(target, points, brush, pressures: pressures),
      ActionType.line => (Canvas target) => renderLine(target, points.first, points.last, brush),
      ActionType.circle => (Canvas target) => renderCircle(target, points.first, points.last, brush, fillColor),
      ActionType.rectangle => (Canvas target) => renderRectangle(target, points.first, points.last, brush, fillColor),
      ActionType.smudge ||
      ActionType.blurBrush ||
      ActionType.fill ||
      ActionType.region ||
      ActionType.cut ||
      ActionType.image ||
      ActionType.text => null,
    };
  }

  /// Draws an [ImageAction]: a stamped image, or a committed smudge/blur patch.
  void _renderImageAction(Canvas canvas, ImageAction userAction) {
    if (userAction.action.isPixelBrush) {
      applyAction(
        canvas,
        userAction.clipPath,
        // Draw the committed patch with BlendMode.src (replace), not srcOver.
        // The patch already holds the final content for its region, so it must
        // REPLACE (including alpha, for smudge that thins transparency) rather
        // than composite. src also keeps edges opaque at any scale: replaying
        // this action under the display cache's fractional canvas.scale, a
        // clear-then-srcOver pair leaves alpha c+(1-c)² < 1 at anti-aliased
        // edges — the transparent ring that showed as a white rectangle around
        // the stroke. src gives c·1+(1-c)·1 = 1, so no seam and no separate cut.
        (Canvas theCanvasToUse) => theCanvasToUse.drawImage(
          userAction.image,
          userAction.positions.first,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..blendMode = ui.BlendMode.src,
        ),
      );
      return;
    }

    renderImage(canvas, userAction.positions.first, userAction.image);
  }
}
