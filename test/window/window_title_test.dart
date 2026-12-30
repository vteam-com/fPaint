import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/window/window_title.dart';

const MethodChannel _windowChannel = MethodChannel('com.vteam.fpaint/window');
const String _setDocumentPathMethod = 'setDocumentPath';
const String _path = '/Users/artist/Pictures/lake.ora';
const String _otherPath = '/Users/artist/Pictures/été.png';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Object?> shownPaths;
  late ShellProvider shell;
  late WindowTitle title;

  void handleCalls(Future<Object?>? Function(MethodCall call)? handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _windowChannel,
      handler,
    );
  }

  setUp(() {
    shownPaths = <Object?>[];
    handleCalls((MethodCall call) async {
      expect(call.method, _setDocumentPathMethod);
      shownPaths.add(call.arguments);
      return null;
    });
    shell = ShellProvider();
    title = WindowTitle(shell: shell);
  });

  tearDown(() {
    handleCalls(null);
    shell.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  for (final TargetPlatform platform in <TargetPlatform>[
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
  ]) {
    test('follows the loaded document on ${platform.name}', () {
      debugDefaultTargetPlatformOverride = platform;
      title.start();
      shell.loadedFileName = _path;
      shell.update();
      shell.loadedFileName = _otherPath;
      shell.update();
      shell.loadedFileName = '';
      shell.update();

      expect(shownPaths, <String>['', _path, _otherPath, '']);
    });
  }

  test('sends a path once, however often the shell notifies', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    shell.loadedFileName = _path;
    title.start();
    shell.update();
    shell.requestCanvasFit();

    expect(shownPaths, <String>[_path]);
  });

  test('stops following once disposed', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    title.start();
    title.dispose();
    shell.loadedFileName = _path;
    shell.update();

    expect(shownPaths, <String>['']);
  });

  test('leaves phones and tablets alone', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    title.start();
    shell.loadedFileName = _path;
    shell.update();

    expect(shownPaths, isEmpty);
  });

  test('a runner without the handler does no harm', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    handleCalls(null);
    title.start();
    await pumpEventQueue();

    expect(shownPaths, isEmpty);
  });
}
