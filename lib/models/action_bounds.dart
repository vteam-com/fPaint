import 'dart:ui' as ui;

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/draw_path_helper.dart';
import 'package:fpaint/models/render_helper.dart';
import 'package:fpaint/models/user_action_drawing.dart';

/// Returns bounds [action] is sure to paint within, covering every symmetry
/// copy of a stroke, or null when it paints nothing.
///
/// Deliberately conservative: storage crops to these bounds, and an
/// alpha-locked action is composited inside them.
ui.Rect? estimateActionBounds(UserActionDrawing action) {
  final ui.Rect? bounds = _estimateOwnBounds(action);
  if (bounds != null && action is StrokeAction) {
    return action.symmetry?.expandBounds(bounds) ?? bounds;
  }
  return bounds;
}

/// The bounds of [action] as drawn once, before any symmetry copies.
ui.Rect? _estimateOwnBounds(UserActionDrawing action) {
  switch (action.action) {
    case ActionType.pencil:
    case ActionType.brush:
    case ActionType.eraser:
    case ActionType.line:
      final MyBrush? brush = action.brush;
      if (brush == null) {
        return null;
      }
      return boundsOfPoints(action.positions)?.inflate(brushStrokeOutset(brush));

    case ActionType.circle:
    case ActionType.rectangle:
      final MyBrush? brush = action.brush;
      if (brush == null || action.positions.isEmpty) {
        return null;
      }
      final ui.Offset start = action.positions.first;
      final ui.Offset end = action.positions.length > AppMath.one ? action.positions.last : action.positions.first;
      return ui.Rect.fromPoints(start, end).inflate(brushStrokeOutset(brush));

    case ActionType.region:
    case ActionType.cut:
      return action.path?.getBounds();

    case ActionType.image:
    case ActionType.smudge:
    case ActionType.blurBrush:
      final ui.Image? image = action.image;
      if (image == null || action.positions.isEmpty) {
        return null;
      }
      final ui.Offset origin = action.positions.first;
      return ui.Rect.fromLTWH(
        origin.dx,
        origin.dy,
        image.width.toDouble(),
        image.height.toDouble(),
      );

    case ActionType.text:
      return action.textObject?.getBounds();

    case ActionType.fill:
      return null;
  }
}
