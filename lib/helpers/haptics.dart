import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';

/// How firm a haptic feels, chosen by what it confirms. The Haptics section of
/// UX.md lists which interaction gets which.
enum HapticStrength {
  /// One notch passed while dragging.
  tick,

  /// A small action done, or the end of a slider's travel.
  light,

  /// Something caught: a snap, a held row, a menu opening under the finger.
  medium,
}

/// Platform channel for macOS trackpad haptic feedback.
const MethodChannel _macOSHapticChannel = MethodChannel('com.vteam.fpaint/haptic');

/// The channel's one method: the trackpad's alignment tap.
const String _macOSHapticMethod = 'hapticAlignment';

/// Plays a haptic of [strength] where the device can: a phone's motor, or a
/// Mac's Force Touch trackpad, which has a single strength.
///
/// Every haptic goes through here, because Flutter's own [HapticFeedback] does
/// nothing on macOS.
///
/// A haptic is cosmetic, and a gesture that cannot buzz must still work. The
/// macOS call is therefore fire-and-forget *with* its failure swallowed — the
/// invocation returns a Future, and letting that escape unawaited turned a host
/// with no haptic handler registered (an engine still starting up, or a Runner
/// built before the handler existed) into a stream of unhandled
/// [MissingPluginException]s logged on every notch of every drag.
///
/// The platform test uses [defaultTargetPlatform] rather than `dart:io`'s
/// `Platform`, which throws on web; a browser on a Mac takes the
/// [HapticFeedback] path, a harmless no-op there.
void performHaptic(HapticStrength strength) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
    unawaited(
      _macOSHapticChannel
          .invokeMethod<void>(_macOSHapticMethod)
          // Nothing to retry or report: the gesture it accompanies is unaffected.
          .catchError((Object _) {}),
    );
    return;
  }
  unawaited(
    switch (strength) {
      HapticStrength.tick => HapticFeedback.selectionClick(),
      HapticStrength.light => HapticFeedback.lightImpact(),
      HapticStrength.medium => HapticFeedback.mediumImpact(),
    },
  );
}

/// Buzzes when a turn from [previousRadians] to [currentRadians] lands on a
/// multiple of [snapIntervalDegrees], and stays quiet while it rests there.
void triggerAngleSnapHaptic(
  double previousRadians,
  double currentRadians, {
  required double snapIntervalDegrees,
}) {
  if (landsOnSnapAngle(previousRadians, currentRadians, snapIntervalDegrees: snapIntervalDegrees)) {
    performHaptic(HapticStrength.medium);
  }
}

/// Buzzes when a drag from [previous] to [current] brings either coordinate
/// onto [target]'s, as when a centre catches a midline.
void triggerPointSnapHaptic(Offset previous, Offset current, Offset target) {
  if ((previous.dx != target.dx && current.dx == target.dx) || (previous.dy != target.dy && current.dy == target.dy)) {
    performHaptic(HapticStrength.medium);
  }
}

/// Ticks when the cumulative rotation crosses any multiple of
/// [AppMath.rotationSnapInterval] degrees.
///
/// [previousDegrees] is the rotation before the latest delta was applied.
/// [currentDegrees] is the rotation after.
void triggerRotationSnapHaptic(
  double previousDegrees,
  double currentDegrees,
) {
  if (_crossesSnapInterval(previousDegrees, currentDegrees, AppMath.rotationSnapInterval)) {
    performHaptic(HapticStrength.tick);
  }
}

/// Ticks when the cumulative scale crosses any multiple of
/// [AppMath.scaleSnapInterval] percent.
///
/// [previousPercent] is the scale percentage before the latest factor was applied.
/// [currentPercent] is the scale percentage after.
void triggerScaleSnapHaptic(
  double previousPercent,
  double currentPercent,
) {
  if (_crossesSnapInterval(previousPercent, currentPercent, AppMath.scaleSnapInterval)) {
    performHaptic(HapticStrength.tick);
  }
}

/// Whether [previous] and [current] fall in different [interval]-wide snap
/// buckets (floored towards −∞), i.e. a multiple of [interval] was crossed.
bool _crossesSnapInterval(double previous, double current, double interval) {
  return (previous / interval).floor() != (current / interval).floor();
}

/// Buzzes when the selection crosses the perfect-square boundary
/// (width == height).
///
/// Triggers when the sign of `width − height` changes between
/// [previousBounds] and [currentBounds].
void triggerSquareSnapHaptic(
  Rect previousBounds,
  Rect currentBounds,
) {
  final double prevDiff = previousBounds.width - previousBounds.height;
  final double currDiff = currentBounds.width - currentBounds.height;

  // Crossed zero in either direction, or just arrived at zero.
  if ((prevDiff > 0 && currDiff <= 0) || (prevDiff < 0 && currDiff >= 0)) {
    performHaptic(HapticStrength.medium);
  }
}

/// Ticks when the Edge Detection wand tolerance crosses a multiple of
/// [AppMath.wandToleranceSnapInterval] while dragging, so the drag feels
/// notched without buzzing on every single unit.
void triggerWandToleranceHaptic(
  int previousTolerance,
  int currentTolerance,
) {
  const int interval = AppMath.wandToleranceSnapInterval;
  if ((previousTolerance ~/ interval) != (currentTolerance ~/ interval)) {
    performHaptic(HapticStrength.tick);
  }
}
