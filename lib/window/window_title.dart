import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fpaint/helpers/platform_capabilities.dart';
import 'package:fpaint/providers/shell_provider.dart';

const String _channelName = 'com.vteam.fpaint/window';
const String _setDocumentPathMethod = 'setDocumentPath';
const MethodChannel _channel = MethodChannel(_channelName);

/// Keeps the title bar of the desktop app's window on the full path of the
/// loaded document.
///
/// The runners own the window, so each is sent the path and sets the title
/// itself; an empty path brings back the app name. Belongs to the standalone
/// app: an embedded editor never touches its host's window.
class WindowTitle {
  /// Creates a title that follows [shell]'s loaded file once [start]ed.
  WindowTitle({required this.shell});

  /// Holds the path of the loaded document.
  final ShellProvider shell;

  String? _shownPath;

  /// Whether this platform has a window title to set. A browser tab does not
  /// count: the web build never learns a document's path.
  static bool get isSupported => !kIsWeb && isDesktopPlatform;

  /// Shows the loaded document's path, now and whenever it changes.
  void start() {
    if (!isSupported) {
      return;
    }
    shell.addListener(_showPath);
    _showPath();
  }

  /// Stops following the loaded document.
  void dispose() {
    shell.removeListener(_showPath);
  }

  /// Sends the path to the runner when it changed: [shell] also notifies for
  /// every layout change.
  void _showPath() {
    final String path = shell.loadedFileName.trim();
    if (path == _shownPath) {
      return;
    }
    _shownPath = path;
    unawaited(
      _channel
          .invokeMethod<void>(_setDocumentPathMethod, path)
          // The title is cosmetic: a runner without the handler keeps its own.
          .catchError((Object _) {}),
    );
  }
}
