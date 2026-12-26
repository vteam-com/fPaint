import 'dart:convert';
import 'dart:io';

/// Returns a sink that deflates what it is given at [level] with the
/// platform's zlib and passes the compressed bytes on to [output].
ByteConversionSink startZlibDeflate({
  required int level,
  required ByteConversionSink output,
}) {
  return ZLibEncoder(level: level).startChunkedConversion(output);
}
