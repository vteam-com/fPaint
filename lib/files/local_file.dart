/// The running platform's [LocalFileSystem], as `localFileSystem`.
///
/// Native builds read through `dart:io`. Web builds, WebAssembly included,
/// have no `dart:io` and no local files: there, no file exists.
library;

export 'package:fpaint/files/local_file_io.dart'
    if (dart.library.js_interop) 'package:fpaint/files/local_file_web.dart';
export 'package:fpaint/files/local_file_system.dart';
