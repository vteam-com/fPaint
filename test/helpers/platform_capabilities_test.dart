import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/platform_capabilities.dart';

void main() {
  test('finger taps everywhere a touchscreen may exist, never on a Mac', () {
    expect(supportsFingerTapGesturesFor(TargetPlatform.macOS, isWeb: false), isFalse);
    expect(supportsFingerTapGesturesFor(TargetPlatform.macOS, isWeb: true), isTrue);
    for (final TargetPlatform platform in <TargetPlatform>[
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      expect(supportsFingerTapGesturesFor(platform, isWeb: false), isTrue, reason: '$platform');
    }
    expect(supportsFingerTapGestures, supportsFingerTapGesturesFor(defaultTargetPlatform));
  });
}
