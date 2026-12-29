import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/selection_command.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/selector_mode_display.dart';
import 'package:fpaint/models/selector_model.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/effect_preview_bottom_sheet.dart';
import 'package:fpaint/widgets/locked_layer_guard.dart';
import 'package:fpaint/widgets/toolbar_icon_button.dart';

/// Widget keys for the selection-mode buttons, in [SelectorMode] order.
const Map<SelectorMode, Key> _selectorModeKeys = <SelectorMode, Key>{
  SelectorMode.rectangle: Keys.toolSelectorModeRectangle,
  SelectorMode.circle: Keys.toolSelectorModeCircle,
  SelectorMode.line: Keys.toolSelectorModeLine,
  SelectorMode.lasso: Keys.toolSelectorModeLasso,
  SelectorMode.brush: Keys.toolSelectorModeBrush,
  SelectorMode.wand: Keys.toolSelectorModeWand,
};

final int _selectionModeButtonCount = SelectorMode.values.length;
const int _selectionClipboardButtonCount = AppMath.pair;

/// Add and Subtract only; both off means New (see the toggles below).
const int _selectionMathButtonCount = AppMath.pair;
const int _selectionInvertButtonCount = AppMath.one;
const int _selectionCanvasActionButtonCount = AppMath.one;
const int _selectionEffectsButtonCount = AppMath.one;
const int _selectionToggleButtonCount = AppMath.one;

/// Estimates the width needed by the selection sub-toolbar, with buttons of
/// [toolbarIconActionEstimatedWidth] sitting [spacing] apart.
///
/// The per-group counts must match what [buildSelectionSubToolbar] renders;
/// a widget test pins the two together.
double estimateSelectionSubToolbarWidth(
  double toolbarIconActionEstimatedWidth, {
  required bool hasVisibleSelection,
  bool includeToggleButton = false,
  double spacing = AppSpacing.small,
}) {
  int totalButtons = _selectionButtonCount(hasVisibleSelection: hasVisibleSelection);

  if (includeToggleButton) {
    totalButtons += _selectionToggleButtonCount;
  }

  return (totalButtons * toolbarIconActionEstimatedWidth) + ((totalButtons - AppMath.one) * spacing);
}

/// The number of buttons [_buildSelectionButtons] returns.
int _selectionButtonCount({required bool hasVisibleSelection}) {
  if (!hasVisibleSelection) {
    return _selectionModeButtonCount;
  }
  return _selectionModeButtonCount +
      _selectionClipboardButtonCount +
      _selectionMathButtonCount +
      _selectionInvertButtonCount +
      _selectionCanvasActionButtonCount +
      _selectionEffectsButtonCount;
}

/// Builds the selection-focused sub-toolbar embedded in the top shell toolbar.
///
/// With [horizontallyScrollable] the buttons narrow to fit side by side, and
/// scroll at their full size where even that is not enough.
Widget buildSelectionSubToolbar({
  required BuildContext context,
  required ShellProvider shellProvider,
  required AppProvider appProvider,
  required InteractionLayoutProfile interactionProfile,
  bool horizontallyScrollable = false,
  Widget? trailingToggleButton,
}) {
  final double spacing = interactionProfile.toolbarSpacing(AppSpacing.small);

  Widget buildRow({double? buttonWidth}) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: spacing,
    children: <Widget>[
      ..._buildSelectionButtons(
        context: context,
        shellProvider: shellProvider,
        appProvider: appProvider,
        interactionProfile: interactionProfile,
        buttonWidth: buttonWidth,
      ),
      ?trailingToggleButton,
    ],
  );

  return buildToolbarSurface(
    interactionProfile: interactionProfile,
    child: horizontallyScrollable
        ? LayoutBuilder(
            builder: (BuildContext _, BoxConstraints constraints) => SingleChildScrollView(
              primary: false,
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.hardEdge,
              child: buildRow(
                buttonWidth: _fittingButtonWidth(
                  availableWidth: trailingToggleButton == null
                      ? constraints.maxWidth
                      : constraints.maxWidth - interactionProfile.toolbarButtonSize - spacing,
                  buttonCount: _selectionButtonCount(hasVisibleSelection: appProvider.selectorModel.isVisible),
                  spacing: spacing,
                  interactionProfile: interactionProfile,
                ),
              ),
            ),
          )
        : buildRow(),
  );
}

/// The width at which [buttonCount] buttons sitting [spacing] apart all show in
/// [availableWidth], or null when they had better scroll.
double? _fittingButtonWidth({
  required double availableWidth,
  required int buttonCount,
  required double spacing,
  required InteractionLayoutProfile interactionProfile,
}) {
  final double width = (availableWidth - spacing * (buttonCount - AppMath.one)) / buttonCount;
  return width < interactionProfile.toolbarButtonMinWidth
      ? null
      : math.min(width, interactionProfile.toolbarButtonSize);
}

/// The buttons of the sub-toolbar, each [buttonWidth] wide.
List<Widget> _buildSelectionButtons({
  required BuildContext context,
  required ShellProvider shellProvider,
  required AppProvider appProvider,
  required InteractionLayoutProfile interactionProfile,
  required double? buttonWidth,
}) {
  final AppLocalizations l10n = context.l10n;
  final bool hasVisibleSelection = appProvider.selectorModel.isVisible;
  final bool isSelectionToolActive = appProvider.selectedTool == ToolKind.selector;

  return <Widget>[
    for (final SelectorMode mode in SelectorMode.values)
      buildToolbarIconButton(
        key: _selectorModeKeys[mode],
        tooltip: mode.label(l10n),
        icon: mode.icon,
        interactionProfile: interactionProfile,
        width: buttonWidth,
        isSelected: isSelectionToolActive && appProvider.selectorModel.mode == mode,
        onPressed: () {
          Future<void>.microtask(() => appProvider.activateSelectorMode(mode));
        },
      ),
    if (hasVisibleSelection) ...<Widget>[
      buildToolbarIconButton(
        key: Keys.toolSelectorCopy,
        tooltip: SelectionCommand.copy.tooltip(l10n),
        icon: SelectionCommand.copy.icon,
        interactionProfile: interactionProfile,
        width: buttonWidth,
        color: AppColors.textPrimary,
        onPressed: () {
          Future<void>.microtask(() => appProvider.regionCopy());
        },
      ),
      buildToolbarIconButton(
        key: Keys.toolSelectorCut,
        tooltip: SelectionCommand.cut.tooltip(l10n),
        icon: SelectionCommand.cut.icon,
        interactionProfile: interactionProfile,
        width: buttonWidth,
        color: AppColors.textPrimary,
        onPressed: () {
          // Same lock feedback as the Cmd/Ctrl+X shortcut; without it a locked
          // layer made the button silently do nothing.
          if (!guardSelectedLayerUnlocked(context, appProvider)) {
            return;
          }
          Future<void>.microtask(() => appProvider.regionCut());
        },
      ),
      // Add and Subtract are mutually-exclusive toggles. With both off the
      // selection replaces the previous one ("New"); enabling one turns the
      // other off, and tapping the active toggle returns to replace.
      buildToolbarIconButton(
        tooltip: SelectionCommand.add.tooltip(l10n),
        icon: SelectionCommand.add.icon,
        interactionProfile: interactionProfile,
        width: buttonWidth,
        isSelected: appProvider.selectorModel.math == SelectorMath.add,
        onPressed: () {
          Future<void>.microtask(() => appProvider.toggleSelectorMath(SelectorMath.add));
        },
      ),
      buildToolbarIconButton(
        tooltip: SelectionCommand.remove.tooltip(l10n),
        icon: SelectionCommand.remove.icon,
        interactionProfile: interactionProfile,
        width: buttonWidth,
        isSelected: appProvider.selectorModel.math == SelectorMath.remove,
        onPressed: () {
          Future<void>.microtask(() => appProvider.toggleSelectorMath(SelectorMath.remove));
        },
      ),
      buildToolbarIconButton(
        tooltip: SelectionCommand.invert.tooltip(l10n),
        icon: SelectionCommand.invert.icon,
        interactionProfile: interactionProfile,
        width: buttonWidth,
        onPressed: () {
          Future<void>.microtask(appProvider.invertSelection);
        },
      ),
      buildToolbarIconButton(
        tooltip: SelectionCommand.crop.tooltip(l10n),
        icon: SelectionCommand.crop.icon,
        interactionProfile: interactionProfile,
        width: buttonWidth,
        onPressed: () {
          Future<void>.microtask(() {
            shellProvider.canvasPlacement = CanvasAutoPlacement.manual;
            shellProvider.update();
            appProvider.crop();
            appProvider.update();
          });
        },
      ),
      _SelectionEffectsToolbarButton(
        appProvider: appProvider,
        interactionProfile: interactionProfile,
        l10n: l10n,
        width: buttonWidth,
      ),
    ],
  ];
}

/// Toolbar button that opens a selection effects menu anchored to itself.
class _SelectionEffectsToolbarButton extends StatefulWidget {
  const _SelectionEffectsToolbarButton({
    required this.appProvider,
    required this.interactionProfile,
    required this.l10n,
    required this.width,
  });

  final AppProvider appProvider;
  final InteractionLayoutProfile interactionProfile;
  final AppLocalizations l10n;
  final double? width;

  @override
  State<_SelectionEffectsToolbarButton> createState() => _SelectionEffectsToolbarButtonState();
}

class _SelectionEffectsToolbarButtonState extends State<_SelectionEffectsToolbarButton> {
  @override
  Widget build(BuildContext context) {
    return buildToolbarIconButton(
      key: Keys.effectsButton,
      tooltip: widget.l10n.effects,
      icon: AppIcon.autoFixHigh,
      interactionProfile: widget.interactionProfile,
      width: widget.width,
      onPressed: () => _showSelectionEffectsMenu(
        context: context,
        appProvider: widget.appProvider,
        l10n: widget.l10n,
      ),
    );
  }
}

/// Opens an effects menu for the active selection and starts previewing the chosen effect.
void _showSelectionEffectsMenu({
  required BuildContext context,
  required AppProvider appProvider,
  required AppLocalizations l10n,
}) {
  showSelectionEffectsMenu(context, l10n).then((SelectionEffect? selected) {
    if (selected == null || !context.mounted) {
      return;
    }
    applySelectionEffectChoice(context, appProvider: appProvider, l10n: l10n, effect: selected);
  });
}
