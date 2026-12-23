import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/multi_finger_tap_detector.dart';

const Duration _t0 = Duration(milliseconds: 1000);
const Duration _quick = Duration(milliseconds: 1120);

void main() {
  test('a quick two-finger tap reports two fingers on the last lift', () {
    final MultiFingerTapDetector detector = MultiFingerTapDetector()
      ..down(1, const Offset(10, 10), _t0)
      ..down(2, const Offset(80, 10), _t0);
    expect(detector.up(1, _quick), 0, reason: 'a finger is still down');
    expect(detector.up(2, _quick), AppDrawingAssist.undoTapFingers);
  });

  test('a quick three-finger tap reports three fingers', () {
    final MultiFingerTapDetector detector = MultiFingerTapDetector()
      ..down(1, const Offset(10, 10), _t0)
      ..down(2, const Offset(50, 10), _t0)
      ..down(3, const Offset(90, 10), _t0);
    detector
      ..up(1, _quick)
      ..up(2, _quick);
    expect(detector.up(3, _quick), AppDrawingAssist.redoTapFingers);
  });

  test('a single-finger tap is not a multi-finger tap', () {
    final MultiFingerTapDetector detector = MultiFingerTapDetector()..down(1, Offset.zero, _t0);
    expect(detector.up(1, _quick), 0);
  });

  test('a pinch that travels past the slop is not a tap', () {
    final MultiFingerTapDetector detector = MultiFingerTapDetector()
      ..down(1, Offset.zero, _t0)
      ..down(2, const Offset(100, 0), _t0)
      ..move(2, const Offset(100 + AppDrawingAssist.fingerTapSlop * 2, 0));
    detector.up(1, _quick);
    expect(detector.up(2, _quick), 0);
  });

  test('small jitter within the slop still counts', () {
    final MultiFingerTapDetector detector = MultiFingerTapDetector()
      ..down(1, Offset.zero, _t0)
      ..down(2, const Offset(100, 0), _t0)
      ..move(2, const Offset(103, 2))
      ..move(99, const Offset(500, 500));
    detector.up(1, _quick);
    expect(detector.up(2, _quick), 2);
  });

  test('a slow two-finger hold is not a tap', () {
    final MultiFingerTapDetector detector = MultiFingerTapDetector()
      ..down(1, Offset.zero, _t0)
      ..down(2, const Offset(100, 0), _t0);
    final Duration late = _t0 + AppDrawingAssist.fingerTapMaxDuration + const Duration(milliseconds: 1);
    detector.up(1, late);
    expect(detector.up(2, late), 0);
  });

  test('a cancelled gesture is not a tap, and the next gesture starts fresh', () {
    final MultiFingerTapDetector detector = MultiFingerTapDetector()
      ..down(1, Offset.zero, _t0)
      ..down(2, const Offset(100, 0), _t0)
      ..cancel();
    detector.up(1, _quick);
    expect(detector.up(2, _quick), 0);

    detector
      ..down(3, Offset.zero, _t0)
      ..down(4, const Offset(100, 0), _t0);
    detector.up(3, _quick);
    expect(detector.up(4, _quick), 2);
  });

  test('an unknown pointer lifting is ignored', () {
    expect(MultiFingerTapDetector().up(7, _quick), 0);
  });
}
