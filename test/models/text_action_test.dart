import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/models/text_object.dart';
import 'package:fpaint/models/user_action_drawing.dart';

void main() {
  group('TextAction.copyWith coverage', () {
    test('copyWith keeps the values it is not given', () {
      final TextAction original = TextAction(
        positions: <Offset>[const Offset(1, 2)],
        textObject: TextObject(text: 'Text', position: Offset.zero, color: const Color(0xFF2196F3), size: 1.0),
        clipPath: Path(),
      );
      final UserActionDrawing copy = original.copyWith();
      expect(copy, isA<TextAction>());
      expect(copy.positions, original.positions);
      expect(copy.textObject, original.textObject);
      expect(copy.clipPath, original.clipPath);
    });
    test('copyWith takes the values it is given', () {
      final TextObject textObject = TextObject(
        text: 'Text',
        position: Offset.zero,
        color: const Color(0xFF2196F3),
        size: 1.0,
      );
      final Path clipPath = Path();
      final UserActionDrawing copy =
          TextAction(
            positions: <Offset>[const Offset(1, 2)],
            textObject: TextObject(text: 'Text', position: Offset.zero, color: const Color(0xFF2196F3), size: 1.0),
            clipPath: Path(),
          ).copyWith(
            positions: <Offset>[const Offset(3, 4)],
            textObject: textObject,
            clipPath: clipPath,
          );
      expect(copy.positions, <Offset>[const Offset(3, 4)]);
      expect(copy.textObject, textObject);
      expect(copy.clipPath, clipPath);
    });
  });
}
