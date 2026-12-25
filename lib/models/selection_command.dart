import 'package:fpaint/helpers/shortcut_tooltip.dart';
import 'package:fpaint/helpers/shortcuts_constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';

/// Selection commands offered on more than one surface (the selection
/// sub-toolbar, the on-canvas selection overlay, the quick menu, the top-bar
/// selector toggle).
///
/// Each command owns its icon, label and keyboard shortcut once, so every
/// surface shows the same glyph and advertises the same binding.
enum SelectionCommand {
  /// Copies the selected pixels to the clipboard.
  copy(AppIcon.clipboardCopy),

  /// Cuts the selected pixels to the clipboard.
  cut(AppIcon.cropFree),

  /// Duplicates the selected pixels onto a new layer.
  duplicate(AppIcon.copy),

  /// Toggles "add to selection" math.
  add(AppIcon.selectorMathAdd),

  /// Toggles "subtract from selection" math.
  remove(AppIcon.selectorMathRemove),

  /// Inverts the selection.
  invert(AppIcon.selectorMathInvert),

  /// Crops the canvas to the selection.
  crop(AppIcon.canvasCrop),

  /// Drops the selection.
  cancel(AppIcon.selectorCancel);

  const SelectionCommand(this.icon);

  /// Icon shown for this command on every surface.
  final AppIcon icon;

  /// The localized label of this command.
  String label(AppLocalizations l10n) => switch (this) {
    SelectionCommand.copy => l10n.copyToClipboard,
    SelectionCommand.cut => l10n.cut,
    SelectionCommand.duplicate => l10n.duplicate,
    SelectionCommand.add => l10n.toolAdd,
    SelectionCommand.remove => l10n.toolRemove,
    SelectionCommand.invert => l10n.toolInvert,
    SelectionCommand.crop => l10n.toolCrop,
    SelectionCommand.cancel => l10n.cancel,
  };

  /// Display label of the key or chord bound to this command, or null when it
  /// has none. Add and Remove name the modifier that applies them while
  /// drawing a selection.
  String? get shortcut => switch (this) {
    SelectionCommand.copy => primaryModifiedShortcut(ShortcutKeys.c),
    SelectionCommand.cut => primaryModifiedShortcut(ShortcutKeys.x),
    SelectionCommand.duplicate => shortcutCombination(<String>[
      primaryModifierShortcutLabel(),
      shiftModifierShortcutLabel(),
      ShortcutKeys.d,
    ]),
    SelectionCommand.add => shiftModifierShortcutLabel(),
    SelectionCommand.remove => secondaryModifierShortcutLabel(),
    SelectionCommand.cancel => singleKeyShortcut(ShortcutKeys.escape),
    SelectionCommand.invert || SelectionCommand.crop => null,
  };

  /// The localized label followed by this command's shortcut, when it has one.
  String tooltip(AppLocalizations l10n) => tooltipWithShortcut(label(l10n), shortcut)!;
}
