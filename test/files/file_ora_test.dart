import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/files/decoded_layer_document.dart';
import 'package:fpaint/files/decoded_raster_layer.dart';
import 'package:fpaint/files/file_operation_exception.dart';
import 'package:fpaint/files/file_ora.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xml/xml.dart';

import '../helpers/layer_pixel_test_helpers.dart';

const double _smallCanvasSide = 4;
const String _looseLayerName = 'Loose';
const String _groupedLayerName = 'Grouped';
const String _groupName = 'Folder';
const String _stackXmlEntry = 'stack.xml';
const String _stackElement = 'stack';
const String _layerElement = 'layer';
const String _nameAttribute = 'name';
const String _pngSuffix = '.png';
const String _corruptPngEntry = 'data/corrupt.png';
const String _inheritLayerName = 'Inherited';
const String _inheritVisibilityStackXml =
    '<?xml version="1.0"?><image version="0.0.1" w="4" h="4"><stack>'
    '<layer name="$_inheritLayerName" visibility="inherit" src="$_corruptPngEntry" x="0" y="0"/>'
    '</stack></image>';
const List<int> _garbageBytes = <int>[0, 1, 2, 3, 4, 5, 6, 7];

void main() {
  _oraRoundTripRegressionTests();

  test('getBlendModeFromOraCompositOp returns correct blend modes', () {
    expect(
      getBlendModeFromOraCompositOp('svg:source-over'),
      ui.BlendMode.srcOver,
    );
    expect(
      getBlendModeFromOraCompositOp('svg:src-over'),
      ui.BlendMode.srcOver,
    );
    expect(
      getBlendModeFromOraCompositOp('svg:multiply'),
      ui.BlendMode.multiply,
    );
    expect(getBlendModeFromOraCompositOp('svg:screen'), ui.BlendMode.screen);
    expect(getBlendModeFromOraCompositOp('svg:overlay'), ui.BlendMode.overlay);
    expect(getBlendModeFromOraCompositOp('svg:plus'), ui.BlendMode.plus);
    expect(getBlendModeFromOraCompositOp('svg:hue'), ui.BlendMode.hue);
    expect(
      getBlendModeFromOraCompositOp('svg:saturation'),
      ui.BlendMode.saturation,
    );
    expect(getBlendModeFromOraCompositOp('svg:color'), ui.BlendMode.color);
    expect(
      getBlendModeFromOraCompositOp('svg:luminosity'),
      ui.BlendMode.luminosity,
    );
    expect(getBlendModeFromOraCompositOp('unknown'), ui.BlendMode.srcOver);
  });

  test('readOraFileFromBytes throws for bytes that are not an ORA archive', () async {
    final LayersProvider layers = LayersProvider();

    await expectLater(
      readOraFileFromBytes(layers, Uint8List.fromList(<int>[1, 2, 3, 4])),
      throwsA(isA<OraFileException>()),
    );
  });

  test('createOraArchive creates valid archive structure', () async {
    final LayersProvider layers = LayersProvider();
    layers.size = const ui.Size(100, 100);

    final List<int> archiveData = await createOraArchive(layers);
    final Archive archive = ZipDecoder().decodeBytes(archiveData);

    expect(
      archive.files.any((ArchiveFile file) => file.name == 'mimetype'),
      true,
    );
    expect(
      archive.files.any((ArchiveFile file) => file.name == 'stack.xml'),
      true,
    );
    expect(
      archive.files.any((ArchiveFile file) => file.name == 'mergedimage.png'),
      true,
    );
    expect(
      archive.files.any((ArchiveFile file) => file.name == 'Thumbnails/thumbnail.png'),
      true,
    );

    final ArchiveFile mimetypeFile = archive.files.firstWhere((ArchiveFile f) => f.name == 'mimetype');
    final String mimetype = String.fromCharCodes(mimetypeFile.content);
    expect(mimetype, 'image/openraster');
    expect(mimetypeFile.compression, CompressionType.none);

    final ArchiveFile mergedImageFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'mergedimage.png',
    );
    expect(mergedImageFile.compression, CompressionType.none);

    final ArchiveFile firstLayerFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'data/layer-0.png',
    );
    expect(firstLayerFile.compression, CompressionType.none);
  });

  test('extractOraPreviewPngBytes returns an embedded thumbnail scaled to the thumbnail height', () async {
    final LayersProvider layers = LayersProvider();
    layers.size = const ui.Size(400, 200);

    final List<int> archiveData = await createOraArchive(layers);
    final Uint8List? previewBytes = await extractOraPreviewPngBytes(archiveData);

    expect(previewBytes, isNotNull);

    final ui.Image previewImage = await fromBytesToImage(previewBytes!);
    expect(previewImage.height, AppLayout.thumbnailMaxHeight.toInt());
    expect(previewImage.width, AppLayout.thumbnailMaxHeight.toInt() * 2);
  });

  test('createOraArchive sizes a small canvas thumbnail to the shared thumbnail height', () async {
    final LayersProvider layers = LayersProvider();
    layers.size = const ui.Size(40, 20);

    final List<int> archiveData = await createOraArchive(layers);
    final ui.Image previewImage = await fromBytesToImage((await extractOraPreviewPngBytes(archiveData))!);

    expect(previewImage.height, AppLayout.thumbnailMaxHeight.toInt());
    expect(previewImage.width, AppLayout.thumbnailMaxHeight.toInt() * 2);
  });

  test('createOraArchive can skip preview assets', () async {
    final LayersProvider layers = LayersProvider();
    layers.size = const ui.Size(100, 50);

    final List<int> archiveData = await createOraArchive(
      layers,
      includePreviews: false,
    );
    final Archive archive = ZipDecoder().decodeBytes(archiveData);

    expect(
      archive.files.any((ArchiveFile file) => file.name == 'mergedimage.png'),
      isFalse,
    );
    expect(
      archive.files.any((ArchiveFile file) => file.name == 'Thumbnails/thumbnail.png'),
      isFalse,
    );
    expect(await extractOraPreviewPngBytes(archiveData), isNull);
  });

  test('readOraFileFromBytes throws exception for invalid archive', () async {
    final LayersProvider layers = LayersProvider();
    final Uint8List invalidBytes = Uint8List.fromList(<int>[1, 2, 3, 4, 5]);

    expect(
      () => readOraFileFromBytes(layers, invalidBytes),
      throwsA(isA<OraFileException>()),
    );
  });

  test('buildLayers creates correct XML structure', () {
    final XmlBuilder builder = XmlBuilder();
    final List<Map<String, Object>> layersData = <Map<String, Object>>[
      <String, Object>{
        'name': 'test layer',
        'visibility': 'visible',
        'opacity': '1.00000',
        'composite-op': 'svg:multiply',
        'edit-locked': true,
        'src': 'data/layer-0.png',
        'x': 0,
        'y': 0,
      },
    ];

    builder.element(
      'stack',
      nest: () {
        buildLayers(builder, layersData);
      },
    );

    final XmlDocument doc = builder.buildDocument();
    final XmlElement layer = doc.findAllElements('layer').first;

    expect(layer.getAttribute('name'), 'test layer');
    expect(layer.getAttribute('visibility'), 'visible');
    expect(layer.getAttribute('opacity'), '1.00000');
    expect(layer.getAttribute('composite-op'), 'svg:multiply');
    expect(layer.getAttribute('edit-locked'), 'true');
    expect(layer.getAttribute('src'), 'data/layer-0.png');
  });

  test('createOraArchive round-trips non-default layer blend modes', () async {
    final LayersProvider exportedLayers = LayersProvider();
    exportedLayers.size = const ui.Size(100, 100);
    exportedLayers.list[0].blendMode = ui.BlendMode.plus;

    final List<int> archiveData = await createOraArchive(exportedLayers);
    final Archive archive = ZipDecoder().decodeBytes(archiveData);
    final ArchiveFile stackFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'stack.xml',
    );
    final XmlDocument xmlDoc = XmlDocument.parse(
      String.fromCharCodes(stackFile.content),
    );

    expect(
      xmlDoc.findAllElements('layer').single.getAttribute('composite-op'),
      'svg:plus',
    );

    final LayersProvider importedLayers = LayersProvider();
    await readOraFileFromBytes(
      importedLayers,
      Uint8List.fromList(archiveData),
    );

    expect(importedLayers.length, 1);
    expect(importedLayers.list[0].blendMode, ui.BlendMode.plus);
  });

  test('createOraArchive round-trips layer edit lock', () async {
    final LayersProvider exportedLayers = LayersProvider();
    exportedLayers.size = const ui.Size(100, 100);
    exportedLayers.list[0].isLocked = true;

    final List<int> archiveData = await createOraArchive(exportedLayers);
    final Archive archive = ZipDecoder().decodeBytes(archiveData);
    final ArchiveFile stackFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'stack.xml',
    );
    final XmlDocument xmlDoc = XmlDocument.parse(
      String.fromCharCodes(stackFile.content),
    );

    expect(
      xmlDoc.findAllElements('layer').single.getAttribute('edit-locked'),
      'true',
    );

    final LayersProvider importedLayers = LayersProvider();
    await readOraFileFromBytes(
      importedLayers,
      Uint8List.fromList(archiveData),
    );

    expect(importedLayers.length, 1);
    expect(importedLayers.list[0].isLocked, isTrue);
  });

  test('createOraArchive round-trips non-ASCII layer names', () async {
    const String layerName = 'Étoile — 星 ✨';
    final LayersProvider exportedLayers = LayersProvider();
    exportedLayers.size = const ui.Size(100, 100);
    exportedLayers.list[0].name = layerName;

    final List<int> archiveData = await createOraArchive(exportedLayers);
    final LayersProvider importedLayers = LayersProvider();
    await readOraFileFromBytes(importedLayers, Uint8List.fromList(archiveData));

    expect(importedLayers.list.single.name, layerName);
  });

  test('createOraArchive round-trips the selected layer', () async {
    final LayersProvider exportedLayers = LayersProvider();
    exportedLayers.size = const ui.Size(50, 50);
    final LayerProvider layerA = exportedLayers.addTop(name: 'A')..backgroundColor = const Color(0xFF112233);
    exportedLayers.addTop(name: 'B').backgroundColor = const Color(0xFF445566);
    // Stack (top-first): B(0), A(1), background(2). Select the middle layer.
    exportedLayers.selectedLayerIndex = exportedLayers.getLayerIndex(layerA);

    final List<int> archiveData = await createOraArchive(exportedLayers);
    final Archive archive = ZipDecoder().decodeBytes(archiveData);
    final ArchiveFile stackFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'stack.xml',
    );
    final XmlDocument xmlDoc = XmlDocument.parse(String.fromCharCodes(stackFile.content));

    // Exactly one layer element carries selected="true", and it is layer A.
    final Iterable<XmlElement> selectedElements = xmlDoc
        .findAllElements('layer')
        .where((XmlElement e) => e.getAttribute('selected') == 'true');
    expect(selectedElements.length, 1);
    expect(selectedElements.single.getAttribute('name'), 'A');

    final LayersProvider importedLayers = LayersProvider();
    await readOraFileFromBytes(importedLayers, Uint8List.fromList(archiveData));

    expect(importedLayers.selectedLayer.name, 'A');
    expect(importedLayers.getLayerIndex(importedLayers.selectedLayer), 1);
  });

  test('readOraFileFromBytes defaults selection to first layer without a marker', () async {
    final LayersProvider exportedLayers = LayersProvider();
    exportedLayers.size = const ui.Size(50, 50);
    exportedLayers.addTop(name: 'Extra').backgroundColor = const Color(0xFF778899);

    final List<int> archiveData = await createOraArchive(exportedLayers);
    // Strip any selected markers to emulate an ORA written by another app.
    final Archive archive = ZipDecoder().decodeBytes(archiveData);
    final ArchiveFile stackFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'stack.xml',
    );
    final String strippedStackXml = String.fromCharCodes(stackFile.content).replaceAll(' selected="true"', '');
    final Archive rebuilt = Archive();
    for (final ArchiveFile file in archive.files) {
      if (file.name == 'stack.xml') {
        rebuilt.addFile(ArchiveFile.bytes('stack.xml', utf8.encode(strippedStackXml)));
      } else {
        rebuilt.addFile(file);
      }
    }

    final LayersProvider importedLayers = LayersProvider();
    await readOraFileFromBytes(importedLayers, Uint8List.fromList(ZipEncoder().encode(rebuilt)));

    expect(importedLayers.selectedLayerIndex, 0);
  });

  test('createOraArchive crops sparse layer PNGs and preserves offsets', () async {
    final LayersProvider exportedLayers = LayersProvider();
    exportedLayers.clear();
    exportedLayers.size = const ui.Size(20, 20);
    final LayerProvider placedLayer = exportedLayers.addTop(name: 'Placed');

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    final ui.Paint paint = ui.Paint()..color = Colors.white;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 1, 1), paint);
    final ui.Picture picture = recorder.endRecording();
    final ui.Image placedPixel = await picture.toImage(1, 1);

    placedLayer.addImage(
      imageToAdd: placedPixel,
      offset: const ui.Offset(10, 6),
    );

    final List<int> archiveData = await createOraArchive(exportedLayers);
    final Archive archive = ZipDecoder().decodeBytes(archiveData);
    final ArchiveFile stackFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'stack.xml',
    );
    final XmlDocument xmlDoc = XmlDocument.parse(
      String.fromCharCodes(stackFile.content),
    );
    final XmlElement xmlLayer = xmlDoc.findAllElements('layer').single;

    expect(xmlLayer.getAttribute('x'), '10');
    expect(xmlLayer.getAttribute('y'), '6');

    final ArchiveFile layerFile = archive.files.firstWhere(
      (ArchiveFile file) => file.name == 'data/layer-0.png',
    );
    final ui.Image exportedLayerImage = await fromBytesToImage(
      Uint8List.fromList(layerFile.content as List<int>),
    );
    expect(exportedLayerImage.width, 1);
    expect(exportedLayerImage.height, 1);

    final LayersProvider importedLayers = LayersProvider();
    await readOraFileFromBytes(
      importedLayers,
      Uint8List.fromList(archiveData),
    );

    expect(importedLayers.list[0].name, 'Placed');
    final ui.Image importedLayerImage = importedLayers.list[0].toImageForStorage(importedLayers.size);
    final Rect? importedBounds = await getNonTransparentBounds(importedLayerImage);
    expect(importedBounds, const Rect.fromLTRB(10, 6, 11, 7));
  });

  test('buildLayers creates correct XML structure with group', () async {
    const String input = '''<?xml version="1.0" encoding="UTF-8"?>
          <image version="0.0.1" w="1920" h="1080">
            <stack>
              <stack name="Fruits">
                <layer name="Orange" visibility="visible" opacity="1.00000" src="data/layer-0.png" x="0" y="0"/>
                <layer name="Banana" visibility="hidden" opacity="1.00000" src="data/layer-1.png" x="0" y="0"/>
              </stack>
              <layer name="Pasted Layer" visibility="visible" opacity="1.00000" src="data/layer-2.png" x="0" y="0"/>
              <layer name="Background" visibility="visible" opacity="1.00000" src="data/layer-3.png" x="0" y="0"/>
            </stack>
          </image>''';

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    final ui.Paint paint = ui.Paint()..color = Colors.white;

    // Draw a 1x1 white pixel
    canvas.drawRect(const Rect.fromLTWH(0, 0, 1, 1), paint);

    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(1, 1);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final Uint8List mockPngFileAsBytes = byteData!.buffer.asUint8List();

    final Archive archive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'data/layer-0.png',
          mockPngFileAsBytes,
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          'data/layer-1.png',
          mockPngFileAsBytes,
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          'data/layer-2.png',
          mockPngFileAsBytes,
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          'data/layer-3.png',
          mockPngFileAsBytes,
        ),
      );
    final LayersProvider layers = LayersProvider();
    layers.list.clear();

    final XmlDocument xmlDoc = XmlDocument.parse(input);
    await applyDecodedDocument(layers, await decodeOraStack(archive, xmlDoc));

    expect(layers.length, 4);
    expect(layers.list[0].name, 'Orange');
    expect(layers.list[0].isVisible, isTrue);
    expect(layers.list[1].name, 'Banana');
    expect(layers.list[1].isVisible, isFalse);
    expect(layers.list[2].name, 'Pasted Layer');
    expect(layers.list[2].isVisible, isTrue);
    expect(layers.list[3].name, 'Background');
    expect(layers.list[3].isVisible, isTrue);
    expect(layers.list[0].parentGroupName, 'Fruits');
    expect(layers.list[2].parentGroupName, isEmpty);
  });

  test('readOraFileFromBytes throws for archive missing stack.xml', () async {
    final LayersProvider layers = LayersProvider();

    // Create a valid ZIP with no stack.xml
    final Archive archive = Archive()
      ..addFile(ArchiveFile.bytes('mimetype', Uint8List.fromList('image/openraster'.codeUnits)));
    final Uint8List zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));

    expect(
      () => readOraFileFromBytes(layers, zipBytes),
      throwsA(isA<OraFileException>()),
    );
  });

  test('readOraFileFromBytes throws for stack.xml missing image element', () async {
    final LayersProvider layers = LayersProvider();

    final Archive archive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'stack.xml',
          Uint8List.fromList('<?xml version="1.0"?><root/>'.codeUnits),
        ),
      );
    final Uint8List zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));

    expect(
      () => readOraFileFromBytes(layers, zipBytes),
      throwsA(isA<OraFileException>()),
    );
  });

  test('readOraFileFromBytes throws for image element missing dimensions', () async {
    final LayersProvider layers = LayersProvider();

    const String xml = '<?xml version="1.0"?><image version="0.0.1"><stack/></image>';
    final Archive archive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'stack.xml',
          Uint8List.fromList(xml.codeUnits),
        ),
      );
    final Uint8List zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));

    expect(
      () => readOraFileFromBytes(layers, zipBytes),
      throwsA(isA<OraFileException>()),
    );
  });

  test('decodeOraStack keeps a layer with no src as an empty layer', () async {
    const String input = '''<?xml version="1.0" encoding="UTF-8"?>
          <image version="0.0.1" w="100" h="100">
            <stack>
              <layer name="NoSrc" visibility="visible" opacity="1.0" x="0" y="0"/>
            </stack>
          </image>''';

    final Archive archive = Archive();
    final LayersProvider layers = LayersProvider();
    layers.list.clear();

    final XmlDocument xmlDoc = XmlDocument.parse(input);
    await applyDecodedDocument(layers, await decodeOraStack(archive, xmlDoc));

    // Layer without src should still be created but with no image data.
    expect(layers.length, 1);
    expect(layers.list[0].name, 'NoSrc');
    final DecodedRasterLayer decoded = (await decodeOraStack(archive, xmlDoc)).layers.single;
    expect(decoded.pixels, isNull);
    expect(decoded.preserveAlpha, isFalse);
  });

  test('decodeOraStack keeps a layer whose png is missing as an empty layer', () async {
    const String input = '''<?xml version="1.0" encoding="UTF-8"?>
          <image version="0.0.1" w="100" h="100">
            <stack>
              <layer name="MissingPng" visibility="visible" opacity="1.0" src="data/missing.png" x="0" y="0"/>
            </stack>
          </image>''';

    final Archive archive = Archive();
    final LayersProvider layers = LayersProvider();
    layers.list.clear();

    final XmlDocument xmlDoc = XmlDocument.parse(input);
    await applyDecodedDocument(layers, await decodeOraStack(archive, xmlDoc));

    // Layer with missing PNG should be created without image.
    expect(layers.length, 1);
  });

  test('createOraArchive nests grouped layers and tolerates an all-empty stack', () async {
    final LayersProvider layers = LayersProvider()
      ..clear()
      ..size = const ui.Size(_smallCanvasSide, _smallCanvasSide);
    layers.addTop(name: _looseLayerName);
    layers.addTop(name: _groupedLayerName).parentGroupName = _groupName;

    final Archive archive = ZipDecoder().decodeBytes(await createOraArchive(layers, includePreviews: false));
    final ArchiveFile stackFile = archive.files.firstWhere((ArchiveFile file) => file.name == _stackXmlEntry);
    final XmlDocument stack = XmlDocument.parse(utf8.decode(stackFile.content as List<int>));

    final XmlElement group = stack
        .findAllElements(_stackElement)
        .firstWhere(
          (XmlElement element) => element.getAttribute(_nameAttribute) == _groupName,
        );
    expect(
      group.findElements(_layerElement).map((XmlElement layer) => layer.getAttribute(_nameAttribute)),
      <String>[_groupedLayerName],
    );
    expect(archive.files.where((ArchiveFile file) => file.name.endsWith(_pngSuffix)), isEmpty);
  });

  test('readOraFileFromBytes treats inherit visibility as visible and skips undecodable PNGs', () async {
    final Archive archive = Archive()
      ..addFile(ArchiveFile.bytes(_stackXmlEntry, utf8.encode(_inheritVisibilityStackXml)))
      ..addFile(ArchiveFile.bytes(_corruptPngEntry, Uint8List.fromList(_garbageBytes)));
    final LayersProvider layers = LayersProvider();

    await readOraFileFromBytes(layers, Uint8List.fromList(ZipEncoder().encode(archive)));

    expect(layers.length, 1);
    expect(layers.get(0).name, _inheritLayerName);
    expect(layers.get(0).isVisible, isTrue);
    expect(layers.get(0).actionStack, isEmpty);
  });

  test('extractOraPreviewPngBytes returns null for bytes that are not a zip', () async {
    expect(await extractOraPreviewPngBytes(_garbageBytes), isNull);
  });
}

/// Names of the layers in [layers], top first.
List<String> _layerNames(LayersProvider layers) =>
    layers.list.map((LayerProvider layer) => layer.name).toList(growable: false);

void _oraRoundTripRegressionTests() {
  test('createOraArchive keeps interleaved grouped and loose layers in canvas order', () async {
    const String top = 'Top';
    const String middle = 'Middle';
    const String bottom = 'Bottom';
    final LayersProvider layers = LayersProvider()
      ..clear()
      ..size = const ui.Size(_smallCanvasSide, _smallCanvasSide);
    // Built bottom-up: [Top (grouped), Middle (loose), Bottom (grouped)].
    layers.addTop(name: bottom).parentGroupName = _groupName;
    layers.addTop(name: middle);
    layers.addTop(name: top).parentGroupName = _groupName;
    expect(_layerNames(layers), <String>[top, middle, bottom]);

    final List<int> archiveData = await createOraArchive(layers, includePreviews: false);
    final LayersProvider imported = LayersProvider();
    await readOraFileFromBytes(imported, Uint8List.fromList(archiveData));

    expect(_layerNames(imported), <String>[top, middle, bottom]);
    expect(imported.list[0].parentGroupName, _groupName);
    expect(imported.list[1].parentGroupName, isEmpty);
    expect(imported.list[2].parentGroupName, _groupName);
  });

  test('createOraArchive round-trips the transparency lock and the clip on layers with and without pixels', () async {
    final LayersProvider layers = LayersProvider()..size = const ui.Size(_smallCanvasSide, _smallCanvasSide);
    // The default document has one white background layer, which has pixels.
    layers.list[0].preserveAlpha = true;
    layers.addTop(name: _looseLayerName)
      ..preserveAlpha = true
      ..isClippedToBelow = true;

    final LayersProvider imported = LayersProvider();
    await readOraFileFromBytes(imported, Uint8List.fromList(await createOraArchive(layers, includePreviews: false)));
    expect(imported.list.map((LayerProvider layer) => layer.preserveAlpha), everyElement(isTrue));
    expect(imported.list.map((LayerProvider layer) => layer.isClippedToBelow), <bool>[true, false]);

    layers.list.forEach((LayerProvider layer) {
      layer
        ..preserveAlpha = false
        ..isClippedToBelow = false;
    });
    final LayersProvider reimported = LayersProvider();
    await readOraFileFromBytes(reimported, Uint8List.fromList(await createOraArchive(layers, includePreviews: false)));
    expect(reimported.list.map((LayerProvider layer) => layer.preserveAlpha), everyElement(isFalse));
    expect(reimported.list.map((LayerProvider layer) => layer.isClippedToBelow), everyElement(isFalse));
  });

  test('createOraArchive keeps the look of a translucent layer on every save', () async {
    await expectTranslucentLayerSurvivesSaving(
      save: (LayersProvider layers) async => Uint8List.fromList(await createOraArchive(layers, includePreviews: false)),
      open: readOraFileFromBytes,
    );
  });

  test('decodeOraStack hides every layer inside a hidden group', () async {
    const String input = '''<?xml version="1.0" encoding="UTF-8"?>
          <image version="0.0.1" w="4" h="4">
            <stack>
              <stack name="Hidden group" visibility="hidden">
                <layer name="Inside" visibility="visible"/>
                <stack name="Nested group" visibility="visible">
                  <layer name="Deep inside"/>
                </stack>
              </stack>
              <stack name="Shown group" visibility="visible">
                <layer name="Shown"/>
                <layer name="Off" visibility="hidden"/>
              </stack>
              <layer name="Loose"/>
            </stack>
          </image>''';

    final List<DecodedRasterLayer> decoded = (await decodeOraStack(Archive(), XmlDocument.parse(input))).layers;

    expect(
      <String, bool>{for (final DecodedRasterLayer layer in decoded) layer.name: layer.visible},
      <String, bool>{'Inside': false, 'Deep inside': false, 'Shown': true, 'Off': false, 'Loose': true},
    );
  });

  // Earlier versions wrote alpha-preserve="true" on every layer without ever
  // locking anything, so those files must open ready to paint on.
  test('a file with the old alpha-preserve attribute opens with its layers unlocked', () async {
    const String input = '''<?xml version="1.0" encoding="UTF-8"?>
          <image version="0.0.1" w="100" h="100">
            <stack>
              <layer name="Old" visibility="visible" opacity="1.0" alpha-preserve="true" x="0" y="0"/>
            </stack>
          </image>''';

    final DecodedRasterLayer decoded = (await decodeOraStack(Archive(), XmlDocument.parse(input))).layers.single;

    expect(decoded.preserveAlpha, isFalse);
  });
}
