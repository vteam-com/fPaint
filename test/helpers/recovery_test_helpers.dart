import 'dart:typed_data';

import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/recovery/draft_recovery_storage.dart';
import 'package:material_ui/material_ui.dart';

/// Canonical recovery test canvas size to keep scenarios deterministic.
const Size recoveryTestCanvasSize = Size(100, 100);

/// Resets an existing app provider layer stack to a clean white canvas.
void resetAppProviderLayersForRecovery(
  AppProvider appProvider, {
  Size canvasSize = recoveryTestCanvasSize,
}) {
  appProvider.layers.list.clear();
  appProvider.layers.size = canvasSize;
  appProvider.layers.addWhiteBackgroundLayer();
  appProvider.layers.selectedLayerIndex = 0;
  appProvider.layers.clearHasChanged();
}

/// Creates a fresh layers provider prepared for recovery tests.
LayersProvider createRecoveryTestLayers({
  Size canvasSize = recoveryTestCanvasSize,
}) {
  final LayersProvider layers = LayersProvider();
  layers.list.clear();
  layers.size = canvasSize;
  layers.addWhiteBackgroundLayer();
  layers.selectedLayerIndex = 0;
  layers.clearHasChanged();
  return layers;
}

/// In-memory draft recovery storage for deterministic tests.
class MemoryDraftRecoveryStorage implements DraftRecoveryStorage {
  MemoryDraftRecoveryStorage({this.bytes});

  Uint8List? bytes;

  @override
  Future<void> deleteDraft() async {
    bytes = null;
  }

  @override
  Future<bool> hasDraft() async {
    return bytes != null;
  }

  @override
  Future<Uint8List?> readDraft() async {
    return bytes;
  }

  @override
  Future<void> writeDraft(Uint8List nextBytes) async {
    bytes = nextBytes;
  }
}
