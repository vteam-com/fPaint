import 'dart:typed_data';

import 'package:fpaint/files/local_file_system.dart';

const String _noLocalFileSystem = 'The web build has no local file system';

/// The web build's local file system, which holds no files.
const LocalFileSystem localFileSystem = _WebLocalFileSystem();

/// Reports that no file exists, and refuses to read one.
final class _WebLocalFileSystem implements LocalFileSystem {
  const _WebLocalFileSystem();

  @override
  Future<Uint8List> readBytes(String path) async => throw UnsupportedError(_noLocalFileSystem);

  @override
  Future<bool> exists(String path) async => false;

  @override
  Future<DateTime> lastModified(String path) async => throw UnsupportedError(_noLocalFileSystem);
}
