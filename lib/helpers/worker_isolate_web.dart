import 'dart:async';
import 'dart:typed_data';

/// The web build's `TransferableBytes`: the web has no isolates, so the bytes
/// stay where they are.
final class TransferableBytes {
  /// Keeps a view of the bytes of [data].
  TransferableBytes(TypedData data) : _bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

  final Uint8List _bytes;

  /// The bytes, unchanged.
  Uint8List materialize() => _bytes;
}

/// Runs [computation] in place and returns its result: the web has no
/// isolates.
Future<R> runInWorkerIsolate<R>(FutureOr<R> Function() computation) async => computation();
