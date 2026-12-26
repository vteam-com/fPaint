import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:fpaint/helpers/shortcuts_constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';

/// A command reached through a Cmd/Ctrl keyboard chord (see
/// [kCommandShortcuts]).
enum ShortcutCommand {
  save(ShortcutCategories.fileOperations),
  open(ShortcutCategories.fileOperations),
  newFromClipboard(ShortcutCategories.fileOperations),
  undo(ShortcutCategories.editing),
  redo(ShortcutCategories.editing),
  cut(ShortcutCategories.editing),
  copy(ShortcutCategories.editing),
  paste(ShortcutCategories.editing),
  duplicate(ShortcutCategories.editing),
  duplicateNewLayer(ShortcutCategories.editing),
  zoomIn(ShortcutCategories.view),
  zoomOut(ShortcutCategories.view),
  fitCanvasToView(ShortcutCategories.view),
  selectAll(ShortcutCategories.selection),
  newLayer(ShortcutCategories.layers),
  ;

  const ShortcutCommand(this.category);

  /// The shortcuts-help group this command is listed under.
  final String category;

  /// The row text of this command in the shortcuts help dialog.
  String description(AppLocalizations l10n) => switch (this) {
    ShortcutCommand.save => ShortcutActions.save,
    ShortcutCommand.open => ShortcutActions.open,
    ShortcutCommand.newFromClipboard => l10n.newFromClipboard,
    ShortcutCommand.undo => ShortcutActions.undo,
    ShortcutCommand.redo => ShortcutActions.redo,
    ShortcutCommand.cut => ShortcutActions.cut,
    ShortcutCommand.copy => ShortcutActions.copy,
    ShortcutCommand.paste => ShortcutActions.paste,
    ShortcutCommand.duplicate => ShortcutActions.duplicateSameLayer,
    ShortcutCommand.duplicateNewLayer => ShortcutActions.duplicateNewLayer,
    ShortcutCommand.zoomIn => ShortcutActions.zoomIn,
    ShortcutCommand.zoomOut => ShortcutActions.zoomOut,
    ShortcutCommand.fitCanvasToView => ShortcutActions.fitCanvasToView,
    ShortcutCommand.selectAll => ShortcutActions.selectAll,
    ShortcutCommand.newLayer => ShortcutActions.newLayer,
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
