import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:fpaint/helpers/shortcut_tooltip.dart';
import 'package:fpaint/helpers/shortcuts_constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/shortcut_category.dart';

/// A command reached through a Cmd/Ctrl keyboard chord (see
/// [kCommandShortcuts]).
enum ShortcutCommand {
  save(ShortcutCategory.fileOperations),
  open(ShortcutCategory.fileOperations),
  newFromClipboard(ShortcutCategory.fileOperations),
  undo(ShortcutCategory.editing),
  redo(ShortcutCategory.editing),
  cut(ShortcutCategory.editing),
  copy(ShortcutCategory.editing),
  paste(ShortcutCategory.editing),
  duplicate(ShortcutCategory.editing),
  duplicateNewLayer(ShortcutCategory.editing),
  zoomIn(ShortcutCategory.view),
  zoomOut(ShortcutCategory.view),
  fitCanvasToView(ShortcutCategory.view),
  selectAll(ShortcutCategory.selection),
  newLayer(ShortcutCategory.layers),
  ;

  const ShortcutCommand(this.category);

  /// The shortcuts-help group this command is listed under.
  final ShortcutCategory category;

  /// Display label of this command's main chord: its first listed binding in
  /// [kCommandShortcuts].
  String get shortcutLabel {
    final CommandShortcut binding = kCommandShortcuts.firstWhere(
      (CommandShortcut shortcut) => shortcut.listed && shortcut.command == this,
    );
    return shortcutCombination(<String>[
      primaryModifierShortcutLabel(),
      if (binding.shift) shiftModifierShortcutLabel(),
      binding.label,
    ]);
  }

  /// The row text of this command in the shortcuts help dialog.
  String description(AppLocalizations l10n) => switch (this) {
    ShortcutCommand.save => l10n.saveLabel,
    ShortcutCommand.open => l10n.openTitle,
    ShortcutCommand.newFromClipboard => l10n.newFromClipboard,
    ShortcutCommand.undo => l10n.undo,
    ShortcutCommand.redo => l10n.gestureRedo,
    ShortcutCommand.cut => l10n.cut,
    ShortcutCommand.copy => l10n.shortcutCopy,
    ShortcutCommand.paste => l10n.paste,
    ShortcutCommand.duplicate => l10n.shortcutDuplicateSameLayer,
    ShortcutCommand.duplicateNewLayer => l10n.shortcutDuplicateNewLayer,
    ShortcutCommand.zoomIn => l10n.shortcutZoomIn,
    ShortcutCommand.zoomOut => l10n.shortcutZoomOut,
    ShortcutCommand.fitCanvasToView => l10n.shortcutFitCanvasToView,
    ShortcutCommand.selectAll => l10n.shortcutSelectAll,
    ShortcutCommand.newLayer => l10n.shortcutNewLayer,
  };
}

/// One exactly-Cmd / exactly-Ctrl (plus Shift when [shift]) binding of a
/// [ShortcutCommand].
class CommandShortcut {
  /// Creates a [CommandShortcut].
  const CommandShortcut(
    this.command,
    this.key,
    this.label, {
    this.shift = false,
    this.listed = true,
  });

  /// The command the chord runs.
  final ShortcutCommand command;

  /// The physical key registered with the shortcut manager.
  final LogicalKeyboardKey key;

  /// Display text of [key] in the shortcuts help dialog.
  final String label;

  /// Whether the help dialog lists this binding; false for silent aliases
  /// such as the numeric-keypad keys.
  final bool listed;

  /// Whether the chord also holds Shift.
  final bool shift;
}

/// The single source of truth for the Cmd/Ctrl command shortcuts: the keyboard
/// bindings and the shortcuts help dialog are both generated from this table,
/// so the dialog never omits a binding or advertises one that does nothing.
/// A command's first listed binding is its main row; a second is shown as its
/// alternate.
const List<CommandShortcut> kCommandShortcuts = <CommandShortcut>[
  CommandShortcut(ShortcutCommand.save, LogicalKeyboardKey.keyS, ShortcutKeys.s),
  CommandShortcut(ShortcutCommand.open, LogicalKeyboardKey.keyO, ShortcutKeys.o),
  // Exactly Cmd/Ctrl + N, as in macOS Preview.
  CommandShortcut(ShortcutCommand.newFromClipboard, LogicalKeyboardKey.keyN, ShortcutKeys.n),
  CommandShortcut(ShortcutCommand.undo, LogicalKeyboardKey.keyZ, ShortcutKeys.z),
  CommandShortcut(ShortcutCommand.redo, LogicalKeyboardKey.keyY, ShortcutKeys.y),
  CommandShortcut(ShortcutCommand.redo, LogicalKeyboardKey.keyZ, ShortcutKeys.z, shift: true),
  CommandShortcut(ShortcutCommand.cut, LogicalKeyboardKey.keyX, ShortcutKeys.x),
  CommandShortcut(ShortcutCommand.copy, LogicalKeyboardKey.keyC, ShortcutKeys.c),
  CommandShortcut(ShortcutCommand.paste, LogicalKeyboardKey.keyV, ShortcutKeys.v),
  CommandShortcut(ShortcutCommand.duplicate, LogicalKeyboardKey.keyD, ShortcutKeys.d),
  CommandShortcut(ShortcutCommand.duplicateNewLayer, LogicalKeyboardKey.keyD, ShortcutKeys.d, shift: true),
  // '+' shares the '=' key: bind it with and without Shift, plus the keypad.
  CommandShortcut(ShortcutCommand.zoomIn, LogicalKeyboardKey.equal, ShortcutKeys.plus),
  CommandShortcut(ShortcutCommand.zoomIn, LogicalKeyboardKey.equal, ShortcutKeys.plus, shift: true, listed: false),
  CommandShortcut(ShortcutCommand.zoomIn, LogicalKeyboardKey.numpadAdd, ShortcutKeys.plus, listed: false),
  CommandShortcut(ShortcutCommand.zoomOut, LogicalKeyboardKey.minus, ShortcutKeys.minus),
  CommandShortcut(ShortcutCommand.zoomOut, LogicalKeyboardKey.numpadSubtract, ShortcutKeys.minus, listed: false),
  // Fitting the canvas also resets the view rotation.
  CommandShortcut(ShortcutCommand.fitCanvasToView, LogicalKeyboardKey.digit0, ShortcutKeys.zero),
  CommandShortcut(ShortcutCommand.fitCanvasToView, LogicalKeyboardKey.numpad0, ShortcutKeys.zero, listed: false),
  CommandShortcut(ShortcutCommand.selectAll, LogicalKeyboardKey.keyA, ShortcutKeys.a),
  // New layer above the selected one.
  CommandShortcut(ShortcutCommand.newLayer, LogicalKeyboardKey.keyN, ShortcutKeys.n, shift: true),
];
