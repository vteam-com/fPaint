part of 'shell_top_bar.dart';

/// How the selection group presents itself in a given toolbar layout.
enum _SelectionGroupLayout {
  /// The sub-toolbar at full width when a selection is active (wide layout).
  fixed,

  /// The sub-toolbar scrolling horizontally when width is short (responsive layout).
  scrollable,

  /// Only the selector toggle: the options have their own bar on the canvas.
  toggleOnly,
}

/// Responsive toolbar domain that keeps related actions inside one shared surface.
class _ToolbarActionGroup {
  const _ToolbarActionGroup({
    required this.actions,
    required this.spacing,
    this.minimumVisibleActions = AppMath.zero,
    this.isHorizontallyScrollable = false,
    this.usesCustomSurface = false,
  });

  final List<_ToolbarActionEntry> actions;
  final double spacing;
  final int minimumVisibleActions;
  final bool isHorizontallyScrollable;
  final bool usesCustomSurface;
}

/// Lowest-priority action that can still be removed from a responsive group.
class _ToolbarActionRemovalCandidate {
  const _ToolbarActionRemovalCandidate({
    required this.groupIndex,
    required this.actionIndex,
    required this.action,
  });

  final int groupIndex;
  final int actionIndex;
  final _ToolbarActionEntry action;
}

/// Builds every top-toolbar group: the single source of toolbar buttons for
/// both the wide and the responsive layouts.
///
/// [selectionLayout] picks how the selection group fits the caller's layout.
List<_ToolbarActionGroup> _buildToolbarActionGroups({
  required BuildContext context,
  required ShellProvider shellProvider,
  required AppProvider appProvider,
  required InteractionLayoutProfile interactionProfile,
  required List<_ToolbarActionEntry> primaryActions,
  required _SelectionGroupLayout selectionLayout,
}) {
  final AppLocalizations l10n = context.l10n;
  final bool isSelecting = appProvider.isSelecting;
  final bool canUndo = appProvider.undoProvider.canUndo;
  final bool canRedo = appProvider.undoProvider.canRedo;
  final bool showSelectionSubToolbar = selectionLayout != _SelectionGroupLayout.toggleOnly && isSelecting;
  final bool selectionScrollable = selectionLayout == _SelectionGroupLayout.scrollable;
  final Widget selectorToggleButton = _buildSelectorToggleButton(
    appProvider: appProvider,
    l10n: l10n,
    hasActiveSelection: isSelecting,
    interactionProfile: interactionProfile,
  );

  return <_ToolbarActionGroup>[
    _ToolbarActionGroup(
      actions: primaryActions.take(AppMath.four).toList(),
      spacing: interactionProfile.toolbarSpacing(AppSpacing.small),
    ),
    _ToolbarActionGroup(
      actions: primaryActions.skip(AppMath.four).toList(),
      spacing: interactionProfile.toolbarSpacing(AppSpacing.small),
    ),
    _ToolbarActionGroup(
      actions: <_ToolbarActionEntry>[
        _iconEntry(
          _buildUndoRedoButton(
            interactionProfile: interactionProfile,
            enabled: canUndo,
            key: Keys.floatActionUndo,
            command: AppCommand.undo,
            historyLabel: appProvider.undoProvider.getHistoryStringForUndo(),
            action: appProvider.undoAction,
          ),
          interactionProfile,
          _ToolbarActionImportance.critical,
        ),
        _iconEntry(
          _buildUndoRedoButton(
            interactionProfile: interactionProfile,
            enabled: canRedo,
            key: Keys.floatActionRedo,
            command: AppCommand.redo,
            historyLabel: appProvider.undoProvider.getHistoryStringForRedo(),
            action: appProvider.redoAction,
          ),
          interactionProfile,
          _ToolbarActionImportance.medium,
        ),
      ],
      spacing: interactionProfile.toolbarSpacing(interactionProfile.buttonSpacing),
      minimumVisibleActions: AppMath.one,
    ),
    _ToolbarActionGroup(
      actions: <_ToolbarActionEntry>[
        _ToolbarActionEntry(
          child: showSelectionSubToolbar
              ? buildSelectionSubToolbar(
                  context: context,
                  shellProvider: shellProvider,
                  appProvider: appProvider,
                  interactionProfile: interactionProfile,
                  horizontallyScrollable: selectionScrollable,
                  trailingToggleButton: selectorToggleButton,
                )
              : selectorToggleButton,
          estimatedWidth: showSelectionSubToolbar
              ? estimateSelectionSubToolbarWidth(
                  _iconActionWidth(interactionProfile),
                  hasVisibleSelection: appProvider.selectorModel.isVisible,
                  includeToggleButton: true,
                  spacing: interactionProfile.toolbarSpacing(AppSpacing.small),
                )
              : _iconActionWidth(interactionProfile),
          importance: _ToolbarActionImportance.critical,
        ),
      ],
      spacing: interactionProfile.toolbarSpacing(interactionProfile.buttonSpacing),
      minimumVisibleActions: AppMath.one,
      isHorizontallyScrollable: selectionScrollable && showSelectionSubToolbar,
      usesCustomSurface: showSelectionSubToolbar,
    ),
    _ToolbarActionGroup(
      actions: <_ToolbarActionEntry>[
        _iconEntry(
          _buildZoomButton(
            key: Keys.floatActionZoomOut,
            shellProvider: shellProvider,
            view: appProvider.viewCommands,
            interactionProfile: interactionProfile,
            command: AppCommand.zoomOut,
            label: l10n.shortcutZoomOut,
            scaleDelta: AppVisual.shrink,
          ),
          interactionProfile,
          _ToolbarActionImportance.medium,
        ),
        _ToolbarActionEntry(
          child: _buildCenterAndDimensionButton(l10n, shellProvider, appProvider, interactionProfile),
          estimatedWidth: _toolbarCenterActionEstimatedWidth,
          importance: _ToolbarActionImportance.critical,
        ),
        // Only offered while the view is actually rotated: free rotation is easy to
        // enter by accident and otherwise hard to leave by hand.
        if (appProvider.layers.isRotated)
          _iconEntry(
            buildToolbarIconButton(
              key: Keys.floatActionResetRotation,
              tooltip: l10n.resetViewRotation,
              icon: AppIcon.resetRotation,
              interactionProfile: interactionProfile,
              onPressed: () {
                shellProvider.canvasPlacement = CanvasAutoPlacement.manual;
                appProvider.viewCommands.resetCanvasRotation();
              },
            ),
            interactionProfile,
            _ToolbarActionImportance.medium,
          ),
        _iconEntry(
          _buildZoomButton(
            key: Keys.floatActionZoomIn,
            shellProvider: shellProvider,
            view: appProvider.viewCommands,
            interactionProfile: interactionProfile,
            command: AppCommand.zoomIn,
            label: l10n.shortcutZoomIn,
            scaleDelta: AppVisual.enlarge,
          ),
          interactionProfile,
          _ToolbarActionImportance.medium,
        ),
      ],
      spacing: interactionProfile.toolbarSpacing(interactionProfile.buttonSpacing),
      minimumVisibleActions: AppMath.one,
    ),
  ];
}

/// Selects grouped toolbar domains and prunes only inside each domain when space is tight.
///
/// Losing one zoom button drops the other too: zooming out with no way back in
/// reads as broken.
List<_ToolbarActionGroup> _selectResponsiveToolbarActionGroups({
  required List<_ToolbarActionGroup> groups,
  required InteractionLayoutProfile interactionProfile,
  required double maxWidth,
  required double groupSpacing,
}) {
  if (maxWidth <= AppMath.zero) {
    return const <_ToolbarActionGroup>[];
  }

  final List<List<_ToolbarActionEntry>> visibleActionsByGroup = groups
      .map<List<_ToolbarActionEntry>>(
        (_ToolbarActionGroup group) => List<_ToolbarActionEntry>.from(group.actions),
      )
      .toList();

  double requiredWidth = _estimateToolbarGroupsWidth(
    groups: groups,
    visibleActionsByGroup: visibleActionsByGroup,
    interactionProfile: interactionProfile,
    groupSpacing: groupSpacing,
  );

  while (requiredWidth > maxWidth) {
    final _ToolbarActionRemovalCandidate? removalCandidate = _findLeastImportantResponsiveGroupAction(
      groups: groups,
      visibleActionsByGroup: visibleActionsByGroup,
    );
    if (removalCandidate == null) {
      break;
    }

    visibleActionsByGroup[removalCandidate.groupIndex].removeAt(removalCandidate.actionIndex);
    requiredWidth = _estimateToolbarGroupsWidth(
      groups: groups,
      visibleActionsByGroup: visibleActionsByGroup,
      interactionProfile: interactionProfile,
      groupSpacing: groupSpacing,
    );
  }

  for (final List<_ToolbarActionEntry> actions in visibleActionsByGroup) {
    final List<_ToolbarActionEntry> zoomButtons = actions.where(_isZoomButton).toList();
    if (zoomButtons.length == AppMath.one) {
      actions.remove(zoomButtons.single);
    }
  }

  final List<_ToolbarActionGroup> resolvedGroups = <_ToolbarActionGroup>[];
  for (int index = AppMath.zero; index < groups.length; index++) {
    final List<_ToolbarActionEntry> visibleActions = visibleActionsByGroup[index];
    if (visibleActions.isEmpty) {
      continue;
    }

    resolvedGroups.add(
      _ToolbarActionGroup(
        actions: visibleActions,
        spacing: groups[index].spacing,
        isHorizontallyScrollable: groups[index].isHorizontallyScrollable,
        usesCustomSurface: groups[index].usesCustomSurface,
      ),
    );
  }

  return resolvedGroups;
}

/// Whether [entry] is the zoom-in or the zoom-out button.
bool _isZoomButton(_ToolbarActionEntry entry) =>
    entry.child.key == Keys.floatActionZoomIn || entry.child.key == Keys.floatActionZoomOut;

/// Estimates the total width of the currently visible grouped toolbar domains.
double _estimateToolbarGroupsWidth({
  required List<_ToolbarActionGroup> groups,
  required List<List<_ToolbarActionEntry>> visibleActionsByGroup,
  required InteractionLayoutProfile interactionProfile,
  required double groupSpacing,
}) {
  double requiredWidth = AppMath.zero.toDouble();
  int visibleGroupCount = AppMath.zero;

  for (int index = AppMath.zero; index < groups.length; index++) {
    final List<_ToolbarActionEntry> visibleActions = visibleActionsByGroup[index];
    if (visibleActions.isEmpty) {
      continue;
    }

    requiredWidth += _estimateToolbarGroupWidth(
      actions: visibleActions,
      interactionProfile: interactionProfile,
      spacing: groups[index].spacing,
    );
    if (visibleGroupCount > AppMath.zero) {
      requiredWidth += groupSpacing;
    }
    visibleGroupCount++;
  }

  return requiredWidth;
}

/// Estimates one grouped toolbar domain including its shared surface padding.
///
/// A scrollable domain counts in full too, so less important actions make way
/// before any of its own scroll out of view.
double _estimateToolbarGroupWidth({
  required List<_ToolbarActionEntry> actions,
  required InteractionLayoutProfile interactionProfile,
  required double spacing,
}) {
  if (actions.isEmpty) {
    return AppMath.zero.toDouble();
  }

  return _estimateToolbarActionWidth(actions, spacing) + interactionProfile.toolbarSurfacePadding * AppMath.pair;
}

/// Finds the next removable action while preserving at least one action in required groups.
_ToolbarActionRemovalCandidate? _findLeastImportantResponsiveGroupAction({
  required List<_ToolbarActionGroup> groups,
  required List<List<_ToolbarActionEntry>> visibleActionsByGroup,
}) {
  _ToolbarActionRemovalCandidate? removalCandidate;

  for (int groupIndex = visibleActionsByGroup.length - AppMath.one; groupIndex >= AppMath.zero; groupIndex--) {
    final List<_ToolbarActionEntry> visibleActions = visibleActionsByGroup[groupIndex];
    if (visibleActions.length <= groups[groupIndex].minimumVisibleActions) {
      continue;
    }

    final int actionIndex = _indexOfLeastImportantAction(visibleActions);
    if (actionIndex < AppMath.zero) {
      continue;
    }

    final _ToolbarActionEntry action = visibleActions[actionIndex];
    if (removalCandidate == null || action.importance.index > removalCandidate.action.importance.index) {
      removalCandidate = _ToolbarActionRemovalCandidate(
        groupIndex: groupIndex,
        actionIndex: actionIndex,
        action: action,
      );
    }
  }

  return removalCandidate;
}
