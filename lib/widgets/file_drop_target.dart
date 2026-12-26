/// Opens files dragged onto the editor from the operating system.
///
/// Native builds use `desktop_drop`. Web builds, WebAssembly included, have no
/// local file paths to open and take no drops; leaving `desktop_drop` out also
/// keeps its `dbus` dependency, which needs `dart:io`, out of them.
library;

export 'package:fpaint/widgets/file_drop_target_io.dart'
    if (dart.library.js_interop) 'package:fpaint/widgets/file_drop_target_web.dart';
