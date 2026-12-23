import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:fpaint/constants/constants.dart';

/// Recognizes Procreate-style multi-finger taps (two fingers = undo, three =
/// redo) from raw touch events, alongside the canvas's pinch/pan handling.
///
/// A gesture runs from the first finger down to the last finger up. It counts
/// as a tap only when it was quick ([AppDrawingAssist.fingerTapMaxDuration]),
/// no finger travelled past [AppDrawingAssist.fingerTapSlop] (so a pinch or
/// pan never fires), and at least two fingers were down together.
///
/// Touchscreens only: a Mac trackpad never reports finger touches to apps (its
/// two-finger tap arrives as a right-click, which opens the quick menu).
class MultiFingerTapDetector {
  /// Whether this platform can have a touchscreen for finger taps. Macs have
  /// none; the web build may run on a tablet.
  static bool get isAvailable => kIsWeb || defaultTargetPlatform != TargetPlatform.macOS;

  final Map<int, Offset> _downPositions = <int, Offset>{};
  Duration? _startedAt;
  int _maxFingers = 0;
  bool _disqualified = false;

  /// Records a finger landing.
  void down(int pointer, Offset position, Duration timeStamp) {
    if (_downPositions.isEmpty) {
      _startedAt = timeStamp;
      _maxFingers = 0;
      _disqualified = false;
    }
    _downPositions[pointer] = position;
    if (_downPositions.length > _maxFingers) {
      _maxFingers = _downPositions.length;
    }
  }

  /// Records a finger moving; travelling past the slop disqualifies the tap.
  void move(int pointer, Offset position) {
    final Offset? origin = _downPositions[pointer];
    if (origin != null && (position - origin).distance > AppDrawingAssist.fingerTapSlop) {
      _disqualified = true;
    }
  }

  /// Rules the current gesture out (a pen landed, a stroke started).
  void cancel() {
    _disqualified = true;
  }

  /// Records a finger lifting. Returns the number of fingers in the tap when
  /// this was the last finger of a qualifying multi-finger tap, otherwise 0.
  int up(int pointer, Duration timeStamp) {
    if (_downPositions.remove(pointer) == null || _downPositions.isNotEmpty) {
      return AppMath.zero;
    }
    final Duration? startedAt = _startedAt;
    _startedAt = null;
    final bool isQuick = startedAt != null && timeStamp - startedAt <= AppDrawingAssist.fingerTapMaxDuration;
    if (_disqualified || !isQuick || _maxFingers < AppMath.pair) {
      return AppMath.zero;
    }
    return _maxFingers;
  }
}
