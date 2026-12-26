/// Streams bytes through a zlib deflater.
///
/// Native builds use the platform's zlib from `dart:io`, chunk by chunk. Web
/// builds, WebAssembly included, have no `dart:io` and deflate with the
/// `archive` package instead.
library;

export 'package:fpaint/files/zlib_deflate_io.dart'
    if (dart.library.js_interop) 'package:fpaint/files/zlib_deflate_web.dart';
