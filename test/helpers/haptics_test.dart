import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/haptics.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:material_ui/material_ui.dart';

import 'haptic_recorder.dart';

const List<String> _tick = <String>[HapticRecorder.tick];
const List<String> _medium = <String>[HapticRecorder.medium];

void main() {
  /// Runs [action] as on [platform].
  void runOn(TargetPlatform platform, VoidCallback action) {
    debugDefaultTargetPlatformOverride = platform;
    try {
      action();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  group('performHaptic', () {
    test('plays each strength on a phone', () {
      final HapticRecorder haptics = HapticRecorder();

      runOn(TargetPlatform.iOS, () => HapticStrength.values.forEach(performHaptic));

      expect(haptics.impacts, <String>[HapticRecorder.tick, HapticRecorder.light, HapticRecorder.medium]);
      expect(haptics.trackpadTaps, isEmpty);
    });

    test('taps the trackpad for every strength on macOS', () {
      final HapticRecorder haptics = HapticRecorder();

      runOn(TargetPlatform.macOS, () => HapticStrength.values.forEach(performHaptic));

      expect(haptics.trackpadTaps, hasLength(HapticStrength.values.length));
      expect(haptics.impacts, isEmpty);
    });

    test('a Mac without a haptic handler changes nothing', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      // An escaped MissingPluginException would fail the test.
      runOn(TargetPlatform.macOS, () => performHaptic(HapticStrength.medium));
      await pumpEventQueue();
    });
  });

  group('while dragging', () {
    test('a tolerance, scale or rotation step ticks only when it is crossed', () {
      final HapticRecorder haptics = HapticRecorder();

      triggerWandToleranceHaptic(6, 7);
      triggerScaleSnapHaptic(101, 124);
      triggerRotationSnapHaptic(1, 44);
      expect(haptics.impacts, isEmpty);

      triggerWandToleranceHaptic(4, 9);
      expect(haptics.impacts, _tick);
      triggerScaleSnapHaptic(124, 126);
      expect(haptics.impacts, haptics.times(HapticRecorder.tick, 2));
      triggerRotationSnapHaptic(44, 46);
      expect(haptics.impacts, haptics.times(HapticRecorder.tick, 3));
    });

    test('a selection buzzes as it becomes square', () {
      final HapticRecorder haptics = HapticRecorder();

      triggerSquareSnapHaptic(const Rect.fromLTWH(0, 0, 30, 20), const Rect.fromLTWH(0, 0, 25, 20));
      expect(haptics.impacts, isEmpty);
      triggerSquareSnapHaptic(const Rect.fromLTWH(0, 0, 25, 20), const Rect.fromLTWH(0, 0, 20, 20));
      expect(haptics.impacts, _medium);
    });

    test('an angle buzzes as it lands on a step, not while it rests there', () {
      final HapticRecorder haptics = HapticRecorder();
      void turn(double from, double to) =>
          triggerAngleSnapHaptic(degreesToRadians(from), degreesToRadians(to), snapIntervalDegrees: 45);

      turn(30, 40);
      turn(45, 45);
      turn(45, 50);
      expect(haptics.impacts, isEmpty);
      turn(40, 45);
      expect(haptics.impacts, _medium);
    });

    test('a point buzzes as either coordinate meets the target', () {
      final HapticRecorder haptics = HapticRecorder();
      const Offset target = Offset(50, 50);

      triggerPointSnapHaptic(const Offset(10, 10), const Offset(20, 20), target);
      triggerPointSnapHaptic(const Offset(50, 10), const Offset(50, 20), target);
      triggerPointSnapHaptic(target, const Offset(20, 20), target);
      expect(haptics.impacts, isEmpty);

      triggerPointSnapHaptic(const Offset(10, 10), const Offset(50, 20), target);
      expect(haptics.impacts, _medium);
      triggerPointSnapHaptic(const Offset(50, 20), target, target);
      expect(haptics.impacts, haptics.times(HapticRecorder.medium, 2));
    });
  });
}
