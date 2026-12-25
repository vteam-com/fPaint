import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fpaint/files/file_operation_exception.dart';
import 'package:fpaint/files/package_image_bridge.dart';
import 'package:fpaint/files/webp_encoder.dart';

const String _errorFailedToGetWebpRgbaBytes = 'Failed to get raw RGBA bytes from image.';

/// Converts a [ui.Image] to WebP format bytes using lossless encoding.
///
/// [image] The source image.
/// Returns the image bytes in WebP format.
Future<Uint8List> convertImageToWebp(ui.Image image) async {
  return WebPEncoder().encode(
    await requirePackageImage<WebpConversionException>(
      image: image,
      errorMessage: _errorFailedToGetWebpRgbaBytes,
      exceptionBuilder: WebpConversionException.new,
    ),
  );
}
