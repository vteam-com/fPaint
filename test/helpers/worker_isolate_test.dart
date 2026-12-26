import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/helpers/worker_isolate_io.dart' as native;
import 'package:fpaint/helpers/worker_isolate_web.dart' as web;

const List<int> _bytes = <int>[1, 2, 3, 4, 5, 6];
const int _viewOffset = 2;
const int _viewLength = 3;

/// A [ByteData] view of the middle of [_bytes], to check that only the view
/// travels, not its whole buffer.
ByteData _middleView() => ByteData.view(Uint8List.fromList(_bytes).buffer, _viewOffset, _viewLength);

/// Sends [data] through a native worker isolate and returns what it received.
Future<List<int>> _throughNativeWorker(TypedData data) {
  final native.TransferableBytes bytes = native.TransferableBytes(data);
  return native.runInWorkerIsolate<List<int>>(() => bytes.materialize().toList());
}

/// Sends [data] through the web build's in-place worker.
Future<List<int>> _throughWebWorker(TypedData data) {
  final web.TransferableBytes bytes = web.TransferableBytes(data);
  return web.runInWorkerIsolate<List<int>>(() => bytes.materialize().toList());
}

void main() {
  group('native worker isolate', () {
    test('hands the bytes to the worker and returns its result', () async {
      expect(await _throughNativeWorker(Uint8List.fromList(_bytes)), _bytes);
    });

    test('hands over only the bytes a view covers', () async {
      expect(await _throughNativeWorker(_middleView()), _bytes.sublist(_viewOffset, _viewOffset + _viewLength));
    });
  });

  group('web worker', () {
    test('runs the work in place on the same bytes', () async {
      expect(await _throughWebWorker(Uint8List.fromList(_bytes)), _bytes);
    });

    test('keeps only the bytes a view covers', () async {
      expect(await _throughWebWorker(_middleView()), _bytes.sublist(_viewOffset, _viewOffset + _viewLength));
    });
  });
}
