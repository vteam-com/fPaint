import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/stale_request_guard.dart';

void main() {
  group('StaleRequestGuard', () {
    test('a newer request stales the older ticket', () {
      final StaleRequestGuard guard = StaleRequestGuard();
      final int first = guard.begin();
      expect(guard.isCurrent(first), isTrue);

      final int second = guard.begin();

      expect(guard.isCurrent(first), isFalse);
      expect(guard.isCurrent(second), isTrue);
      expect(guard.current, second);
    });

    test('invalidate stales every outstanding ticket', () {
      final StaleRequestGuard guard = StaleRequestGuard();
      final int ticket = guard.current;

      guard.invalidate();

      expect(guard.isCurrent(ticket), isFalse);
    });

    test('reading the current ticket does not supersede it', () {
      final StaleRequestGuard guard = StaleRequestGuard();
      final int started = guard.begin();

      expect(guard.current, started);
      expect(guard.isCurrent(started), isTrue);
    });
  });
}
