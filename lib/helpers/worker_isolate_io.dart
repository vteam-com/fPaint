import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

/// Bytes handed to a worker isolate without being copied.
///
/// Wraps a [TransferableTypedData]: sending it to another isolate moves the
/// buffer instead of copying it, which matters for full-canvas pixel buffers.
final class TransferableBytes {
  /// Wraps the bytes of [data] for the trip to another isolate.
  TransferableBytes(TypedData data) : _data = TransferableTypedData.fromList(<TypedData>[data]);

  final TransferableTypedData _data;

  /// The bytes, on the receiving side. Call it once: the buffer moves out.
  Uint8List materialize() => _data.materialize().asUint8List();
}

/// Runs [computation] in a new isolate and returns its result, as
/// [Isolate.run] does.
Future<R> runInWorkerIsolate<R>(FutureOr<R> Function() computation) => Isolate.run<R>(computation);
