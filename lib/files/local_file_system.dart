import 'dart:typed_data';

/// Reads files on the local file system by path.
///
/// Native builds have one; web builds, WebAssembly included, only open files
/// from bytes the browser hands over. `local_file.dart` provides the running
/// platform's implementation as `localFileSystem`.
abstract interface class LocalFileSystem {
  /// The bytes of the file at [path].
  Future<Uint8List> readBytes(String path);

  /// Whether a file exists at [path].
  Future<bool> exists(String path);

  /// When the file at [path] last changed.
  Future<DateTime> lastModified(String path);
}
