import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/files/decoded_layer_document.dart';
import 'package:fpaint/files/decoded_layer_pixels.dart';
import 'package:fpaint/files/decoded_raster_layer.dart';
import 'package:fpaint/files/file_operation_exception.dart';
import 'package:fpaint/files/package_image_bridge.dart';
import 'package:fpaint/files/tiff_constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/models/app_blend_mode.dart';
import 'package:fpaint/providers/layer_provider_storage_export.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:image/image.dart' as img;
import 'package:logging/logging.dart';

part 'file_tiff_encoder.dart';

const String _errorNoLayersToExportAsTiff = 'No layers to export as TIFF.';
const String _errorCompositeRasterizationFailed = 'Failed to rasterize layered TIFF composite.';
const String _errorInvalidTiffData = 'Invalid TIFF data or unable to read TIFF info.';
const String _errorNoTiffFrames = 'TIFF file contained no image frames.';
const String _errorNoDecodedTiffLayers = 'No layers could be decoded from TIFF file.';

/// Converts all layers from [layers] into a layered TIFF with a flattened root
/// image and one SubIFD per layer, bottom-to-top.
Future<Uint8List> convertLayersToTiff(LayersProvider layers) async {
  final List<_LayerFrame> layerFrames = await _buildLayerFrames(layers);
  final img.Image compositeImage = await _buildCompositeFrame(layers);

  return _encodeLayeredTiff(
    compositeImage: compositeImage,
    layerFrames: layerFrames,
  );
}

/// Serializes layer properties into a JSON string for ImageDescription.
String _encodeLayerMetadata(
  LayerProvider layer, {
  required bool selected,
}) {
  return jsonEncode(<String, dynamic>{
    TiffConstants.metaKeyName: layer.name,
    TiffConstants.metaKeyOpacity: layer.opacity,
    TiffConstants.metaKeyBlendMode: layer.blendMode.name,
    TiffConstants.metaKeyVisible: layer.isVisible,
    TiffConstants.metaKeyLocked: layer.isLocked,
    TiffConstants.metaKeySelected: selected,
    TiffConstants.metaKeyParentGroupName: layer.parentGroupName,
    TiffConstants.metaKeyAlphaLock: layer.preserveAlpha,
    TiffConstants.metaKeyClipToBelow: layer.isClippedToBelow,
    TiffConstants.metaKeyChannelOrder: TiffConstants.channelOrderBgra,
  });
}

/// Serializes [layer] into a SketchBook LayerModel payload.
///
/// This keeps opacity, visibility, and blend mode readable by SketchBook, which
/// never sees fPaint's JSON ImageDescription. Blend modes SketchBook has no
/// ordinal for are written as Normal, matching how the importer treats unknown
/// ordinals.
String _encodeSketchBookLayerModel(LayerProvider layer) {
  final AppBlendMode blendMode = AppBlendMode.fromBlendMode(layer.blendMode) ?? AppBlendMode.normal;
  final List<String> fields = List<String>.of(TiffConstants.layerModelTemplate);
  fields[TiffConstants.layerModelIndexOpacity] = layer.opacity.toStringAsFixed(
    TiffConstants.layerModelOpacityDecimals,
  );
  fields[TiffConstants.layerModelIndexVisible] =
      '${layer.isVisible ? TiffConstants.layerModelVisible : TiffConstants.layerModelHidden}';
  fields[TiffConstants.layerModelIndexBlendMode] =
      '${blendMode.sketchBookOrdinal ?? AppBlendMode.normal.sketchBookOrdinal}';
  return fields.join(TiffConstants.layerModelFieldJoiner);
}

/// A decoded layer frame ready for TIFF encoding.
class _LayerFrame {
  _LayerFrame({
    required this.image,
    required this.description,
    required this.layerName,
    required this.offset,
    required this.bottomUpOffsetY,
    required this.layerModel,
  });

  final img.Image image;

  /// JSON-encoded layer metadata for the ImageDescription tag.
  final String description;

  /// Plain layer name for PageName and vendor compatibility tags.
  final String layerName;

  /// Top-left canvas position for the cropped layer pixels.
  final Offset offset;

  /// Distance from the canvas bottom to the bottom of the cropped pixels.
  ///
  /// SketchBook's YPosition tag is measured from the bottom of the canvas, so
  /// this is what gets written rather than [offset]'s top-left `dy`.
  final double bottomUpOffsetY;

  /// SketchBook LayerModel payload carrying opacity, visibility, and blend mode.
  final String layerModel;
}

/// Renders each layer cropped to its content and prepares TIFF pages.
///
/// Uses the same content-bounded render as the ORA writer, so a layer is
/// rasterized only over what it paints instead of the whole canvas.
Future<List<_LayerFrame>> _buildLayerFrames(LayersProvider layers) async {
  final List<_LayerFrame> frames = <_LayerFrame>[];

  for (int i = layers.length - 1; i >= 0; i--) {
    final LayerProvider layer = layers.get(i);
    final Rect exportBounds = layer.estimateContentBoundsForStorage();
    final ui.Image layerImage = layer.toImageForStorageBounds(exportBounds);
    final img.Image? decoded;
    try {
      decoded = await uiImageToPackageImage(layerImage);
    } finally {
      // Export-only texture: free it once the readback is done.
      layerImage.dispose();
    }

    if (decoded == null) {
      continue;
    }

    frames.add(
      _LayerFrame(
        image: decoded,
        description: _encodeLayerMetadata(layer, selected: i == layers.selectedLayerIndex),
        layerName: layer.name,
        offset: exportBounds.topLeft,
        bottomUpOffsetY: _mirrorSketchBookY(
          y: exportBounds.top,
          tileHeight: exportBounds.height,
          canvasHeight: layers.size.height,
        ),
        layerModel: _encodeSketchBookLayerModel(layer),
      ),
    );
  }

  if (frames.isEmpty) {
    throw const TiffFileException(_errorNoLayersToExportAsTiff);
  }

  return frames;
}

Future<img.Image> _buildCompositeFrame(LayersProvider layers) async {
  final img.Image? compositeImage = await uiImageToPackageImage(
    await layers.captureCompositeForExport(),
  );

  if (compositeImage == null) {
    throw const TiffFileException(_errorCompositeRasterizationFailed);
  }

  return compositeImage;
}

final Logger _log = Logger(logNameFileTiff);

/// Decodes TIFF bytes and populates [layers] with one layer per TIFF frame.
///
/// Layer metadata (name, opacity, blend mode, visibility) is restored from
/// the ImageDescription tag when the payload is a JSON object written by
/// [convertLayersToTiff].  Plain-text descriptions are treated as the layer
/// name for backward compatibility with third-party TIFF files.
Future<void> readTiffFileFromBytes(
  LayersProvider layers,
  Uint8List bytes,
) {
  // Malformed SubIFDs can make the decoder throw low-level errors
  // (`RangeError`); report every failure as a TiffFileException, like ORA.
  return wrapFileOperation<TiffFileException, void>(
    message: _errorInvalidTiffData,
    exceptionBuilder: TiffFileException.new,
    operation: () => applyDecodedDocument(layers, _decodeTiffDocument(bytes)),
  );
}

/// Decodes [bytes] into a validated TIFF document model ready to apply.
///
/// This parses the TIFF header, prefers layered SubIFD content when present,
/// falls back to frame-by-frame decoding for flat TIFFs, and throws a
/// [TiffFileException] when the payload is invalid or contains no usable
/// layers.
DecodedRasterDocument _decodeTiffDocument(Uint8List bytes) {
  final img.TiffDecoder decoder = img.TiffDecoder();
  final img.TiffInfo? tiffInfo = decoder.startDecode(bytes);

  if (tiffInfo == null) {
    throw const TiffFileException(_errorInvalidTiffData);
  }

  final List<DecodedRasterLayer>? subIfdLayers = _tryDecodeSubIfdLayers(bytes, tiffInfo);
  final List<DecodedRasterLayer> decodedLayers = subIfdLayers ?? _decodeFrameLayers(decoder, tiffInfo);
  if (decodedLayers.isEmpty) {
    throw const TiffFileException(_errorNoDecodedTiffLayers);
  }

  return DecodedRasterDocument(
    size: Size(tiffInfo.width.toDouble(), tiffInfo.height.toDouble()),
    layers: decodedLayers,
  );
}

/// Decodes standard TIFF frames into layer models when no SubIFD layers exist.
///
/// Frames are read back-to-front so the resulting layer order matches the
/// painting stack expected by [LayersProvider]. Any undecodable frame is skipped
/// with a warning, while an entirely empty TIFF still fails with a
/// [TiffFileException].
List<DecodedRasterLayer> _decodeFrameLayers(
  img.TiffDecoder decoder,
  img.TiffInfo tiffInfo,
) {
  final int numFrames = decoder.numFrames();
  if (numFrames == 0) {
    throw const TiffFileException(_errorNoTiffFrames);
  }

  final List<DecodedRasterLayer> decodedLayers = <DecodedRasterLayer>[];
  for (int i = numFrames - 1; i >= 0; i--) {
    final img.Image? frame = decoder.decodeFrame(i);

    if (frame == null) {
      _log.warning('Failed to decode frame $i from TIFF.');
      continue;
    }

    decodedLayers.add(_extractLayerMeta(tiffInfo, i).withPixels(PackageImagePixels(frame), Offset.zero));
  }

  return decodedLayers;
}

/// Decodes SketchBook-style layer pages stored in a root SubIFD array.
List<DecodedRasterLayer>? _tryDecodeSubIfdLayers(
  Uint8List bytes,
  img.TiffInfo tiffInfo,
) {
  if (tiffInfo.images.isEmpty) {
    return null;
  }

  final img.TiffImage rootImage = tiffInfo.images.first;
  final List<int> subIfdOffsets = _readIntTagList(rootImage, TiffConstants.tagSubIfd);
  if (subIfdOffsets.isEmpty) {
    return null;
  }

  final bool isBigEndian = tiffInfo.bigEndian ?? false;
  final double canvasHeight = tiffInfo.height.toDouble();
  final bool aliasAuthored = _isAliasAuthoredRoot(rootImage);
  final List<DecodedRasterLayer> decodedLayers = <DecodedRasterLayer>[];

  for (final int subIfdOffset in subIfdOffsets) {
    final img.TiffImage? subIfdImage = _readTiffImageAtOffset(bytes, isBigEndian, subIfdOffset);
    if (subIfdImage == null || !subIfdImage.isValid || _shouldSkipSubIfdImage(subIfdImage)) {
      continue;
    }

    final img.Image decodedImage = toRgba8PackageImage(
      subIfdImage.decode(img.InputBuffer(bytes, bigEndian: isBigEndian)),
    );

    if (_readIntTag(subIfdImage, TiffConstants.tagOrientation) == TiffConstants.orientationBottomLeft) {
      img.flipVertical(decodedImage);
    }

    // A fresh 8-bit RGBA image owns its buffer, so these edits land in place.
    final Uint8List pixels = decodedImage.toUint8List();

    if (_layerStoresBgraPixels(subIfdImage, aliasAuthored: aliasAuthored)) {
      _swapRedBlueInPlace(pixels);
    }

    if (_readIntTag(subIfdImage, TiffConstants.tagExtraSamples) == TiffConstants.extraSamplesAssociatedAlpha) {
      unpremultiplyRgbaInPlace(pixels);
    }

    decodedLayers.add(
      _extractSubIfdLayerMeta(subIfdImage, decodedLayers.length).withPixels(
        PackageImagePixels(decodedImage),
        _extractSubIfdOffset(subIfdImage, canvasHeight),
      ),
    );
  }

  return decodedLayers.isEmpty ? null : decodedLayers;
}

/// Reads a TIFF image directory directly from [subIfdOffset].
img.TiffImage? _readTiffImageAtOffset(
  Uint8List bytes,
  bool isBigEndian,
  int subIfdOffset,
) {
  try {
    return img.TiffImage(
      img.InputBuffer(
        bytes,
        bigEndian: isBigEndian,
        offset: subIfdOffset,
      ),
    );
  } catch (e, stackTrace) {
    _log.warning('Failed to decode TIFF sub-IFD image', e, stackTrace);
    return null;
  }
}

/// Returns true when the root directory was written by SketchBook / Alias.
bool _isAliasAuthoredRoot(img.TiffImage rootImage) {
  final String? software = _readTextTag(rootImage, TiffConstants.tagSoftware);
  return software != null && software.startsWith(TiffConstants.aliasSoftwarePrefix);
}

/// Returns true when a layer SubIFD stores its pixels in BGRA channel order.
///
/// SketchBook writes layer rasters as premultiplied BGRA even though the tags
/// claim RGB, while the root composite and thumbnail SubIFD stay RGBA. fPaint
/// exports declare their channel order in the JSON ImageDescription payload,
/// which SketchBook never writes on layers, so that JSON is the tiebreaker:
/// older fPaint exports without the key were RGBA and must not be swapped.
bool _layerStoresBgraPixels(
  img.TiffImage tiffImage, {
  required bool aliasAuthored,
}) {
  final String? description = _readDescriptionTag(tiffImage);
  if (description == null || !description.startsWith('{')) {
    return aliasAuthored;
  }

  try {
    final dynamic decoded = jsonDecode(description);
    return decoded is Map<String, dynamic> &&
        decoded[TiffConstants.metaKeyChannelOrder] == TiffConstants.channelOrderBgra;
  } on FormatException {
    return aliasAuthored;
  }
}

/// Swaps the red and blue channels of every pixel in an RGBA [pixels] buffer.
void _swapRedBlueInPlace(Uint8List pixels) {
  for (int index = AppMath.zero; index < pixels.length; index += AppMath.bytesPerPixel) {
    final int red = pixels[index + AppMath.rgbChannelRed];
    pixels[index + AppMath.rgbChannelRed] = pixels[index + AppMath.rgbChannelBlue];
    pixels[index + AppMath.rgbChannelBlue] = red;
  }
}

bool _shouldSkipSubIfdImage(img.TiffImage tiffImage) {
  final int? newSubfileType = _readIntTag(tiffImage, TiffConstants.tagNewSubfileType);
  final String? pageName = _readTextTag(tiffImage, TiffConstants.tagPageName);

  return newSubfileType == TiffConstants.subfileTypeReducedResolution || pageName == TiffConstants.pageNameThumbnail;
}

/// Converts a SketchBook SubIFD position into a top-left canvas offset.
///
/// SketchBook writes XPosition/YPosition in pixels, but YPosition measures the
/// distance from the *bottom* of the canvas to the bottom of the layer tile
/// (it pairs with the bottom-left Orientation used for the layer rasters).
/// Flutter layers are placed from the top-left, so the vertical component has
/// to be mirrored against the canvas height or every layer lands too low.
Offset _extractSubIfdOffset(
  img.TiffImage tiffImage,
  double canvasHeight,
) {
  final double xPosition = _readDoubleTag(tiffImage, TiffConstants.tagXPosition) ?? 0.0;
  final double? yPosition = _readDoubleTag(tiffImage, TiffConstants.tagYPosition);

  if (yPosition == null) {
    return Offset(xPosition, 0.0);
  }

  return Offset(
    xPosition,
    _mirrorSketchBookY(y: yPosition, tileHeight: tiffImage.height.toDouble(), canvasHeight: canvasHeight),
  );
}

/// Converts between a tile's top-left `y` and SketchBook's bottom-up
/// YPosition (canvas bottom to tile bottom).
///
/// The mapping is its own inverse, so the writer and the reader share it.
double _mirrorSketchBookY({
  required double y,
  required double tileHeight,
  required double canvasHeight,
}) {
  return canvasHeight - y - tileHeight;
}

/// Builds pixel-less layer metadata for a SketchBook-style SubIFD image.
DecodedRasterLayer _extractSubIfdLayerMeta(
  img.TiffImage tiffImage,
  int layerIndex,
) {
  final String? description = _readDescriptionTag(tiffImage);
  if (description != null && description.isNotEmpty) {
    return _tryParseJsonMeta(description, layerIndex) ?? DecodedRasterLayer(pixels: null, name: description);
  }

  final String name =
      _readTextTag(tiffImage, TiffConstants.tagPageName) ??
      _readTextTag(tiffImage, TiffConstants.tagSketchBookLayerName) ??
      _fallbackLayerName(layerIndex);
  final _SketchBookLayerModel? layerModel = _parseSketchBookLayerModel(tiffImage);
  if (layerModel == null) {
    return DecodedRasterLayer(pixels: null, name: name);
  }

  return DecodedRasterLayer(
    pixels: null,
    name: name,
    opacity: layerModel.opacity,
    blendMode: layerModel.blendMode,
    visible: layerModel.visible,
  );
}

/// Layer properties recovered from a SketchBook LayerModel payload.
class _SketchBookLayerModel {
  const _SketchBookLayerModel({
    required this.opacity,
    required this.blendMode,
    required this.visible,
  });

  final double opacity;
  final ui.BlendMode blendMode;
  final bool visible;
}

/// Parses opacity, blend mode, and visibility from a SketchBook LayerModel tag.
///
/// The payload is a comma-separated list such as
/// `1.000, 00000000, 1, 0, 1, 0, 161, 1, 0, 0, 00000`, where field 0 is the
/// opacity, field 2 the visibility flag, and field 7 the blend-mode ordinal
/// (the example above is a multiply layer from a real SketchBook 8.7.1 file).
/// Returns `null` when the tag is absent or too short to trust, so callers keep
/// their existing defaults.
_SketchBookLayerModel? _parseSketchBookLayerModel(img.TiffImage tiffImage) {
  final String? payload =
      _readTextTag(tiffImage, TiffConstants.tagSketchBookLayerModel) ?? _readTextTag(tiffImage, TiffConstants.tagModel);

  if (payload == null) {
    return null;
  }

  final List<String> fields = payload
      .split(TiffConstants.layerModelFieldSeparator)
      .map((String field) => field.trim())
      .toList(growable: false);

  if (fields.length < TiffConstants.layerModelMinFieldCount) {
    return null;
  }

  final double opacity = (double.tryParse(fields[TiffConstants.layerModelIndexOpacity]) ?? 1.0).clamp(0.0, 1.0);
  final int? blendOrdinal = int.tryParse(fields[TiffConstants.layerModelIndexBlendMode]);
  final int? visibleFlag = int.tryParse(fields[TiffConstants.layerModelIndexVisible]);

  return _SketchBookLayerModel(
    opacity: opacity,
    blendMode:
        (blendOrdinal == null ? null : AppBlendMode.fromSketchBookOrdinal(blendOrdinal))?.blendMode ??
        AppBlendMode.normal.blendMode,
    visible: visibleFlag != TiffConstants.layerModelHidden,
  );
}

String _fallbackLayerName(int layerIndex) => AppDefaults.numberedLayerName(layerIndex + 1);

/// Reads the value of [tag], or null when the tag is absent or empty.
img.IfdValue? _readTagValue(
  img.TiffImage tiffImage,
  int tag,
) {
  final img.IfdValue? value = tiffImage.tags[tag]?.read();
  if (value == null || value.length == 0) {
    return null;
  }

  return value;
}

List<int> _readIntTagList(
  img.TiffImage tiffImage,
  int tag,
) {
  final img.IfdValue? value = _readTagValue(tiffImage, tag);
  if (value == null) {
    return const <int>[];
  }

  return List<int>.generate(value.length, (int index) => value.toInt(index));
}

int? _readIntTag(
  img.TiffImage tiffImage,
  int tag,
) {
  return _readTagValue(tiffImage, tag)?.toInt();
}

double? _readDoubleTag(
  img.TiffImage tiffImage,
  int tag,
) {
  return _readTagValue(tiffImage, tag)?.toDouble();
}

/// Reads ASCII or byte-backed text from a TIFF tag.
String? _readTextTag(
  img.TiffImage tiffImage,
  int tag,
) {
  final img.IfdValue? value = _readTagValue(tiffImage, tag);
  if (value == null) {
    return null;
  }

  if (value.typeString == TiffConstants.ifdValueTypeAscii) {
    final String text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  final List<int> bytes = value.toData().where((int byte) => byte != 0).toList(growable: false);
  if (bytes.isEmpty) {
    return null;
  }

  final String text = String.fromCharCodes(bytes).trim();
  return text.isEmpty ? null : text;
}

/// Reads the ImageDescription tag from the [frameIndex]-th frame of
/// [tiffInfo] and parses pixel-less layer metadata. Falls back to default
/// metadata when the tag is missing, and to a plain layer name when it is not
/// JSON.
DecodedRasterLayer _extractLayerMeta(img.TiffInfo tiffInfo, int frameIndex) {
  final String? description = frameIndex < tiffInfo.images.length
      ? _readDescriptionTag(tiffInfo.images[frameIndex])
      : null;
  if (description == null || description.isEmpty) {
    return DecodedRasterLayer(pixels: null, name: _fallbackLayerName(frameIndex));
  }

  return _tryParseJsonMeta(description, frameIndex) ?? DecodedRasterLayer(pixels: null, name: description);
}

/// Reads the ImageDescription string from a [tiffImage]'s tag map.
String? _readDescriptionTag(img.TiffImage tiffImage) {
  return _readTextTag(tiffImage, TiffConstants.tagImageDescription);
}

/// Attempts to decode [description] as a JSON object carrying layer metadata.
/// Returns `null` if parsing fails or the string is not valid JSON object.
DecodedRasterLayer? _tryParseJsonMeta(String description, int frameIndex) {
  if (!description.startsWith('{')) {
    return null;
  }
  try {
    final Map<String, dynamic> map = jsonDecode(description) as Map<String, dynamic>;
    final String name = (map[TiffConstants.metaKeyName] as String?) ?? _fallbackLayerName(frameIndex);
    final double opacity = (map[TiffConstants.metaKeyOpacity] as num?)?.toDouble() ?? 1.0;
    final bool visible = (map[TiffConstants.metaKeyVisible] as bool?) ?? true;
    final bool locked = (map[TiffConstants.metaKeyLocked] as bool?) ?? false;
    final bool selected = (map[TiffConstants.metaKeySelected] as bool?) ?? false;
    final ui.BlendMode blendMode =
        ui.BlendMode.values.asNameMap()[map[TiffConstants.metaKeyBlendMode] as String?] ?? ui.BlendMode.srcOver;

    return DecodedRasterLayer(
      pixels: null,
      name: name,
      opacity: opacity,
      blendMode: blendMode,
      visible: visible,
      locked: locked,
      selected: selected,
      parentGroupName: (map[TiffConstants.metaKeyParentGroupName] as String?) ?? '',
      preserveAlpha: (map[TiffConstants.metaKeyAlphaLock] as bool?) ?? false,
      clippedToBelow: (map[TiffConstants.metaKeyClipToBelow] as bool?) ?? false,
    );
  } on FormatException {
    return null;
  }
}
