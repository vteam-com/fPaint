part of 'app_provider.dart';

/// The shared "append actions to N layers as one undo entry" record behind
/// region replace, cross-layer cut/erase/transform, painted effects and
/// selected-layer drawing actions.
extension AppProviderLayerAppend on AppProvider {
  /// Records [name] as one undo entry that appends the actions
  /// [buildActions] returns for each of [resolveTargets]' layers, and undoes
  /// them in reverse (last layer first, each layer's actions popped in turn).
  ///
  /// [resolveTargets] runs on every apply/replay, so a target such as "the
  /// selected layer" is resolved when the record runs, exactly as callers
  /// that read it inside their closures did. [buildActions] receives the
  /// target's index and also runs on every apply, so a caller can return a
  /// fresh action per redo or deliberately share one instance. When
  /// [notifyAfterReplay] is true each apply/replay ends with [update].
  ///
  /// Every image the appended actions carry is retained by the record
  /// automatically, so disposal of those textures waits until the record
  /// leaves history (see [UndoProvider.executeAction]); [retainedImages] adds
  /// any others its closures can resurrect. [historyBoundaryKey] marks a
  /// generation boundary.
  void _executeLayerAppend({
    required String name,
    required List<LayerProvider> Function() resolveTargets,
    required List<UserActionDrawing> Function(int) buildActions,
    List<ui.Image> retainedImages = const <ui.Image>[],
    Object? historyBoundaryKey,
    bool notifyAfterReplay = true,
  }) {
    // Per target, how many actions the latest forward appended, so backward
    // pops exactly those.
    final List<int> appendedCounts = <int>[];
    // The record holds this same list; forward fills it on its first run
    // (right after the record is stored), so it lists the textures redo re-adds.
    final List<ui.Image> retained = <ui.Image>[...retainedImages];

    undoProvider.executeAction(
      name: name,
      retainedImages: retained,
      historyBoundaryKey: historyBoundaryKey,
      forward: () {
        appendedCounts.clear();
        final List<LayerProvider> targets = resolveTargets();
        for (int i = AppMath.zero; i < targets.length; i++) {
          final List<UserActionDrawing> actions = buildActions(i);
          actions.forEach(targets[i].appendDrawingAction);
          appendedCounts.add(actions.length);
          for (final ui.Image image in LayerStateSnapshot.imagesOf(actions)) {
            if (!retained.contains(image)) {
              retained.add(image);
            }
          }
        }
        if (notifyAfterReplay) {
          update();
        }
      },
      backward: () {
        final List<LayerProvider> targets = resolveTargets();
        for (int i = targets.length - AppMath.one; i >= AppMath.zero; i--) {
          for (int n = AppMath.zero; n < appendedCounts[i]; n++) {
            targets[i].undo();
          }
        }
        if (notifyAfterReplay) {
          update();
        }
      },
    );
  }

  /// The selected layer as a one-element target list, resolved on each call.
  List<LayerProvider> _selectedLayerTarget() => <LayerProvider>[layers.selectedLayer];
}
