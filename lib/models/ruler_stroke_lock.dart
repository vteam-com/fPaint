import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The ruler edge one stroke is locked to: an infinite line in canvas space
/// that every point of the stroke is projected onto.
///
/// Captured when the stroke starts beside the ruler, so moving or turning the
/// ruler later never bends a stroke already on the canvas, and the stroke may
/// run on past the ruler's ends along the same line.
@immutable
class RulerStrokeLock {
  /// Creates a lock onto the line through [origin] heading along the unit
  /// vector [direction].
  const RulerStrokeLock({required this.origin, required this.direction});

  /// The unit direction of the edge, in canvas space.
  final Offset direction;

  /// A point on the edge, in canvas space.
  final Offset origin;

  /// The point of the edge closest to [canvasPoint].
  Offset project(Offset canvasPoint) {
    final Offset fromOrigin = canvasPoint - origin;
    final double along = fromOrigin.dx * direction.dx + fromOrigin.dy * direction.dy;
    return origin + direction * along;
  }
}
