import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/models/hatch_pattern.dart';
import 'package:fpaint/models/saved_brush.dart';

const HatchPattern _hatch = HatchPattern(angleDegrees: 30, spacing: 12, lineWidth: 3);
const HatchMarks _marks = HatchMarks(angleDegrees: 60, spacing: 9, length: 40, taperPercent: 20, curvePercent: -10);
const SavedBrush _inker = SavedBrush(
  name: 'Inker',
  size: 4.5,
  style: BrushStyle.hatch,
  streamLine: 0.4,
  hatch: _hatch,
  marks: _marks,
);

void main() {
  test('a saved brush survives being stored', () {
    final SavedBrush restored = SavedBrush.decode(_inker.encode())!;

    expect(restored.name, _inker.name);
    expect(restored.size, _inker.size);
    expect(restored.style, _inker.style);
    expect(restored.streamLine, _inker.streamLine);
    expect(restored.hatch, _hatch);
    expect(restored.marks, _marks);
  });

  test('text that holds no brush decodes to null', () {
    expect(SavedBrush.decode('damaged'), isNull);
    expect(SavedBrush.decode('{"name": "Inker"}'), isNull, reason: 'no style');
    expect(SavedBrush.decode('{"name": "Inker", "style": "fromTheFuture"}'), isNull);
    expect(SavedBrush.decode('{"style": "soft"}'), isNull, reason: 'no name');
  });

  test('stored hatch settings out of range are brought back into it', () {
    final HatchPattern hatch = HatchPattern.fromJson(const <String, Object?>{'spacing': 100000});
    expect(hatch.spacing, AppHatch.maxSpacing);
    final HatchMarks marks = HatchMarks.fromJson(const <String, Object?>{'length': 100000});
    expect(marks.length, AppHatchMarks.maxLength);
  });

  test('renaming keeps everything else', () {
    final SavedBrush renamed = _inker.renamed('Liner');
    expect(renamed.name, 'Liner');
    expect(renamed.paintsLike(_inker), isTrue);
  });

  test('hatch settings tell brushes apart only when the style uses them', () {
    const SavedBrush plain = SavedBrush(name: 'a', size: 5);
    expect(plain.paintsLike(const SavedBrush(name: 'b', size: 5, hatch: _hatch, marks: _marks)), isTrue);
    expect(plain.paintsLike(const SavedBrush(name: 'a', size: 6)), isFalse);
    expect(
      _inker.paintsLike(const SavedBrush(name: 'Inker', size: 4.5, style: BrushStyle.hatch, streamLine: 0.4)),
      isFalse,
    );
    const SavedBrush feathering = SavedBrush(name: 'c', size: 5, style: BrushStyle.hatchMarks);
    expect(
      feathering.paintsLike(const SavedBrush(name: 'c', size: 5, style: BrushStyle.hatchMarks, marks: _marks)),
      isFalse,
    );
  });
}
