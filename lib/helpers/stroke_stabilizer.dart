import 'dart:ui';

/// StreamLine: a "pulled string" stroke stabilizer.
///
/// The stroke tip is tied to the pointer by a string of length `radius`. While
/// the pointer moves inside that circle the tip stays put, so hand jitter never
/// reaches the canvas; once the pointer pulls the string taut the tip follows
/// along the string's direction. The result is smooth, deliberate lines with a
/// mouse, trackpad, finger or pen, at O(1) cost per input sample.
///
/// On lift the stroke catches up to where the pointer actually was (as
/// Procreate's StreamLine does), so it always ends where the artist let go.
class StrokeStabilizer {
  /// Where the stroke tip currently is, or null when no stroke is active.
  Offset? _tip;

  /// The latest raw pointer position fed to [follow].
  Offset? _lastRaw;

  /// Whether a stroke is being stabilized.
  bool get isActive => _tip != null;

  /// Starts stabilizing a stroke that begins at [position].
  void begin(Offset position) {
    _tip = position;
    _lastRaw = position;
  }

  /// Feeds the raw pointer [position] and returns where the stroke tip moved
  /// to, or null when the pointer is still slack inside the string.
  ///
  /// A non-positive [radius] disables stabilization: every sample passes
  /// through unchanged.
  Offset? follow(Offset position, {required double radius}) {
    _lastRaw = position;
    final Offset? tip = _tip;
    if (tip == null || radius <= 0) {
      _tip = position;
      return position;
    }
    final Offset pull = position - tip;
    final double distance = pull.distance;
    if (distance <= radius) {
      return null;
    }
    final Offset next = tip + pull * ((distance - radius) / distance);
    _tip = next;
    return next;
  }

  /// The raw position the stroke still trails behind, or null when the tip
  /// already sits on the pointer (or no stroke is active).
  Offset? get pendingCatchUp {
    final Offset? tip = _tip;
    final Offset? lastRaw = _lastRaw;
    if (tip == null || lastRaw == null || tip == lastRaw) {
      return null;
    }
    return lastRaw;
  }

  /// Ends the stroke and returns [pendingCatchUp]: where the stroke still has
  /// to reach so it ends under the pointer.
  Offset? finish() {
    final Offset? catchUp = pendingCatchUp;
    reset();
    return catchUp;
  }

  /// Drops the active stroke without catching up (a cancelled gesture).
  void reset() {
    _tip = null;
    _lastRaw = null;
  }
}
