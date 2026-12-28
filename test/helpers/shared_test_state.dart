import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/render_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resets the process-wide state one test file can leave behind for another.
///
/// `tool/test.sh` runs several test files in one process and calls this before
/// each of them, so a file starts as it would in a process of its own.
Future<void> resetSharedTestState() async {
  clearSessionClipboardImage();
  SharedPreferences.setMockInitialValues(<String, Object>{});
  // Generated once per process. Started from a widget test's fake clock they
  // would never finish, and every later test awaiting them would hang.
  for (final BrushStyle style in BrushStyle.values) {
    await prewarmBrushStyleTextures(style);
  }
}
