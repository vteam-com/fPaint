import 'dart:async';

import 'package:flutter/foundation.dart';

/// One transient readout on the HUD overlay (brush-size ring, tolerance
/// badge, rotation angle, …): shown while it holds a value, hidden while it
/// holds none.
///
/// Every change calls the repaint callback it was created with, and redundant
/// shows and hides are dropped, so owners never hand-roll the
/// "set, then repaint; hide only if shown" pair per readout.
class HudSlot<T extends Object> {
  /// Creates a hidden slot that calls [repaint] whenever its value changes.
  HudSlot(this._repaint);

  final VoidCallback _repaint;

  T? _value;
  Timer? _lingerTimer;

  /// The value shown, or null while hidden.
  T? get value => _value;

  /// Whether the readout is shown.
  bool get isVisible => _value != null;

  /// Shows [value], replacing any value still up. With [linger] the readout
  /// hides itself once that long has passed without another show; without it
  /// the readout stays until [hide].
  void show(T value, {Duration? linger}) {
    _lingerTimer?.cancel();
    _lingerTimer = linger == null ? null : Timer(linger, hide);
    if (_value == value) {
      return;
    }
    _value = value;
    _repaint();
  }

  /// Hides the readout. Returns whether it was shown.
  bool hide() {
    _lingerTimer?.cancel();
    _lingerTimer = null;
    if (_value == null) {
      return false;
    }
    _value = null;
    _repaint();
    return true;
  }

  /// Cancels a pending linger, leaving the readout as it is.
  void dispose() {
    _lingerTimer?.cancel();
    _lingerTimer = null;
  }
}
