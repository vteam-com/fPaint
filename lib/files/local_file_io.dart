import 'dart:io';
import 'dart:typed_data';

import 'package:fpaint/files/local_file_system.dart';

/// The local file system of native builds.
const LocalFileSystem localFileSystem = _IoLocalFileSystem();

/// Reads files through `dart:io`.
final class _IoLocalFileSystem implements LocalFileSystem {
  const _IoLocalFileSystem();

  @override
  Future<Uint8List> readBytes(String path) => File(path).readAsBytes();

  @override
  Future<bool> exists(String path) => File(path).exists();

  @override
  Future<DateTime> lastModified(String path) => File(path).lastModified();
}
