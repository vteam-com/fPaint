import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart' show ZLibEncoder;

/// Returns a sink that collects what it is given and, once closed, deflates
/// it at [level] with the `archive` package and passes the compressed bytes on
/// to [output]: the web build has no platform zlib.
ByteConversionSink startZlibDeflate({
  required int level,
  required ByteConversionSink output,
}) {
  return _BufferedZlibSink(level: level, output: output);
}

/// Buffers the input, then deflates it in one go on [close].
class _BufferedZlibSink extends ByteConversionSink {
  _BufferedZlibSink({required this.level, required this.output});

  /// The zlib compression level.
  final int level;

  /// Receives the compressed bytes.
  final ByteConversionSink output;

  final BytesBuilder _input = BytesBuilder(copy: true);

  @override
  void add(List<int> chunk) => _input.add(chunk);

  @override
  void close() {
    output.add(const ZLibEncoder().encodeBytes(_input.takeBytes(), level: level));
    output.close();
  }
}
