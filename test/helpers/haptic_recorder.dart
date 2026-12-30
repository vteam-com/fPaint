import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records the haptics the app asks the platform for.
class HapticRecorder {
  /// Starts recording until the end of the running test.
  HapticRecorder() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final TestDefaultBinaryMessenger messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        impacts.add(call.arguments as String);
      }
      return null;
    });
    messenger.setMockMethodCallHandler(macOSChannel, (MethodCall call) async {
      trackpadTaps.add(call.method);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(macOSChannel, null);
    });
  }

  /// What a phone plays for a tick, a light and a medium haptic.
  static const String tick = 'HapticFeedbackType.selectionClick';
  static const String light = 'HapticFeedbackType.lightImpact';
  static const String medium = 'HapticFeedbackType.mediumImpact';

  /// The channel of a Mac's trackpad.
  static const MethodChannel macOSChannel = MethodChannel('com.vteam.fpaint/haptic');

  /// The haptics asked of a phone's motor, in order.
  final List<String> impacts = <String>[];

  /// The calls made to a Mac's trackpad, in order.
  final List<String> trackpadTaps = <String>[];

  /// [count] times the haptic [impact], to compare [impacts] with.
  List<String> times(String impact, int count) => List<String>.filled(count, impact);
}
