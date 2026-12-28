import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/files/file_tiff.dart';
import 'package:fpaint/files/tiff_constants.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

void main() {
  group('_encodeAscii coverage', () {
    test('exports layered TIFF when a layer name is empty', () async {
      final LayersProvider layers = LayersProvider();
      layers.clear();
      layers.size = const ui.Size(16, 12);

      final LayerProvider layer = layers.addTop(name: '');
      layer.backgroundColor = Colors.red;

      final Uint8List bytes = await convertLayersToTiff(layers);

      expect(bytes.sublist(0, 8), <int>[0x49, 0x49, 42, 0, 8, 0, 0, 0]);

      final img.TiffDecoder decoder = img.TiffDecoder();
      final img.TiffInfo? info = decoder.startDecode(bytes);
      expect(info, isNotNull);
      expect(decoder.numFrames(), 1);

      final img.IfdValue? subIfdOffsets = info!.images.first.tags[TiffConstants.tagSubIfd]?.read();
      expect(subIfdOffsets, isNotNull);
      expect(subIfdOffsets!.length, 1);

      layers.clear();
      await readTiffFileFromBytes(layers, bytes);

      expect(layers.length, 1);
      expect(layers.get(0).name, '');
    });
  });
}
