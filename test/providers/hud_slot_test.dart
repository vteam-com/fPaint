import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/providers/hud_slot.dart';

const Duration _linger = Duration(milliseconds: 300);

void main() {
  group('HudSlot', () {
    test('repaints on each change and drops redundant shows and hides', () {
      int repaints = 0;
      final HudSlot<int> slot = HudSlot<int>(() => repaints++);

      expect(slot.isVisible, isFalse);
      expect(slot.hide(), isFalse);
      expect(repaints, 0);

      slot.show(1);
      slot.show(1);
      expect(slot.value, 1);
      expect(repaints, 1);

      slot.show(2);
      expect(repaints, 2);

      expect(slot.hide(), isTrue);
      expect(slot.value, isNull);
      expect(repaints, 3);
    });

    // testWidgets runs timers on a fake clock that tester.pump advances.
    testWidgets('a lingering show hides itself unless shown again', (WidgetTester tester) async {
      int repaints = 0;
      final HudSlot<int> slot = HudSlot<int>(() => repaints++);

      slot.show(1, linger: _linger);
      await tester.pump(_linger ~/ 2);
      // Showing again restarts the linger.
      slot.show(2, linger: _linger);
      await tester.pump(_linger ~/ 2);
      expect(slot.isVisible, isTrue);

      await tester.pump(_linger);
      expect(slot.isVisible, isFalse);
      expect(repaints, 3);
    });

    testWidgets('a plain show cancels a pending linger', (WidgetTester tester) async {
      final HudSlot<int> slot = HudSlot<int>(() {});

      slot.show(1, linger: _linger);
      slot.show(1);
      await tester.pump(_linger * 2);

      expect(slot.value, 1);
    });

    testWidgets('dispose cancels the linger', (WidgetTester tester) async {
      int repaints = 0;
      final HudSlot<int> slot = HudSlot<int>(() => repaints++);

      slot.show(1, linger: _linger);
      slot.dispose();
      await tester.pump(_linger * 2);

      expect(slot.isVisible, isTrue);
      expect(repaints, 1);
    });
  });
}
