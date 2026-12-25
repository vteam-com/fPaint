import 'package:fpaint/providers/layers_provider.dart';

/// A cheap fingerprint of the pixels a sampling tool reads: the selected layer
/// alone, or every layer when [allLayers] is set.
///
/// It changes when anything those pixels depend on changes — the selection,
/// the canvas size, or a sampled layer's content, visibility or compositing
/// (each layer's `contentSignature`) — and stays stable otherwise, so a tool's
/// cached readback survives edits to layers it does not read.
///
/// The magic wand and the smudge/blur source cache both key their caches with
/// it, so a cache key can never drift from what the tool actually samples.
int sampledLayersSignature(LayersProvider layers, {required bool allLayers}) {
  if (allLayers) {
    // hashAll, not hash: a List hashes by identity, so passing the per-layer
    // list to Object.hash produced a fresh value on every call and the
    // all-layers cache never hit.
    return Object.hashAll(<Object?>[
      layers,
      layers.width.toInt(),
      layers.height.toInt(),
      allLayers,
      ...layers.list.map((LayerProvider layer) => layer.contentSignature),
    ]);
  }

  return Object.hash(
    layers.selectedLayerIndex,
    layers.width.toInt(),
    layers.height.toInt(),
    allLayers,
    layers.selectedLayer.contentSignature,
  );
}
