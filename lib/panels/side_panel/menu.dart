import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/platform_capabilities.dart';
import 'package:fpaint/helpers/shortcut_tooltip.dart';
import 'package:fpaint/helpers/shortcuts_constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_command.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/menu_model.dart';
import 'package:fpaint/pages/settings_page.dart';
import 'package:fpaint/panels/side_panel/about.dart';
import 'package:fpaint/panels/side_panel/canvas_settings.dart';
import 'package:fpaint/panels/side_panel/image_size_settings.dart';
import 'package:fpaint/panels/side_panel/recent_files_dialog.dart';
import 'package:fpaint/panels/side_panel/share_panel.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/editor_page_route.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/reference_picture_actions.dart';
import 'package:fpaint/widgets/shortcuts.dart';
import 'package:fpaint/workflows/import_files.dart';
import 'package:fpaint/workflows/save.dart';

/// The main menu: the document's commands, then its size, then the app's own.
///
/// Shortcuts are shown on desktop only, where a keyboard is sure to be there.
class MainMenu extends StatelessWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final ShellProvider shellProvider = ShellProvider.of(context);
    // The menu owns Save, so it also carries the unsaved-changes indicator.
    // Listening keeps the tint in sync as the document is edited and saved.
    // The menu also renders in chrome-only scopes with no document, so a
    // missing provider simply means there is nothing to mark as unsaved.
    final LayersProvider? layers = LayersProvider.maybeOf(context, listen: true);
    final AppLocalizations l10n = context.l10n;
    final bool hasUnsavedChanges = layers?.hasChanged ?? false;

    return AppPopupMenuButton<MainMenuCommand>(
      key: Keys.mainMenuButton,
      tooltip: hasUnsavedChanges
          ? l10n.unsavedChangesIndicatorTooltip
          : tooltipWithShortcut(l10n.menuTooltip, singleKeyShortcut(ShortcutKeys.tab))!,
      child: AppSvgIcon(
        key: hasUnsavedChanges ? Keys.mainMenuUnsavedIndicator : null,
        icon: AppIcon.moreVert,
        color: hasUnsavedChanges ? AppColors.unsavedChangesIndicator : null,
      ),
      onSelected: (MainMenuCommand command) => runMainMenuCommand(context, command),
      itemBuilder: (BuildContext _) => <AppPopupMenuItem<MainMenuCommand>>[
        buildMenuItem(
          value: MainMenuCommand.newFile,
          text: l10n.startOver,
          icon: AppCommand.newDocument.icon,
        ),
        buildMenuItem(
          value: MainMenuCommand.openFile,
          text: l10n.importLabel,
          icon: AppCommand.importFile.icon,
          shortcut: _shortcutHint(AppCommand.importFile.shortcut),
        ),
        if (canSaveInPlace(shellProvider.loadedFileName))
          buildMenuItem(
            value: MainMenuCommand.save,
            text: l10n.saveLabel,
            subtitle: shellProvider.loadedFileName,
            icon: AppCommand.saveFile.icon,
            iconColor: hasUnsavedChanges ? AppColors.unsavedChangesIndicator : null,
            shortcut: _shortcutHint(AppCommand.saveFile.shortcut),
          ),
        buildMenuItem(
          value: MainMenuCommand.export,
          text: l10n.exportLabel,
          icon: AppCommand.exportFile.icon,
        ),
        buildMenuItem(
          value: MainMenuCommand.canvasSize,
          text: l10n.canvas,
          icon: AppIcon.canvasCrop,
          key: Keys.mainMenuCanvasSize,
          startsGroup: true,
        ),
        buildMenuItem(
          value: MainMenuCommand.imageSize,
          text: l10n.imageSize,
          icon: AppIcon.openInFull,
          key: Keys.mainMenuImageSize,
        ),
        // The toolbar has these too, where it has the room.
        buildMenuItem(
          value: MainMenuCommand.rotateCanvas,
          text: l10n.rotateCanvasTooltip,
          icon: AppIcon.rotate90DegreesCw,
          key: Keys.mainMenuRotateCanvas,
        ),
        buildMenuItem(
          value: MainMenuCommand.flipCanvasHorizontal,
          text: l10n.flipHorizontalTooltip,
          icon: AppIcon.flipHorizontal,
          key: Keys.mainMenuFlipCanvasHorizontal,
        ),
        buildMenuItem(
          value: MainMenuCommand.flipCanvasVertical,
          text: l10n.flipVerticalTooltip,
          icon: AppIcon.flipVertical,
          key: Keys.mainMenuFlipCanvasVertical,
        ),
        buildMenuItem(
          value: MainMenuCommand.referencePicture,
          text: l10n.referencePicture,
          icon: AppIcon.referencePicture,
          key: Keys.mainMenuReferencePicture,
        ),
        buildMenuItem(
          value: MainMenuCommand.settings,
          text: l10n.settings,
          icon: AppIcon.settings,
          startsGroup: true,
        ),
        // A phone has no keyboard to speak of; with one attached, F1 opens it.
        if (isDesktopPlatform || shellProvider.windowSizeClass != WindowSizeClass.compact)
          buildMenuItem(
            value: MainMenuCommand.keyboardShortcuts,
            text: l10n.keyboardShortcuts,
            icon: AppIcon.keyboard,
            shortcut: _shortcutHint(singleKeyShortcut(ShortcutKeys.f1)),
          ),
        buildMenuItem(
          value: MainMenuCommand.about,
          text: l10n.about,
          icon: AppIcon.info,
        ),
      ],
    );
  }
}

/// [shortcut] where the menu shows shortcuts, null elsewhere.
String? _shortcutHint(String? shortcut) => isDesktopPlatform ? shortcut : null;

/// Runs [command], wherever it was picked: the main menu, the toolbar, a
/// keyboard shortcut or the macOS menu bar.
Future<void> runMainMenuCommand(BuildContext context, MainMenuCommand command) async {
  switch (command) {
    case MainMenuCommand.newFile:
      await onFileNew(context);
    case MainMenuCommand.openFile:
      await showImportSheet(context);
    case MainMenuCommand.save:
      final ShellProvider shellProvider = ShellProvider.of(context);
      if (canSaveInPlace(shellProvider.loadedFileName)) {
        await saveLoadedFileWithFeedback(shellProvider, LayersProvider.of(context), AppPreferences.of(context));
      } else {
        await sharePanel(context);
      }
    case MainMenuCommand.export:
      await sharePanel(context);
    case MainMenuCommand.canvasSize:
      showCanvasSettings(context);
    case MainMenuCommand.imageSize:
      showImageSizeSettings(context);
    case MainMenuCommand.rotateCanvas:
      await _transformCanvas(
        context,
        AppProvider.of(context).viewCommands.rotateCanvas90,
        context.l10n.rotateCanvasTooltip,
      );
    case MainMenuCommand.flipCanvasHorizontal:
      await _transformCanvas(
        context,
        AppProvider.of(context).viewCommands.flipCanvasHorizontal,
        context.l10n.flipHorizontalTooltip,
      );
    case MainMenuCommand.flipCanvasVertical:
      await _transformCanvas(
        context,
        AppProvider.of(context).viewCommands.flipCanvasVertical,
        context.l10n.flipVerticalTooltip,
      );
    case MainMenuCommand.referencePicture:
      await toggleReferencePicture(context, AppProvider.of(context));
    case MainMenuCommand.settings:
      await pushEditorPage(context, const SettingsPage());
    case MainMenuCommand.keyboardShortcuts:
      showShortcutsHelp(context);
    case MainMenuCommand.about:
      showAboutBox(context);
    case MainMenuCommand.checkForUpdates:
      showAboutBox(context, checkForUpdates: true);
  }
}

/// Turns or flips the canvas with [transform], whose undo entry is named
/// [undoName], then refits the canvas to the view.
Future<void> _transformCanvas(
  BuildContext context,
  Future<void> Function(String undoName) transform,
  String undoName,
) async {
  final ShellProvider shellProvider = ShellProvider.of(context);
  await transform(undoName);
  shellProvider.requestCanvasFit();
}
