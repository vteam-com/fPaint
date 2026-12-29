import 'dart:math' as math;

import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/shortcut_tooltip.dart';
import 'package:fpaint/helpers/shortcuts_constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_command.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/command_shortcut.dart';
import 'package:fpaint/models/selection_command.dart';
import 'package:fpaint/panels/side_panel/menu.dart';
import 'package:fpaint/panels/side_panel/recent_files_dialog.dart';
import 'package:fpaint/panels/side_panel/share_panel.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/canvas_view_commands.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/shell_selection_sub_toolbar.dart';
import 'package:fpaint/widgets/toolbar_icon_button.dart';
import 'package:fpaint/widgets/update_button.dart';
import 'package:fpaint/workflows/import_files.dart';
import 'package:fpaint/workflows/quit_confirmation.dart';

part 'shell_top_bar_responsive_groups.dart';

const String _canvasZoomAndSizeFormat = '{zoom}%\n{width}\n{height}';
const String _canvasZoomFormat = '{zoom}%';
const String _placeholderZoom = '{zoom}';
const String _placeholderWidth = '{width}';
const String _placeholderHeight = '{height}';
const double _toolbarCenterActionEstimatedWidth = AppLayout.toolbarButtonWidth;
const double _shellTopBarPreviewWidth = AppLayout.sidePanelExpandedMin;

/// Estimated width of one icon action at [profile]'s icon size, so the
/// responsive toolbar keeps more actions at denser (mouse) sizing.
double _iconActionWidth(InteractionLayoutProfile profile) =>
    math.max(profile.iconSize + AppSpacing.medium + AppSpacing.medium, profile.toolbarButtonSize);

enum _ToolbarActionImportance {
  critical,
  medium,
  low,
  lowest,
}

class _ToolbarActionEntry {
  const _ToolbarActionEntry({
    required this.child,
    required this.estimatedWidth,
    required this.importance,
  });

  final Widget child;
  final double estimatedWidth;
  final _ToolbarActionImportance importance;
}

/// Full-width top toolbar combining shell actions and canvas controls.
class ShellTopBar extends StatelessWidget {
  const ShellTopBar({
    super.key,
    required this.appProvider,
    required this.shellProvider,
    this.isNarrow = false,
    this.isFloating = false,
    this.hasSelectionBar = false,
  });

  /// Current application state used by toolbar actions.
  final AppProvider appProvider;

  /// Whether the selection options have their own bar on the canvas: the
  /// toolbar then keeps only their toggle.
  final bool hasSelectionBar;

  /// Whether the toolbar floats over a canvas that fills the screen. The
  /// compact layout's always does.
  final bool isFloating;

  /// Whether the editor is phone-narrow: the groups then sit closer together,
  /// and the zoom buttons show as a pair or not at all.
  final bool isNarrow;

  /// Current shell state used by layout and toolbar actions.
  final ShellProvider shellProvider;
  @override
  Widget build(BuildContext context) {
    final InteractionLayoutProfile interactionProfile = shellProvider.interactionLayoutProfile;
    final AppLocalizations l10n = context.l10n;
    final Widget? leadingToolbarButton = _buildLeadingButton(l10n, interactionProfile);

    // A floating toolbar lies over the artwork: each control brings its own
    // surface, and a touch between them reaches the canvas.
    final bool isFloating = this.isFloating || shellProvider.deviceSizeSmall;
    final double groupSpacing = isNarrow ? AppSpacing.small : interactionProfile.buttonSpacing;
    final Widget controls = Row(
      children: <Widget>[
        if (leadingToolbarButton != null) _onSurface(leadingToolbarButton, interactionProfile, isFloating: isFloating),
        Expanded(
          child: Padding(
            // A thin vertical inset keeps the grouped surfaces off the bar
            // edges, like native desktop toolbars.
            padding: EdgeInsets.symmetric(
              horizontal: isNarrow ? AppMath.zero.toDouble() : groupSpacing,
              vertical: AppSpacing.thin,
            ),
            child: _buildResponsiveToolbarActions(
              context,
              shellProvider,
              appProvider,
              interactionProfile,
              groupSpacing: groupSpacing,
              hasSelectionBar: hasSelectionBar,
              isSpreadOut: isNarrow,
              hasLeadingButton: leadingToolbarButton != null,
            ),
          ),
        ),
        UpdateButton(
          interactionProfile: interactionProfile,
          confirmQuit: (BuildContext context) => confirmQuitWithUnsavedChanges(
            layers: appProvider.layers,
            context: context,
          ),
        ),
        _onSurface(const MainMenu(), interactionProfile, isFloating: isFloating),
      ],
    );

    if (isFloating) {
      // Clear of the notch, the Dynamic Island and the rounded screen corners,
      // and in line with the controls along the bottom.
      return SafeArea(
        bottom: false,
        minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
        child: controls,
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.shellChromeBackground,
        border: Border(
          bottom: BorderSide(
            color: AppColors.shellChromeDivider,
            width: AppStroke.thin,
          ),
        ),
      ),
      child: controls,
    );
  }

  /// The shell button at the left end, or null when the toolbar has none.
  ///
  /// The compact tool strip opens the panel, so there the button shows only
  /// while the shell is hidden, strip included, to bring it back by touch.
  Widget? _buildLeadingButton(AppLocalizations l10n, InteractionLayoutProfile interactionProfile) {
    final String tooltip = tooltipWithShortcut(
      l10n.menuTooltip,
      singleKeyShortcut(ShortcutKeys.tab),
    )!;
    if (shellProvider.deviceSizeSmall == false) {
      return _buildDesktopShellCycleButton(
        shellProvider: shellProvider,
        tooltip: tooltip,
        interactionProfile: interactionProfile,
      );
    }
    if (shellProvider.shellMode != ShellMode.hidden) {
      return null;
    }
    return buildToolbarIconButton(
      key: Keys.floatActionMenuToggle,
      tooltip: tooltip,
      icon: AppIcon.menu,
      interactionProfile: interactionProfile,
      onPressed: () {
        Future<void>.microtask(() => shellProvider.shellMode = ShellMode.full);
      },
    );
  }

  /// Gives a lone [button] the surface the grouped ones have when it floats
  /// over the artwork.
  Widget _onSurface(Widget button, InteractionLayoutProfile interactionProfile, {required bool isFloating}) =>
      isFloating ? buildToolbarSurface(interactionProfile: interactionProfile, child: button) : button;
}

/// Builds the desktop shell control that cycles expanded, narrow, and hidden states.
Widget _buildDesktopShellCycleButton({
  required ShellProvider shellProvider,
  required String tooltip,
  required InteractionLayoutProfile interactionProfile,
}) {
  return buildToolbarIconButton(
    key: Keys.floatActionToggle,
    tooltip: tooltip,
    icon: _desktopShellCycleIcon(shellProvider),
    interactionProfile: interactionProfile,
    onPressed: () {
      Future<void>.microtask(() => _cycleDesktopShellState(shellProvider));
    },
  );
}

AppIcon _desktopShellCycleIcon(ShellProvider shellProvider) {
  if (shellProvider.shellMode == ShellMode.hidden) {
    return AppIcon.menu;
  }
  if (shellProvider.isSidePanelExpanded) {
    return AppIcon.keyboardDoubleArrowLeft;
  }
  return AppIcon.arrowDropDown;
}

/// Rotates the desktop shell button through expanded, narrow, and hidden states.
void _cycleDesktopShellState(ShellProvider shellProvider) {
  if (shellProvider.shellMode == ShellMode.hidden) {
    shellProvider.shellMode = ShellMode.full;
    shellProvider.isSidePanelExpanded = true;
    return;
  }

  if (shellProvider.isSidePanelExpanded) {
    shellProvider.isSidePanelExpanded = false;
    return;
  }

  shellProvider.shellMode = ShellMode.hidden;
}

/// Builds the responsive middle strip for the top toolbar.
///
/// With [isSpreadOut] the groups share the whole strip with even gaps, the ones
/// before the menu and after a leading button included, instead of sitting
/// together in its middle.
Widget _buildResponsiveToolbarActions(
  BuildContext context,
  ShellProvider shellProvider,
  AppProvider appProvider,
  InteractionLayoutProfile interactionProfile, {
  required double groupSpacing,
  required bool hasSelectionBar,
  required bool isSpreadOut,
  required bool hasLeadingButton,
}) {
  final bool hasLeadingGap = isSpreadOut && hasLeadingButton;
  final int endGapCount = isSpreadOut ? (hasLeadingGap ? AppMath.pair : AppMath.one) : AppMath.zero;

  return ListenableBuilder(
    listenable: appProvider.toolbarActionsListenable,
    builder: (BuildContext _, Widget? _) {
      return LayoutBuilder(
        builder: (BuildContext _, BoxConstraints constraints) {
          final List<_ToolbarActionEntry> primaryActions = _buildPrimaryToolbarActionEntries(
            context,
            shellProvider,
            appProvider,
            interactionProfile,
          );
          if (shellProvider.deviceSizeSmall == false) {
            final List<_ToolbarActionGroup> wideGroups = _buildToolbarActionGroups(
              context: context,
              shellProvider: shellProvider,
              appProvider: appProvider,
              interactionProfile: interactionProfile,
              primaryActions: primaryActions,
              selectionLayout: hasSelectionBar ? _SelectionGroupLayout.toggleOnly : _SelectionGroupLayout.fixed,
            );
            final double fullToolbarWidth = _estimateToolbarGroupsWidth(
              groups: wideGroups,
              visibleActionsByGroup: <List<_ToolbarActionEntry>>[
                for (final _ToolbarActionGroup group in wideGroups) group.actions,
              ],
              interactionProfile: interactionProfile,
              groupSpacing: groupSpacing,
            );

            if (constraints.maxWidth >= fullToolbarWidth) {
              return _buildWideToolbarRow(wideGroups, interactionProfile);
            }
          }

          final List<_ToolbarActionGroup> visibleGroups = _selectResponsiveToolbarActionGroups(
            groups: _buildToolbarActionGroups(
              context: context,
              shellProvider: shellProvider,
              appProvider: appProvider,
              interactionProfile: interactionProfile,
              primaryActions: _filterToolbarActionsForViewport(
                actions: primaryActions,
                shellProvider: shellProvider,
              ),
              selectionLayout: hasSelectionBar ? _SelectionGroupLayout.toggleOnly : _SelectionGroupLayout.scrollable,
            ),
            interactionProfile: interactionProfile,
            maxWidth: constraints.maxWidth - groupSpacing * endGapCount,
            groupSpacing: groupSpacing,
          );

          if (visibleGroups.isEmpty) {
            return const SizedBox.shrink();
          }

          return Align(
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: isSpreadOut ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
              spacing: groupSpacing,
              children: <Widget>[
                if (hasLeadingGap) const SizedBox.shrink(),
                for (final _ToolbarActionGroup group in visibleGroups)
                  _buildResponsiveToolbarGroupWidget(group, interactionProfile),
                if (isSpreadOut) const SizedBox.shrink(),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Builds one responsive toolbar domain, allowing configured domains to scroll
/// horizontally instead of overflowing the overall toolbar row.
Widget _buildResponsiveToolbarGroupWidget(
  _ToolbarActionGroup group,
  InteractionLayoutProfile interactionProfile,
) {
  final Widget groupWidget = _buildToolbarGroupSurface(group, interactionProfile);

  if (group.isHorizontallyScrollable == false) {
    return groupWidget;
  }

  return Flexible(child: groupWidget);
}

/// Wraps one icon-sized [child] as a toolbar entry of [importance].
_ToolbarActionEntry _iconEntry(
  Widget child,
  InteractionLayoutProfile interactionProfile,
  _ToolbarActionImportance importance,
) {
  return _ToolbarActionEntry(
    child: child,
    estimatedWidth: _iconActionWidth(interactionProfile),
    importance: importance,
  );
}

/// Builds a lowest-priority canvas transform entry that runs [transform] with
/// its undo label [label], then refits the canvas to the view.
_ToolbarActionEntry _canvasTransformEntry({
  required ShellProvider shellProvider,
  required InteractionLayoutProfile interactionProfile,
  required String label,
  required AppIcon icon,
  required Future<void> Function(String label) transform,
}) {
  return _iconEntry(
    buildToolbarIconButton(
      tooltip: label,
      icon: icon,
      interactionProfile: interactionProfile,
      onPressed: () async {
        await transform(label);
        shellProvider.requestCanvasFit();
      },
    ),
    interactionProfile,
    _ToolbarActionImportance.lowest,
  );
}

/// Builds the primary document actions shown on wide desktop toolbars.
List<_ToolbarActionEntry> _buildPrimaryToolbarActionEntries(
  BuildContext context,
  ShellProvider shellProvider,
  AppProvider appProvider,
  InteractionLayoutProfile interactionProfile,
) {
  final AppLocalizations l10n = context.l10n;

  return <_ToolbarActionEntry>[
    _iconEntry(
      buildToolbarIconButton(
        tooltip: l10n.startOverTooltip,
        icon: AppCommand.newDocument.icon,
        interactionProfile: interactionProfile,
        onPressed: () => onFileNew(context),
      ),
      interactionProfile,
      _ToolbarActionImportance.lowest,
    ),
    _iconEntry(
      buildToolbarIconButton(
        tooltip: AppCommand.importFile.tooltip(l10n.importTooltip),
        icon: AppCommand.importFile.icon,
        interactionProfile: interactionProfile,
        onPressed: () => showImportSheet(context),
      ),
      interactionProfile,
      _ToolbarActionImportance.low,
    ),
    _iconEntry(
      buildToolbarIconButton(
        key: Keys.sidePanelExportButton,
        tooltip: l10n.exportTooltip,
        icon: AppCommand.exportFile.icon,
        interactionProfile: interactionProfile,
        onPressed: () => sharePanel(context),
      ),
      interactionProfile,
      _ToolbarActionImportance.low,
    ),
    _iconEntry(
      buildToolbarIconButton(
        key: Keys.floatActionPaste,
        tooltip: AppCommand.paste.tooltip(l10n.paste),
        icon: AppCommand.paste.icon,
        interactionProfile: interactionProfile,
        onPressed: () {
          Future<void>.microtask(() => appProvider.paste());
        },
      ),
      interactionProfile,
      _ToolbarActionImportance.low,
    ),
    _canvasTransformEntry(
      shellProvider: shellProvider,
      interactionProfile: interactionProfile,
      label: l10n.rotateCanvasTooltip,
      icon: AppIcon.rotate90DegreesCw,
      transform: appProvider.viewCommands.rotateCanvas90,
    ),
    _canvasTransformEntry(
      shellProvider: shellProvider,
      interactionProfile: interactionProfile,
      label: l10n.flipHorizontalTooltip,
      icon: AppIcon.flipHorizontal,
      transform: appProvider.viewCommands.flipCanvasHorizontal,
    ),
    _canvasTransformEntry(
      shellProvider: shellProvider,
      interactionProfile: interactionProfile,
      label: l10n.flipVerticalTooltip,
      icon: AppIcon.flipVertical,
      transform: appProvider.viewCommands.flipCanvasVertical,
    ),
  ];
}

/// Builds the wide desktop toolbar with every group spread across the strip.
Widget _buildWideToolbarRow(List<_ToolbarActionGroup> groups, InteractionLayoutProfile interactionProfile) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      for (final _ToolbarActionGroup group in groups) _buildToolbarGroupSurface(group, interactionProfile),
    ],
  );
}

/// Filters toolbar actions using the current viewport-level priority floor.
List<_ToolbarActionEntry> _filterToolbarActionsForViewport({
  required List<_ToolbarActionEntry> actions,
  required ShellProvider shellProvider,
}) {
  if (shellProvider.deviceSizeSmall == false) {
    return actions;
  }

  return actions
      .where(
        (_ToolbarActionEntry entry) => entry.importance.index <= _ToolbarActionImportance.medium.index,
      )
      .toList();
}

/// Estimates the width of [actions] including inter-button spacing.
double _estimateToolbarActionWidth(
  List<_ToolbarActionEntry> actions,
  double spacing,
) {
  double requiredWidth = AppMath.zero.toDouble();

  for (int index = AppMath.zero; index < actions.length; index++) {
    requiredWidth += actions[index].estimatedWidth;
    if (index > AppMath.zero) {
      requiredWidth += spacing;
    }
  }

  return requiredWidth;
}

/// Returns the least important action, preferring later actions when tied.
int _indexOfLeastImportantAction(List<_ToolbarActionEntry> actions) {
  int removalIndex = -AppMath.one;

  for (int index = actions.length - AppMath.one; index >= AppMath.zero; index--) {
    if (removalIndex < AppMath.zero || actions[index].importance.index > actions[removalIndex].importance.index) {
      removalIndex = index;
    }
  }

  return removalIndex;
}

/// Wraps one toolbar group in its shared surface, unless it brings its own.
Widget _buildToolbarGroupSurface(_ToolbarActionGroup group, InteractionLayoutProfile interactionProfile) {
  if (group.usesCustomSurface) {
    return group.actions.single.child;
  }

  return _buildToolbarButtonGroup(
    children: group.actions.map((_ToolbarActionEntry entry) => entry.child).toList(),
    interactionProfile: interactionProfile,
    spacing: group.spacing,
  );
}

/// Builds a toolbar button group, collapsing empty groups out of the layout.
Widget _buildToolbarButtonGroup({
  required List<Widget> children,
  required InteractionLayoutProfile interactionProfile,
  required double spacing,
}) {
  if (children.isEmpty) {
    return const SizedBox.shrink();
  }

  return buildToolbarSurface(
    interactionProfile: interactionProfile,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: spacing,
      children: children,
    ),
  );
}

/// Builds the selector toggle floating action button.
Widget _buildSelectorToggleButton({
  required AppProvider appProvider,
  required AppLocalizations l10n,
  required bool hasActiveSelection,
  required InteractionLayoutProfile interactionProfile,
}) {
  return buildToolbarIconButton(
    key: Keys.floatActionSelector,
    tooltip: hasActiveSelection
        ? SelectionCommand.cancel.tooltip(l10n)
        : AppCommand.selector.tooltip(l10n.toolSelector),
    icon: hasActiveSelection ? SelectionCommand.cancel.icon : AppCommand.selector.icon,
    interactionProfile: interactionProfile,
    useSourceColors: hasActiveSelection,
    onPressed: () {
      Future<void>.microtask(() => appProvider.toggleSelectionOverlayFromFab());
    },
  );
}

/// Builds either the undo or redo FAB with history-aware tooltip content.
///
/// This keeps undo/redo construction in one place so both actions stay in sync
/// for enabled-state handling, shortcut labeling, and dispatch behavior.
Widget _buildUndoRedoButton({
  required InteractionLayoutProfile interactionProfile,
  required bool enabled,
  required Key key,
  required AppCommand command,
  required String historyLabel,
  required void Function() action,
}) {
  return _buildHistoryButton(
    key: key,
    icon: command.icon,
    tooltip: command.tooltip(historyLabel),
    action: action,
    interactionProfile: interactionProfile,
    enabled: enabled,
  );
}

/// Builds a shared floating action button for undo/redo history actions.
Widget _buildHistoryButton({
  required Key key,
  required AppIcon icon,
  required String tooltip,
  required void Function() action,
  required InteractionLayoutProfile interactionProfile,
  required bool enabled,
}) {
  return buildToolbarIconButton(
    key: key,
    tooltip: enabled ? tooltip : null,
    icon: icon,
    interactionProfile: interactionProfile,
    enabled: enabled,
    onPressed: () {
      Future<void>.microtask(action);
    },
  );
}

/// Builds a zoom control button that applies [scaleDelta] around the canvas center.
Widget _buildZoomButton({
  required Key key,
  required ShellProvider shellProvider,
  required CanvasViewCommands view,
  required InteractionLayoutProfile interactionProfile,
  required AppCommand command,
  required String label,
  required double scaleDelta,
}) {
  return buildToolbarIconButton(
    key: key,
    tooltip: command.tooltip(label),
    icon: command.icon,
    interactionProfile: interactionProfile,
    onPressed: () {
      Future<void>.microtask(() {
        shellProvider.canvasPlacement = CanvasAutoPlacement.manual;
        view.zoomAboutCenter(scaleDelta);
      });
    },
  );
}

/// Builds the center/fit control that recenter the canvas and displays zoom and size.
Widget _buildCenterAndDimensionButton(
  AppLocalizations l10n,
  ShellProvider shellProvider,
  AppProvider appProvider,
  InteractionLayoutProfile interactionProfile,
) {
  final String zoomPercentage = (appProvider.layers.scale * AppLimits.percentMax).toInt().toString();
  final String canvasWidth = appProvider.layers.size.width.toInt().toString();
  final String canvasHeight = appProvider.layers.size.height.toInt().toString();
  final String zoomAndSizeDetails = _canvasZoomAndSizeFormat
      .replaceFirst(_placeholderZoom, zoomPercentage)
      .replaceFirst(_placeholderWidth, canvasWidth)
      .replaceFirst(_placeholderHeight, canvasHeight);

  return AppButton(
    key: Keys.floatActionCenter,
    tooltip:
        '${tooltipWithShortcut(l10n.shortcutFitCanvasToView, ShortcutCommand.fitCanvasToView.shortcutLabel)!}\n$zoomAndSizeDetails',
    onPressed: () {
      Future<void>.microtask(() {
        shellProvider.requestCanvasFitAndRepaint(appProvider.viewCommands.repaintViewport);
      });
    },
    // As high as the icon buttons, so its surface matches theirs.
    constraints: BoxConstraints(
      minWidth: interactionProfile.toolbarButtonSize,
      minHeight: interactionProfile.toolbarButtonSize,
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: AppText(
        _canvasZoomFormat.replaceFirst(_placeholderZoom, zoomPercentage),
        textAlign: TextAlign.center,
        variant: AppTextVariant.body,
      ),
    ),
  );
}

/// Widget preview entry for [ShellTopBar].
@Preview(name: 'ShellTopBar')
Widget shellTopBarPreview() {
  final AppProvider appProvider = AppProvider();
  final ShellProvider shellProvider = ShellProvider();
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(_shellTopBarPreviewWidth, AppLayout.shellTopBarHeight)),
      child: Localizations(
        locale: const Locale('en'),
        delegates: AppLocalizations.localizationsDelegates,
        child: SizedBox(
          height: AppLayout.shellTopBarHeight,
          child: ShellTopBar(
            appProvider: appProvider,
            shellProvider: shellProvider,
          ),
        ),
      ),
    ),
  );
}
