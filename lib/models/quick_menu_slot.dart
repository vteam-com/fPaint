import 'package:fpaint/models/saved_brush.dart';
import 'package:fpaint/models/selector_model.dart';
import 'package:fpaint/models/tool_descriptor.dart';

/// Commands on the quick menu. [savedBrushes], [selection] and [undo] sit on
/// the inner ring and each opens its outer sub-ring; [redo] lives only on the
/// history ring, and the selection math / invert / cancel commands on the
/// selection ring.
enum QuickMenuCommand {
  savedBrushes,
  selection,
  undo,
  redo,
  selectAdd,
  selectRemove,
  invertSelection,
  cancelSelection;

  /// The sub-ring this command opens as soon as a still-pressed pointer aims at
  /// it, so sliding on out picks one of its slots in the same gesture. Null for
  /// a command that does something of its own when picked.
  QuickMenuSubmenu? get submenuWhileTracking => this == savedBrushes ? QuickMenuSubmenu.savedBrushes : null;
}

/// The outer sub-ring a quick menu command expands.
enum QuickMenuSubmenu {
  /// Undo / redo, opened by the Undo slot.
  history,

  /// The brushes the artist saved, opened by the My brushes slot.
  savedBrushes,

  /// The selection modes, then add / remove / invert / cancel, opened by the
  /// Select slot.
  selection,
}

/// One quick menu slot: a tool to activate, a saved brush to take, a selection
/// mode to switch to, or a command.
class QuickMenuSlot {
  /// Creates a slot that activates [tool].
  const QuickMenuSlot.tool(ToolDescriptor this.tool) : command = null, savedBrush = null, selectorMode = null;

  /// Creates a slot that paints with [savedBrush].
  const QuickMenuSlot.savedBrush(SavedBrush this.savedBrush) : command = null, selectorMode = null, tool = null;

  /// Creates a slot that runs [command].
  const QuickMenuSlot.command(QuickMenuCommand this.command) : savedBrush = null, selectorMode = null, tool = null;

  /// Creates a slot that switches to the selection tool in [selectorMode].
  const QuickMenuSlot.selectorMode(SelectorMode this.selectorMode) : command = null, savedBrush = null, tool = null;

  /// The command this slot runs; null for the other kinds.
  final QuickMenuCommand? command;

  /// The saved brush this slot takes; null for the other kinds.
  final SavedBrush? savedBrush;

  /// The selection mode this slot switches to; null for the other kinds.
  final SelectorMode? selectorMode;

  /// The tool this slot activates; null for the other kinds.
  final ToolDescriptor? tool;
}
