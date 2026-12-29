import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/files/decoded_layer_pixels.dart';

/// One raster layer decoded from a layered file, ready to rebuild on canvas.
///
/// Shared by every layered reader (ORA, TIFF, PSD) so they all apply layers
/// the same way.
class DecodedRasterLayer {
  /// Creates a decoded layer.
  ///
  /// Every property but [pixels] and [name] defaults to a plain, visible,
  /// fully opaque Normal layer at the canvas origin, so readers only spell out
  /// what the file actually stored.
  const DecodedRasterLayer({
    required this.pixels,
    required this.name,
    this.offset = Offset.zero,
    this.opacity = 1.0,
    this.blendMode = ui.BlendMode.srcOver,
    this.visible = true,
    this.locked = false,
    this.selected = false,
    this.parentGroupName = '',
    this.preserveAlpha = false,
    this.clippedToBelow = false,
  });

  /// The layer's own pixels, sized to its bounds (not the canvas), or null
  /// for an empty layer.
  final DecodedLayerPixels? pixels;

  /// Layer name shown in the layers panel.
  final String name;

  /// Top-left position of [image] on the canvas.
  final Offset offset;

  /// Layer opacity in the 0..1 range.
  final double opacity;

  /// Blend mode used to composite the layer.
  final ui.BlendMode blendMode;

  /// Whether the layer is visible.
  final bool visible;

  /// Whether the layer is locked against edits.
  final bool locked;

  /// Whether the file marked this layer as the selected one.
  final bool selected;

  /// Name of the group the layer belonged to, or empty when ungrouped.
  final String parentGroupName;

  /// Whether painting on the layer keeps its existing alpha.
  final bool preserveAlpha;

  /// Whether the layer shows only where the layer below it has pixels.
  final bool clippedToBelow;

  /// Returns this layer's metadata carried onto [pixels] placed at [offset].
  ///
  /// Readers that parse metadata before decoding the raster build a
  /// pixel-less layer first and attach the pixels with this.
  DecodedRasterLayer withPixels(DecodedLayerPixels? pixels, Offset offset) {
    return DecodedRasterLayer(
      pixels: pixels,
      name: name,
      offset: offset,
      opacity: opacity,
      blendMode: blendMode,
      visible: visible,
      locked: locked,
      selected: selected,
      parentGroupName: parentGroupName,
      preserveAlpha: preserveAlpha,
      clippedToBelow: clippedToBelow,
    );
  }
}
