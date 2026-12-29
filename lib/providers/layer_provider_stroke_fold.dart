part of 'layer_provider.dart';

/// Folds freehand strokes into the display-resolution stroke baseline.
///
/// Mid-stroke: once the un-baked tail passes
/// [AppInteraction.strokePreviewFoldThreshold], it is rendered (async, at
/// display resolution — never a full-res or chained `toImageSync` bake) into a
/// new baseline and the fold cursor advances, so each frame replays at most
/// O(threshold) of the stroke instead of all of it.
///
/// At pen-up: dropping the baseline would leave the layer with no projection,
/// so the next frames would replay the whole action history (and rebuild the
/// projection from it) for every stroke. Instead the baseline and the rest of
/// the stroke are rendered once into the new projection — the freehand analog
/// of `updateDisplayCacheWithPatch`.
extension LayerStrokeFold on LayerProvider {
  /// Ends a freehand stroke on pen-up, keeping the display projection.
  ///
  /// Falls back to [clearStrokePreview] when there is nothing to fold (no
  /// display-res baseline, no new action, or text content, which the
  /// projection never holds). Idempotent while a fold is in flight.
  void finishStrokePreview() {
    if (_strokeFold != null) {
      return;
    }
    final ui.Image? origin = _strokeBaselineDisplayOrigin;
    if (origin == null || actionStack.length <= _strokeBaselineActionCount || _hasTextContent) {
      clearStrokePreview();
      return;
    }
    _strokeFold = (actionCount: actionStack.length, lastAction: actionStack.last);
    unawaited(_foldFinishedStroke(origin));
  }

  /// Whether a fold is in flight and the action stack is still exactly what it
  /// draws.
  bool get _isStrokeFoldCurrent {
    final ({int actionCount, UserActionDrawing lastAction})? fold = _strokeFold;
    return fold != null && actionStack.length == fold.actionCount && identical(actionStack.last, fold.lastAction);
  }

  /// Renders the stroke-start [origin] plus the whole finished stroke into a
  /// new projection and installs it, unless the layer changed meanwhile.
  Future<void> _foldFinishedStroke(ui.Image origin) async {
    final int build = _displayCacheBuilds.current;
    final int width = origin.width;
    final int height = origin.height;
    final ui.Image folded = await renderCanvasImage(
      width: width,
      height: height,
      draw: (ui.Canvas canvas) {
        canvas.drawImage(origin, Offset.zero, Paint());
        canvas.scale(width / size.width, height / size.height);
        _renderStrokeRange(canvas, fromIndex: _strokeBaselineActionCount, fromPoint: AppMath.zero);
      },
    );
    final bool stillOwnsBaseline = identical(_strokeBaselineDisplayOrigin, origin);
    if (!stillOwnsBaseline || !_displayCacheBuilds.isCurrent(build) || !_isStrokeFoldCurrent) {
      folded.dispose();
      if (stillOwnsBaseline) {
        clearStrokePreview();
      }
      return;
    }
    this._installDisplayCache(folded, width / size.width);
    // A projection build that started before the fold must not overwrite it.
    _displayCacheBuilds.invalidate();
    clearStrokePreview();
    refreshThumbnailFromDisplayCache();
    onThumbnailChanged();
  }

  /// Rewrites the in-progress stroke's points as [points] (a QuickShape snap)
  /// and returns whether the last action was a freehand stroke that could be
  /// rewritten.
  ///
  /// Only pencil, brush and eraser strokes qualify: their points are a path.
  /// A line, rectangle or circle stores two corner points instead, so it is
  /// refused rather than corrupted.
  ///
  /// The action instance is kept and edited in place: its undo record
  /// re-appends that very instance on redo, so a replacement would redo the
  /// freehand original. Pressure samples collapse to the stroke's mean so a
  /// pressure brush draws the shape at an even width. The live preview restarts
  /// from the stroke-start baseline, because a mid-stroke fold may already
  /// have baked some of the freehand points into it.
  bool replaceActiveStrokePoints(List<Offset> points) {
    if (actionStack.lastOrNull case final StrokeAction stroke when _freehandActions.contains(stroke.action)) {
      final List<double>? pressures = stroke.pressures;
      if (pressures != null && pressures.isNotEmpty) {
        final double mean = pressures.reduce((double a, double b) => a + b) / pressures.length;
        pressures
          ..clear()
          ..addAll(List<double>.filled(points.length, mean));
      }
      stroke.positions
        ..clear()
        ..addAll(points);
      _restartLiveStrokeFold();
      return true;
    }
    return false;
  }

  /// Rewinds the live stroke fold to the stroke-start baseline and voids any
  /// fold in flight.
  void _restartLiveStrokeFold() {
    _liveStrokeFolds.invalidate();
    final ui.Image? origin = _strokeBaselineDisplayOrigin;
    if (origin != null && !identical(_strokeBaselineDisplay, origin)) {
      _strokeBaselineDisplay?.dispose();
      _strokeBaselineDisplay = origin;
    }
    _strokeFoldedActionIndex = _strokeBaselineActionCount;
    _strokeFoldedPointCount = AppMath.zero;
  }

  /// Draws the in-progress actions/segments not yet folded into the baseline,
  /// starting at ([_strokeFoldedActionIndex], [_strokeFoldedPointCount]).
  void _renderInProgressTail(ui.Canvas canvas) {
    _renderStrokeRange(
      canvas,
      fromIndex: _strokeFoldedActionIndex,
      fromPoint: _strokeFoldedPointCount,
    );
  }

  /// Draws the stroke from ([fromIndex], [fromPoint]) to the end of the stack.
  /// [lastActionPointLimit] caps how many points of the last action are drawn
  /// (a partial fold); null draws them all.
  void _renderStrokeRange(
    ui.Canvas canvas, {
    required int fromIndex,
    required int fromPoint,
    int? lastActionPointLimit,
  }) {
    final int count = actionStack.length;
    for (int index = fromIndex; index < count; index++) {
      final UserActionDrawing action = actionStack[index];
      final int length = action.positions.length;
      final int start = index == fromIndex ? fromPoint : AppMath.zero;
      final int end = index == count - AppMath.one && lastActionPointLimit != null
          ? min(lastActionPointLimit, length)
          : length;
      if (start <= AppMath.zero && end == length) {
        this._renderAction(canvas, action);
      } else if (end > start && action is StrokeAction) {
        _renderPartialStroke(canvas, action, start, end);
      }
    }
  }

  /// Draws points [start]..[end) of a partially foldable [action], restarting
  /// one point back so the new segments join the folded ones.
  void _renderPartialStroke(ui.Canvas canvas, StrokeAction action, int start, int end) {
    final int from = max(AppMath.zero, start - AppMath.one);
    final List<double>? pressures = action.pressures;
    final List<double>? pressureRange = pressures != null && pressures.length == action.positions.length
        ? pressures.sublist(from, end)
        : null;
    this._paintWithinAlphaLock(
      canvas,
      action,
      () => this._renderStrokeAction(canvas, action, action.positions.sublist(from, end), pressureRange),
    );
  }

  /// Whether [action] can be split mid-way without a visible seam.
  ///
  /// Pencil/eraser segments partition the polyline. (Under the alpha lock a
  /// pencil's pieces are blended rather than replaced, so there it must be
  /// opaque like the brush.) A solid, opaque brush is
  /// one filled outline whose pieces overlap only inside the shared round cap,
  /// which is invisible when opaque; a translucent or soft (blurred) brush
  /// would double up there, so it only ever folds whole.
  bool _isPartiallyFoldable(UserActionDrawing action) {
    if (action is! StrokeAction) {
      return false;
    }
    switch (action.action) {
      case ActionType.pencil:
      case ActionType.eraser:
        return !action.alphaLocked || action.brush.color.a >= AppVisual.full;
      case ActionType.brush:
        final List<double>? pressures = action.pressures;
        return action.brush.style == BrushStyle.solid &&
            action.brush.color.a >= AppVisual.full &&
            (pressures == null || pressures.length == action.positions.length);
      default:
        return false;
    }
  }

  /// Starts a mid-stroke fold once the un-baked tail drawn on top of
  /// [baseline] has outgrown [AppInteraction.strokePreviewFoldThreshold].
  void _foldLiveStrokeIfTailLarge(ui.Image baseline) {
    if (_liveStrokeFoldInFlight) {
      return;
    }
    final int count = actionStack.length;
    final int fromIndex = _strokeFoldedActionIndex;
    final int fromPoint = _strokeFoldedPointCount;
    if (fromIndex >= count) {
      return;
    }
    final UserActionDrawing last = actionStack[count - AppMath.one];
    final bool cursorOnLast = fromIndex == count - AppMath.one;
    final int pendingPoints = last.positions.length - (cursorOnLast ? fromPoint : AppMath.zero);
    if (count - fromIndex <= AppInteraction.strokePreviewFoldThreshold &&
        pendingPoints <= AppInteraction.strokePreviewFoldThreshold) {
      return;
    }
    // The last point stays live: the pen-lift taper may still rewrite its
    // pressure.
    final int foldablePoints = _isPartiallyFoldable(last)
        ? max(AppMath.zero, last.positions.length - AppMath.one)
        : AppMath.zero;
    final int targetPoint = cursorOnLast ? max(fromPoint, foldablePoints) : foldablePoints;
    if (cursorOnLast && targetPoint <= fromPoint) {
      return;
    }
    unawaited(
      _foldLiveStroke(
        baseline: baseline,
        fromIndex: fromIndex,
        fromPoint: fromPoint,
        last: last,
        lastIndex: count - AppMath.one,
        targetPoint: targetPoint,
      ),
    );
  }

  /// Renders [baseline] plus the stroke up to ([lastIndex], [targetPoint])
  /// into a new baseline and advances the fold cursor, unless the stroke or
  /// baseline changed meanwhile.
  Future<void> _foldLiveStroke({
    required ui.Image baseline,
    required int fromIndex,
    required int fromPoint,
    required UserActionDrawing last,
    required int lastIndex,
    required int targetPoint,
  }) async {
    _liveStrokeFoldInFlight = true;
    final int fold = _liveStrokeFolds.current;
    final ui.Image folded;
    try {
      folded = await renderCanvasImage(
        width: baseline.width,
        height: baseline.height,
        draw: (ui.Canvas canvas) {
          canvas.drawImage(baseline, Offset.zero, Paint());
          canvas.scale(baseline.width / size.width, baseline.height / size.height);
          _renderStrokeRange(
            canvas,
            fromIndex: fromIndex,
            fromPoint: fromPoint,
            lastActionPointLimit: targetPoint,
          );
        },
      );
    } finally {
      _liveStrokeFoldInFlight = false;
    }
    final bool stillCurrent =
        isUserDrawing &&
        _liveStrokeFolds.isCurrent(fold) &&
        identical(_strokeBaselineDisplay, baseline) &&
        _strokeFoldedActionIndex == fromIndex &&
        _strokeFoldedPointCount == fromPoint &&
        actionStack.length > lastIndex &&
        identical(actionStack[lastIndex], last);
    if (!stillCurrent) {
      folded.dispose();
      return;
    }
    _strokeBaselineDisplay = folded;
    if (!identical(baseline, _strokeBaselineDisplayOrigin)) {
      baseline.dispose();
    }
    _strokeFoldedActionIndex = lastIndex;
    _strokeFoldedPointCount = targetPoint;
  }
}

/// Strokes whose points form a path that QuickShape may rewrite.
const Set<ActionType> _freehandActions = <ActionType>{ActionType.pencil, ActionType.brush, ActionType.eraser};
