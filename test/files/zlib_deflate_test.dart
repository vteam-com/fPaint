import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/files/zlib_deflate_io.dart' as native;
import 'package:fpaint/files/zlib_deflate_web.dart' as web;

const int _level = 6;
const int _inputLength = 4096;
const int _byteRange = 7;
const int _firstChunkEnd = 1000;

/// Compressible bytes: a short repeating pattern.
final Uint8List _input = Uint8List.fromList(List<int>.generate(_inputLength, (int i) => i % _byteRange));

typedef _DeflateStarter = ByteConversionSink Function({required int level, required ByteConversionSink output});

/// Deflates [_input] in two slices through [start] and returns the output.
Uint8List _deflate(_DeflateStarter start) {
  final BytesBuilder compressed = BytesBuilder();
  final ByteConversionSink sink = start(
    level: _level,
    output: ByteConversionSink.withCallback((List<int> bytes) => compressed.add(bytes)),
  );
  sink.addSlice(_input, 0, _firstChunkEnd, false);
  sink.addSlice(_input, _firstChunkEnd, _input.length, false);
  sink.close();
  return compressed.takeBytes();
}

void main() {
  test('the native deflater writes a zlib stream that inflates back', () {
    final Uint8List compressed = _deflate(native.startZlibDeflate);
    expect(compressed.length, lessThan(_input.length));
    expect(zlib.decode(compressed), _input);
  });

  test('the web deflater writes a zlib stream that inflates back', () {
    final Uint8List compressed = _deflate(web.startZlibDeflate);
    expect(compressed.length, lessThan(_input.length));
    expect(zlib.decode(compressed), _input);
  });
}
