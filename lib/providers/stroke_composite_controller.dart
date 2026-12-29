import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/stale_request_guard.dart';
import 'package:fpaint/providers/layer_clip_group.dart';
import 'package:fpaint/providers/layer_provider.dart';
import 'package:fpaint/providers/stroke_layer_composite.dart';

/// Owns the [StrokeLayerComposite] lifecycle: built when exactly one layer
/// starts drawing, dropped when the stroke ends or the layer stack changes.
///
/// Driven entirely by the painter through [resolve], so every single-layer
/// tool (brush, eraser, smudge, blur, effect brushes) benefits without wiring
/// into each gesture path. A multi-layer stroke (cross-layer eraser) gets none.
class StrokeCompositeController {
  StrokeCompositeController({required this.onReady});

  /// Called when a freshly built composite is ready to be painted.
  final VoidCallback onReady;

  StrokeLayerComposite? _current;
  bool _building = false;

  /// Invalidated on every release so a build that finishes late is discarded.
  final StaleRequestGuard _builds = StaleRequestGuard();

  /// Returns the composite for the stroke in progress on [layers], scheduling a
  /// build when there is none yet, or null when the painter must draw every
  /// layer itself (no single-layer stroke, or the composite is still building).
  StrokeLayerComposite? resolve(List<LayerProvider> layers) {
    final LayerProvider? active = _soleDrawingLayer(layers);
    final StrokeLayerComposite? current = _current;
    if (active != null && current != null && current.matches(layers, active)) {
      return current;
    }
    if (current != null || active == null) {
      release();
    }
    if (active != null && !_building) {
      unawaited(_build(List<LayerProvider>.of(layers), active));
    }
    return null;
  }

  /// Drops the current composite and invalidates any build in flight.
  void release() {
    _builds.invalidate();
    _building = false;
    _current?.dispose();
    _current = null;
  }

  /// The one layer currently drawing, or null when none or several are.
  static LayerProvider? _soleDrawingLayer(List<LayerProvider> layers) {
    LayerProvider? found;
    for (final LayerProvider layer in layers) {
      if (layer.isUserDrawing) {
        if (found != null) {
          return null;
        }
        found = layer;
      }
    }
    return found;
  }

  /// Flattens each side of [active] in [layers] and installs the composite,
  /// unless a [release] invalidated this build while it was rendering.
  Future<void> _build(List<LayerProvider> layers, LayerProvider active) async {
    _building = true;
    final int build = _builds.current;
    final List<LayerClipGroup> groups = LayerClipGroup.of(layers);
    final int activeIndex = groups.indexWhere((LayerClipGroup group) => group.layers.contains(active));
    final List<LayerClipGroup> below = groups.sublist(0, activeIndex);
    final List<LayerClipGroup> above = groups.sublist(activeIndex + 1);
    final ui.Image? aboveImage = await _flatten(above, active.size);
    final ui.Image? belowImage = await _flatten(below, active.size);
    if (!_builds.isCurrent(build)) {
      aboveImage?.dispose();
      belowImage?.dispose();
      return;
    }
    _building = false;
    _current = StrokeLayerComposite(
      activeLayer: active,
      layers: layers,
      canvasSize: active.size,
      aboveImage: aboveImage,
      belowImage: belowImage,
      aboveLayers: aboveImage == null ? const <LayerProvider>{} : _layersOf(above),
      belowLayers: belowImage == null ? const <LayerProvider>{} : _layersOf(below),
    );
    onReady();
  }

  static Set<LayerProvider> _layersOf(List<LayerClipGroup> groups) =>
      groups.expand((LayerClipGroup group) => group.layers).toSet();

  /// Flattens the visible layers of [groups] (bottom-first) from their display
  /// caches, or returns null when they are not worth or not safe to flatten.
  static Future<ui.Image?> _flatten(List<LayerClipGroup> groups, Size canvasSize) async {
    final List<LayerProvider> visible = groups.expand((LayerClipGroup group) => group.visibleLayers).toList();
    if (visible.length < AppLimits.strokeCompositeMinLayers) {
      return null;
    }
    double scale = AppMath.zero.toDouble();
    for (final LayerProvider layer in visible) {
      if (layer.blendMode != ui.BlendMode.srcOver || !layer.hasDisplayCache) {
        return null;
      }
      scale = max(scale, layer.displayCacheScale);
    }
    final int width = max(AppMath.one, (canvasSize.width * scale).round());
    final int height = max(AppMath.one, (canvasSize.height * scale).round());
    return renderCanvasImage(
      width: width,
      height: height,
      draw: (ui.Canvas canvas) {
        canvas.scale(width / canvasSize.width, height / canvasSize.height);
        for (final LayerClipGroup group in groups) {
          group.paint(
            canvas,
            bounds: Offset.zero & canvasSize,
            paintLayer: (LayerProvider layer, Paint paint) =>
                layer.drawDisplayCache(canvas, filterQuality: FilterQuality.medium, paint: paint),
          );
        }
      },
    );
  }
}
