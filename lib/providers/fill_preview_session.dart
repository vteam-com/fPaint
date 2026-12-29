part of 'app_provider.dart';

/// Owns the live paint-bucket fill preview session: the fill configuration,
/// the held (never-baked) preview action, and the guard that invalidates
/// stale async region resolves.
///
/// Follows the [WandSelectionManager] pattern: the session is a plain state
/// owner; committing the held action into undo history stays on [AppProvider]
/// (see `commitFillPreview`), which is the layer that can record actions.
class FillPreviewSession {
  /// The fill model (solid/gradient mode, gradient handles, halftone config).
  final FillModel fillModel = FillModel();

  /// The **held** fill preview action — the region to fill plus its solid
  /// colour / gradient / halftone. It is drawn by a lightweight canvas overlay
  /// (`renderRegion`) and is **never** appended to the layer or the undo
  /// stack, so re-previewing while dragging costs O(region path), not a
  /// full-canvas re-composite. Committing records it as exactly one undoable
  /// action; cancelling drops it.
  UserActionDrawing? heldAction;

  /// Invalidates stale async fill-region resolves.
  final StaleRequestGuard regionRequests = StaleRequestGuard();

  /// Completes when the region being resolved is done; null when none is.
  Completer<void>? _resolving;

  /// Whether a live gradient-fill preview session is active. Only
  /// [FillModel.isVisible] gradient sessions set this; solid fills preview
  /// only during the pointer press and commit on release.
  bool get isGradientPreviewActive => fillModel.isVisible;

  /// Holds the action [build] resolves, and returns whether it did: a later
  /// request, or an invalidation, makes this one stale.
  ///
  /// Regions are resolved one at a time. A tolerance drag asks for them faster
  /// than a large canvas can deliver, so the requests that were overtaken while
  /// they waited are dropped before they cost anything.
  Future<bool> holdLatest(Future<UserActionDrawing?> Function() build) async {
    final int request = regionRequests.begin();
    for (Completer<void>? running = _resolving; running != null; running = _resolving) {
      await running.future;
      if (!regionRequests.isCurrent(request)) {
        return false;
      }
    }
    final Completer<void> resolving = _resolving = Completer<void>();
    final UserActionDrawing? action;
    try {
      action = await build();
    } finally {
      _resolving = null;
      resolving.complete();
    }
    if (!regionRequests.isCurrent(request)) {
      return false;
    }
    heldAction = action;
    return true;
  }

  /// Invalidates any in-flight region resolve and returns the held preview
  /// action (clearing it), or null when nothing has been previewed yet.
  UserActionDrawing? takeHeldAction() {
    regionRequests.invalidate();
    final UserActionDrawing? held = heldAction;
    heldAction = null;
    return held;
  }

  /// Invalidates any in-flight region resolve and drops the held preview.
  void clearHeldAction() {
    regionRequests.invalidate();
    heldAction = null;
  }
}
