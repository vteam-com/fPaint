/// The running platform's [ReleaseUpdater] and the way to quit the app.
///
/// Native builds use the desktop `AppUpdater`, which needs `dart:io`; web
/// builds, WebAssembly included, never update themselves.
library;

export 'package:fpaint/updates/platform_updater_io.dart'
    if (dart.library.js_interop) 'package:fpaint/updates/platform_updater_web.dart';
