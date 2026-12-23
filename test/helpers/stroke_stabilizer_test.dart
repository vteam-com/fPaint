import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/stroke_stabilizer.dart';

void main() {
  test('with no radius every sample passes through unchanged', () {
    final StrokeStabilizer stabilizer = StrokeStabilizer()..begin(Offset.zero);
    expect(stabilizer.follow(const Offset(3, 4), radius: 0), const Offset(3, 4));
    expect(stabilizer.finish(), isNull, reason: 'the tip already sits on the pointer');
  });

  test('jitter inside the string never moves the tip', () {
    final StrokeStabilizer stabilizer = StrokeStabilizer()..begin(const Offset(100, 100));
    expect(stabilizer.follow(const Offset(104, 97), radius: 10), isNull);
    expect(stabilizer.follow(const Offset(96, 103), radius: 10), isNull);
    expect(stabilizer.isActive, isTrue);
  });

  test('a taut string drags the tip along, one radius behind the pointer', () {
    final StrokeStabilizer stabilizer = StrokeStabilizer()..begin(Offset.zero);
    final Offset tip = stabilizer.follow(const Offset(30, 0), radius: 10)!;
    expect(tip, const Offset(20, 0));
    final Offset next = stabilizer.follow(const Offset(30, 25), radius: 10)!;
    expect((const Offset(30, 25) - next).distance, closeTo(10, 1e-9));
  });

  test('lifting catches the stroke up to where the pointer was', () {
    final StrokeStabilizer stabilizer = StrokeStabilizer()..begin(Offset.zero);
    stabilizer.follow(const Offset(30, 0), radius: 10);
    expect(stabilizer.finish(), const Offset(30, 0));
    expect(stabilizer.isActive, isFalse);
    expect(stabilizer.finish(), isNull);
  });

  test('a reset stroke does not catch up', () {
    final StrokeStabilizer stabilizer = StrokeStabilizer()..begin(Offset.zero);
    stabilizer.follow(const Offset(30, 0), radius: 10);
    stabilizer.reset();
    expect(stabilizer.finish(), isNull);
  });

  test('following without a started stroke passes the sample through', () {
    final StrokeStabilizer stabilizer = StrokeStabilizer();
    expect(stabilizer.follow(const Offset(5, 5), radius: 10), const Offset(5, 5));
  });
}
