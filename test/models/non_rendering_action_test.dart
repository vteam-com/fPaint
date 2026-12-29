import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/models/user_action_drawing.dart';

void main() {
  group('NonRenderingAction.copyWith coverage', () {
    test('copyWith keeps the values it is not given', () {
      final NonRenderingAction original = NonRenderingAction(
        action: ActionType.values.first,
        positions: <Offset>[const Offset(1, 2)],
        clipPath: Path(),
      );
      final UserActionDrawing copy = original.copyWith();
      expect(copy, isA<NonRenderingAction>());
      expect(copy.action, original.action);
      expect(copy.positions, original.positions);
      expect(copy.clipPath, original.clipPath);
    });
    test('copyWith takes the values it is given', () {
      final Path clipPath = Path();
      final UserActionDrawing copy =
          NonRenderingAction(
            action: ActionType.values.first,
            positions: <Offset>[const Offset(1, 2)],
            clipPath: Path(),
          ).copyWith(
            positions: <Offset>[const Offset(3, 4)],
            clipPath: clipPath,
          );
      expect(copy.positions, <Offset>[const Offset(3, 4)]);
      expect(copy.clipPath, clipPath);
    });
  });
}
