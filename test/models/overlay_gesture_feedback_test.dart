import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/overlay_gesture_feedback.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OverlayGestureFeedback', () {
    test('starts hidden at the neutral values', () {
      final OverlayGestureFeedback feedback = OverlayGestureFeedback();

      expect(feedback.kind, OverlayFeedbackKind.none);
      expect(feedback.isVisible, isFalse);
      expect(feedback.scalePercent, AppMath.percentScale);
      expect(feedback.rotationDegrees, 0);
    });

    test('accumulates a scale readout, starting one when none is shown', () {
      final OverlayGestureFeedback feedback = OverlayGestureFeedback();

      feedback.addScale(2);
      feedback.addScale(1.5);

      expect(feedback.isScaleVisible, isTrue);
      expect(feedback.scalePercent, AppMath.percentScale * 3);
    });

    test('switching readouts restarts the values; end hides and resets', () {
      final OverlayGestureFeedback feedback = OverlayGestureFeedback();
      feedback.addScale(2);

      feedback.addRotation(math.pi / 2);

      expect(feedback.isRotationVisible, isTrue);
      expect(feedback.isScaleVisible, isFalse);
      expect(feedback.scalePercent, AppMath.percentScale);
      expect(feedback.rotationDegrees, closeTo(90, 1e-9));

      feedback.end();
      expect(feedback.isVisible, isFalse);
      expect(feedback.rotationDegrees, 0);
    });
  });
}
