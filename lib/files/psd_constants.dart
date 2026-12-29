import 'dart:ui' as ui;

import 'package:fpaint/models/app_blend_mode.dart';
import 'package:image/image.dart' as img;

/// Identifiers and defaults used when reading Photoshop PSD documents.
class PsdConstants {
  /// `lsct` section type for a regular, pixel-bearing layer.
  static const int layerTypeNormal = 0;

  /// `lsct` section type for an expanded group folder.
  static const int layerTypeOpenFolder = 1;

  /// `lsct` section type for a collapsed group folder.
  static const int layerTypeClosedFolder = 2;

  /// Clipping byte of a layer clipped to the one below it.
  static const int clippingNonBase = 1;

  /// `lsct` section type for the hidden divider that bounds a group.
  ///
  /// PSD stores layers bottom-up, so this divider *opens* a group while
  /// walking in storage order and the folder record closes it.
  static const int layerTypeBoundingSectionDivider = 3;
}

/// Returns the [ui.BlendMode] for a PSD blend-mode key.
///
/// PSD stores blend modes as four-character codes (e.g. `mul ` for Multiply);
/// [AppBlendMode] holds the key for every mode fPaint supports. Pass Through
/// (a group-only mode) reads as Normal. Modes Flutter's compositor has no
/// equivalent for — Dissolve, the *Color variants, Vivid/Linear/Pin Light, Hard
/// Mix, Subtract and Divide — and null (records without one) resolve to
/// [ui.BlendMode.srcOver], matching how the ORA and TIFF readers treat blend
/// modes they cannot express.
ui.BlendMode blendModeFromPsdBlendMode(int? psdBlendMode) {
  if (psdBlendMode == null || psdBlendMode == img.PsdBlendMode.passThrough) {
    return AppBlendMode.normal.blendMode;
  }
  return (AppBlendMode.fromPsdKey(psdBlendMode) ?? AppBlendMode.normal).blendMode;
}
