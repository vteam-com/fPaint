import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/providers/layer_provider.dart';

/// A layer together with the layers clipped to it, which composite as one: the
/// clipped layers show only where [base] has pixels, and the result takes
/// [base]'s opacity and blend mode.
///
/// Every place that composites the stack goes through [of] and [paint], so the
/// screen, exports, color sampling and hit tests always agree. A layer that
/// nothing is clipped to is a group of its own, drawn exactly as before.
class LayerClipGroup {
  /// Creates a group of [clipped] (bottom-first) over [base].
  const LayerClipGroup({required this.base, this.clipped = const <LayerProvider>[]});

  /// Makes every pixel opaque while keeping its color; see [paint].
  static const ColorFilter _opaque = ColorFilter.matrix(<double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 0, 255, //
  ]);

  /// The layer the others are clipped to.
  final LayerProvider base;

  /// The layers clipped to [base], hidden ones included, bottom-first.
  final List<LayerProvider> clipped;

  /// Groups [layers] (top-first, like the layer stack), bottom-first.
  ///
  /// Pass hidden layers too: a hidden base hides what is clipped to it. A
  /// clipped layer with nothing below it is drawn as an ordinary one.
  static List<LayerClipGroup> of(List<LayerProvider> layers) {
    final List<LayerClipGroup> groups = <LayerClipGroup>[];
    for (final LayerProvider layer in layers.reversed) {
      if (layer.isClippedToBelow && groups.isNotEmpty) {
        groups.last.clipped.add(layer);
      } else {
        groups.add(LayerClipGroup(base: layer, clipped: <LayerProvider>[]));
      }
    }
    return groups;
  }

  /// The layer that [layer] is clipped to in [layers] (top-first), or null when
  /// it is not clipped.
  static LayerProvider? baseOf(LayerProvider layer, List<LayerProvider> layers) {
    if (!layer.isClippedToBelow) {
      return null;
    }
    for (final LayerClipGroup group in of(layers)) {
      if (group.clipped.contains(layer)) {
        return group.base;
      }
    }
    return null;
  }

  /// Every layer of the group, bottom-first.
  List<LayerProvider> get layers => <LayerProvider>[base, ...clipped];

  /// The layers of the group that show, bottom-first: none when [base] is
  /// hidden.
  List<LayerProvider> get visibleLayers => <LayerProvider>[
    if (base.isVisible)
      for (final LayerProvider layer in layers)
        if (layer.isVisible) layer,
  ];

  /// Composites the group onto [canvas] within [bounds]. [paintLayer] draws one
  /// layer's content with the paint it is given.
  ///
  /// The clipped layers blend with an opaque copy of the base, and the result
  /// then takes the base's alpha. Blending with the base as it is would let
  /// each blend mode add its own alpha where the base is translucent, and
  /// thicken its soft edges.
  void paint(
    Canvas canvas, {
    required Rect bounds,
    required void Function(LayerProvider layer, Paint paint) paintLayer,
  }) {
    final List<LayerProvider> visible = visibleLayers;
    if (visible.isEmpty) {
      return;
    }
    if (visible.length == 1) {
      paintLayer(base, base.compositePaint());
      return;
    }
    canvas.save();
    // The opaque copy is black where the base is empty; keep it in bounds,
    // where the mask below removes it.
    canvas.clipRect(bounds, doAntiAlias: false);
    canvas.saveLayer(bounds, base.compositePaint());
    paintLayer(base, Paint()..colorFilter = _opaque);
    for (final LayerProvider layer in visible.skip(1)) {
      paintLayer(layer, layer.compositePaint());
    }
    canvas.saveLayer(bounds, Paint()..blendMode = ui.BlendMode.dstIn);
    paintLayer(base, Paint());
    canvas.restore();
    canvas.restore();
    canvas.restore();
  }
}
