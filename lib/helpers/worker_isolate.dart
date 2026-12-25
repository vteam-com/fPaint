/// Runs CPU-heavy work off the UI isolate where the platform has isolates.
///
/// Native builds run it in a worker isolate and hand it large buffers without
/// copying them. Web builds have no isolates, and their WebAssembly runtime has
/// no `dart:isolate` at all, so they run the work in place.
library;

export 'package:fpaint/helpers/worker_isolate_io.dart'
    if (dart.library.js_interop) 'package:fpaint/helpers/worker_isolate_web.dart';
