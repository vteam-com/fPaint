import 'package:fpaint/l10n/app_localizations.dart';

/// A group of rows in the shortcuts help dialog.
enum ShortcutCategory {
  fileOperations,
  editing,
  view,
  tools,
  selection,
  layers;

  /// The group's heading.
  String label(AppLocalizations l10n) => switch (this) {
    ShortcutCategory.fileOperations => l10n.shortcutCategoryFile,
    ShortcutCategory.editing => l10n.shortcutCategoryEditing,
    ShortcutCategory.view => l10n.shortcutCategoryView,
    ShortcutCategory.tools => l10n.sidePanelToolsSection,
    ShortcutCategory.selection => l10n.shortcutCategorySelection,
    ShortcutCategory.layers => l10n.sidePanelLayersSection,
  };
}
