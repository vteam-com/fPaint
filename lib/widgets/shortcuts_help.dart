import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/shortcut_tooltip.dart';
import 'package:fpaint/helpers/shortcuts_constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/command_shortcut.dart';
import 'package:fpaint/models/shortcut_category.dart';
import 'package:fpaint/models/tool_family.dart';
import 'package:fpaint/widgets/material_free.dart';

/// One shortcut row: the keys to cap, its description, an optional trailing
/// gesture (drag/twist, which has no key cap) and an optional alternate binding.
typedef _ShortcutEntry = ({
  List<String> keys,
  String description,
  String? gesture,
  List<String>? alternateKeys,
});

/// A titled group of shortcut rows.
typedef _ShortcutGroup = ({String title, List<_ShortcutEntry> shortcuts});

/// Displays an overview of keyboard shortcuts in a modal dialog.
class ShortcutsHelpDialog extends StatelessWidget {
  const ShortcutsHelpDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final String mod = primaryModifierShortcutLabel();
    final String shift = shiftModifierShortcutLabel();
    // Duplicate-on-drag and selection-subtract use different modifiers off Apple platforms.
    final String duplicateDragModifier = duplicateDragModifierShortcutLabel();
    final String subtractModifier = secondaryModifierShortcutLabel();
    final AppLocalizations l10n = context.l10n;
    List<_ShortcutEntry> commandEntries(ShortcutCategory category) =>
        _commandEntries(category, l10n: l10n, primaryModifier: mod, shiftModifier: shift);
    final List<_ShortcutGroup> shortcutGroups = <_ShortcutGroup>[
      (
        title: ShortcutCategory.fileOperations.label(l10n),
        shortcuts: commandEntries(ShortcutCategory.fileOperations),
      ),
      (
        title: ShortcutCategory.editing.label(l10n),
        shortcuts: <_ShortcutEntry>[
          ...commandEntries(ShortcutCategory.editing),
          _shortcutEntry(
            <String>[duplicateDragModifier],
            l10n.shortcutDuplicateSameLayer,
            gesture: l10n.shortcutDragSelection,
          ),
          _shortcutEntry(
            <String>[shift, duplicateDragModifier],
            l10n.shortcutDuplicateNewLayer,
            gesture: l10n.shortcutDragSelection,
          ),
        ],
      ),
      (
        title: ShortcutCategory.view.label(l10n),
        shortcuts: <_ShortcutEntry>[
          ...commandEntries(ShortcutCategory.view),
          _shortcutEntry(<String>[ShortcutKeys.four], l10n.shortcutRotateViewCounterClockwise),
          _shortcutEntry(<String>[ShortcutKeys.six], l10n.shortcutRotateViewClockwise),
          _shortcutEntry(
            <String>[],
            l10n.shortcutRotateViewTwist,
            gesture: l10n.shortcutTwoFingerTwist,
          ),
          _shortcutEntry(
            <String>[shift],
            l10n.shortcutRotateViewDrag,
            gesture: l10n.shortcutRightDragSelection,
          ),
          _shortcutEntry(<String>[ShortcutKeys.tab], l10n.toggleShell),
          _shortcutEntry(
            <String>[controlModifierShortcutLabel(), ShortcutKeys.slash],
            l10n.keyboardShortcuts,
            alternateKeys: <String>[ShortcutKeys.f1],
          ),
        ],
      ),
      (
        title: ShortcutCategory.tools.label(l10n),
        shortcuts: <_ShortcutEntry>[
          for (final ToolShortcut tool in kToolShortcuts)
            _shortcutEntry(<String>[tool.label], l10n.shortcutToolName(tool.tool.label(l10n))),
          _shortcutEntry(<String>[ShortcutKeys.bracketLeft], l10n.shortcutDecreaseBrushSize),
          _shortcutEntry(<String>[ShortcutKeys.bracketRight], l10n.shortcutIncreaseBrushSize),
          _shortcutEntry(
            <String>[mod, secondaryModifierShortcutLabel()],
            l10n.shortcutResizeBrushDrag,
            gesture: l10n.shortcutDragOrScroll,
          ),
          _shortcutEntry(
            <String>[],
            l10n.shortcutQuickMenu,
            gesture: l10n.shortcutRightClickOrHold,
          ),
        ],
      ),
      (
        title: ShortcutCategory.selection.label(l10n),
        shortcuts: <_ShortcutEntry>[
          ...commandEntries(ShortcutCategory.selection),
          _shortcutEntry(<String>[shift], l10n.shortcutAddToSelection),
          _shortcutEntry(<String>[subtractModifier], l10n.shortcutSubtractFromSelection),
          _shortcutEntry(
            <String>[shift, subtractModifier],
            l10n.shortcutIntersectWithSelection,
          ),
          _shortcutEntry(
            <String>[ShortcutKeys.delete],
            l10n.shortcutEraseSelection,
            alternateKeys: <String>[ShortcutKeys.backspace],
          ),
          _shortcutEntry(<String>[mod], l10n.shortcutWandSampleAllLayers),
          _shortcutEntry(<String>[mod], l10n.shortcutFloodFillSampleAllLayers),
        ],
      ),
      (
        title: ShortcutCategory.layers.label(l10n),
        shortcuts: <_ShortcutEntry>[
          ...commandEntries(ShortcutCategory.layers),
          _shortcutEntry(<String>[shift, subtractModifier], l10n.shortcutSelectLayerAtPixel),
        ],
      ),
    ];

    return AppDialog(
      title: l10n.keyboardShortcuts,
      maxWidth: AppLayout.shortcutDialogMaxWidth,
      content: LayoutBuilder(
        builder: (BuildContext _, BoxConstraints constraints) {
          final double groupWidth = _shortcutGroupWidth(constraints.maxWidth);

          return Wrap(
            spacing: AppSpacing.large,
            runSpacing: AppSpacing.large,
            children: shortcutGroups
                .map(
                  (_ShortcutGroup group) => SizedBox(
                    width: groupWidth,
                    child: _buildShortcutGroup(
                      group.title,
                      group.shortcuts,
                      l10n: l10n,
                      groupWidth: groupWidth,
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
      actions: <Widget>[
        AppRowSecondaryButton(
          onPressed: () => Navigator.of(context).pop(),
          text: l10n.close,
        ),
      ],
    );
  }

  /// Builds the separator shown between two alternative bindings for one action.
  Widget _buildAlternateSeparator(AppLocalizations l10n) {
    return AppText(l10n.shortcutAlternateSeparator);
  }

  /// Builds the label for a mouse or trackpad gesture, which has no key cap.
  Widget _buildGestureLabel(String gesture) {
    return AppText(gesture);
  }

  /// Builds one bordered cap for a single key.
  Widget _buildKeyCap(String key) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.small, vertical: AppSpacing.small),
      constraints: const BoxConstraints(minWidth: AppLayout.shortcutHelpKeyCapMinWidth),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.grey800,
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: AppColors.grey600),
      ),
      child: AppText(
        key,
        variant: AppTextVariant.bodyBold,
      ),
    );
  }

  /// Builds a single shortcut row: description on the left, key caps flush right.
  Widget _buildShortcut(
    _ShortcutEntry shortcut, {
    required AppLocalizations l10n,
    required double groupWidth,
  }) {
    // Narrow groups stack the caps under the description: side by side there is
    // not enough room left for the description to stay readable.
    final bool stackKeys = groupWidth < AppLayout.shortcutHelpKeyColumnMinGroupWidth;
    final Widget description = AppText(shortcut.description);
    final Widget keys = _buildShortcutKeys(shortcut, l10n);

    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.large, bottom: AppSpacing.small),
      child: stackKeys
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                description,
                const SizedBox(height: AppSpacing.small),
                keys,
              ],
            )
          : Row(
              children: <Widget>[
                Expanded(child: description),
                const SizedBox(width: AppSpacing.medium),
                keys,
              ],
            ),
    );
  }

  /// Builds the section title for a shortcut category.
  Widget _buildShortcutCategory(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.small),
      child: AppText(
        title,
        variant: AppTextVariant.title,
      ),
    );
  }

  /// Builds a fixed-width group of shortcuts under a category heading.
  Widget _buildShortcutGroup(
    String title,
    List<_ShortcutEntry> shortcuts, {
    required AppLocalizations l10n,
    required double groupWidth,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildShortcutCategory(title),
        ...shortcuts.map((_ShortcutEntry shortcut) => _buildShortcut(shortcut, l10n: l10n, groupWidth: groupWidth)),
      ],
    );
  }

  /// Builds the trailing key caps: one bordered cap per key, no joining glyph.
  Widget _buildShortcutKeys(_ShortcutEntry shortcut, AppLocalizations l10n) {
    final List<Widget> caps = <Widget>[
      for (final String key in shortcut.keys) _buildKeyCap(key),
      if (shortcut.gesture != null) _buildGestureLabel(shortcut.gesture!),
      if (shortcut.alternateKeys != null) ...<Widget>[
        _buildAlternateSeparator(l10n),
        for (final String key in shortcut.alternateKeys!) _buildKeyCap(key),
      ],
    ];

    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.small,
      runSpacing: AppSpacing.small,
      children: caps,
    );
  }

  /// The rows of [category]'s Cmd/Ctrl commands, generated from
  /// [kCommandShortcuts] in table order; a command's second listed binding
  /// becomes its row's alternate.
  List<_ShortcutEntry> _commandEntries(
    ShortcutCategory category, {
    required AppLocalizations l10n,
    required String primaryModifier,
    required String shiftModifier,
  }) {
    final Map<ShortcutCommand, List<List<String>>> bindingsByCommand = <ShortcutCommand, List<List<String>>>{};
    for (final CommandShortcut binding in kCommandShortcuts) {
      if (binding.listed && binding.command.category == category) {
        bindingsByCommand.putIfAbsent(binding.command, () => <List<String>>[]).add(<String>[
          primaryModifier,
          if (binding.shift) shiftModifier,
          binding.label,
        ]);
      }
    }

    return <_ShortcutEntry>[
      for (final MapEntry<ShortcutCommand, List<List<String>>> entry in bindingsByCommand.entries)
        _shortcutEntry(
          entry.value.first,
          entry.key.description(l10n),
          alternateKeys: entry.value.length > AppMath.one ? entry.value[AppMath.one] : null,
        ),
    ];
  }

  _ShortcutEntry _shortcutEntry(
    List<String> keys,
    String description, {
    String? gesture,
    List<String>? alternateKeys,
  }) {
    return (keys: keys, description: description, gesture: gesture, alternateKeys: alternateKeys);
  }

  double _shortcutGroupWidth(double availableWidth) {
    if (availableWidth < AppLayout.shortcutHelpTwoColumnBreakpoint) {
      return availableWidth;
    }

    return (availableWidth - AppSpacing.large) / AppMath.pair;
  }
}
