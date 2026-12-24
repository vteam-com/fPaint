import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/app_font_loader.dart';

/// Loads the Inter font so text renders legibly in golden-file screenshots and
/// widget tests instead of showing as white boxes.
///
/// Tests run fPaint as the root package, like its own `main()`, so they
/// register the font family the same way it does.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await registerAppFont();
  await testMain();
}
