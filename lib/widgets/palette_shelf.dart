import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/models/notification_action.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/name_dialog.dart';
import 'package:fpaint/widgets/palette_maker.dart';
import 'package:fpaint/widgets/palette_swatches.dart';

/// What the palette menu does, besides showing another palette.
enum _PaletteAction { select, fromArtwork, fromPicture, rename, delete }

/// One entry of the palette menu; [index] says which palette
/// [_PaletteAction.select] shows.
typedef _PaletteMenuEntry = ({_PaletteAction action, int index});

/// My palettes, in the tools panel: the colors of the palette in use, a button
/// that adds the current color to it, and the menu of all the palettes.
class PaletteShelf extends StatelessWidget {
  /// Creates the shelf over [appProvider]'s palettes.
  const PaletteShelf({super.key, required this.appProvider, required this.compact});

  /// Holds the palettes, and the color a swatch sets.
  final AppProvider appProvider;

  /// Whether the shelf is in the narrow rail.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return ListenableBuilder(
      listenable: appProvider.toolOptionsRepaintListenable,
      builder: (BuildContext context, Widget? _) {
        final ColorPalette? palette = appProvider.selectedPalette;
        final Widget menu = _buildMenu(context, l10n, palette);
        final Widget addButton = AppButtonIcon(
          key: Keys.paletteAddColorButton,
          icon: AppIcon.playlistAdd,
          tooltip: l10n.paletteAddColor,
          onPressed: () => _addCurrentColor(l10n),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.small,
          children: <Widget>[
            if (compact)
              Wrap(alignment: WrapAlignment.center, children: <Widget>[menu, addButton])
            else
              Row(
                children: <Widget>[
                  Expanded(
                    child: Align(alignment: AlignmentDirectional.centerStart, child: menu),
                  ),
                  addButton,
                ],
              ),
            if (palette != null)
              PaletteSwatches(
                colors: palette.colors,
                selected: appProvider.activeSlotColor,
                onPicked: appProvider.applyPaletteColor,
                onRemoved: (int index) => appProvider.removePaletteColor(appProvider.selectedPaletteIndex!, index),
              )
            else if (!compact)
              AppText(l10n.paletteEmpty, variant: AppTextVariant.subtitle),
          ],
        );
      },
    );
  }

  /// Adds the current color to the palette in use, or starts a palette with it.
  void _addCurrentColor(AppLocalizations l10n) {
    final int? index = appProvider.selectedPaletteIndex;
    final Color color = appProvider.activeSlotColor;
    if (index == null) {
      appProvider.addPalette(
        ColorPalette(name: suggestedPaletteName(l10n, appProvider), colors: <Color>[color]),
      );
    } else {
      appProvider.addPaletteColor(index, color);
    }
  }

  /// The menu button, named after the [palette] in use.
  Widget _buildMenu(BuildContext context, AppLocalizations l10n, ColorPalette? palette) {
    const Widget arrow = AppSvgIcon(icon: AppIcon.arrowDropDown);

    return AppPopupMenuButton<_PaletteMenuEntry>(
      key: Keys.paletteMenuButton,
      tooltip: l10n.paletteOptions,
      itemBuilder: (BuildContext _) => _menuItems(l10n),
      onSelected: (_PaletteMenuEntry entry) => _run(context, entry),
      child: compact
          ? const AppSvgIcon(icon: AppIcon.colorLens)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(width: AppSpacing.small),
                Flexible(
                  child: AppText(
                    palette?.name ?? l10n.paletteNoneYet,
                    maxLines: AppMath.one,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                arrow,
              ],
            ),
    );
  }

  /// Deletes at once and offers to undo, rather than asking first.
  void _delete(BuildContext context, int index) {
    final AppLocalizations l10n = context.l10n;
    final ColorPalette palette = appProvider.preferences.colorPalettes[index];
    appProvider.deletePalette(index);
    AppNotificationOverlay.show(
      context,
      l10n.paletteDeleted(palette.name),
      action: NotificationAction(
        label: l10n.undo,
        onPressed: () => appProvider.insertPalette(index, palette),
      ),
    );
  }

  /// Every palette, the ways to make one, then what can be done with the one in
  /// use.
  List<AppPopupMenuItem<_PaletteMenuEntry>> _menuItems(AppLocalizations l10n) {
    final List<ColorPalette> palettes = appProvider.preferences.colorPalettes;
    final int? selected = appProvider.selectedPaletteIndex;

    return <AppPopupMenuItem<_PaletteMenuEntry>>[
      for (int index = 0; index < palettes.length; index++)
        buildMenuItem<_PaletteMenuEntry>(
          value: (action: _PaletteAction.select, index: index),
          text: palettes[index].name,
          icon: index == selected ? AppIcon.check : AppIcon.colorLens,
          iconColor: index == selected ? AppColors.primary : null,
        ),
      buildMenuItem<_PaletteMenuEntry>(
        value: (action: _PaletteAction.fromArtwork, index: palettes.length),
        text: l10n.paletteFromArtwork,
        icon: AppIcon.layers,
        startsGroup: palettes.isNotEmpty,
      ),
      buildMenuItem<_PaletteMenuEntry>(
        value: (action: _PaletteAction.fromPicture, index: palettes.length),
        text: l10n.paletteFromPicture,
        icon: AppIcon.image,
      ),
      if (selected != null) ...<AppPopupMenuItem<_PaletteMenuEntry>>[
        buildMenuItem<_PaletteMenuEntry>(
          value: (action: _PaletteAction.rename, index: selected),
          text: l10n.paletteRename,
          icon: AppIcon.edit,
          startsGroup: true,
        ),
        buildMenuItem<_PaletteMenuEntry>(
          value: (action: _PaletteAction.delete, index: selected),
          text: l10n.paletteDelete,
          icon: AppIcon.playlistRemove,
        ),
      ],
    ];
  }

  /// Asks for a new name for the palette at [index].
  Future<void> _rename(BuildContext context, int index) async {
    final String? name = await showNameDialog(
      context: context,
      title: context.l10n.paletteName,
      initialName: appProvider.preferences.colorPalettes[index].name,
    );
    if (name != null) {
      appProvider.renamePalette(index, name);
    }
  }

  /// Runs what was chosen in the menu.
  Future<void> _run(BuildContext context, _PaletteMenuEntry entry) async {
    switch (entry.action) {
      case _PaletteAction.select:
        appProvider.selectPalette(entry.index);
      case _PaletteAction.fromArtwork:
        await createPaletteFromArtwork(context, appProvider);
      case _PaletteAction.fromPicture:
        await createPaletteFromFile(context, appProvider);
      case _PaletteAction.rename:
        await _rename(context, entry.index);
      case _PaletteAction.delete:
        _delete(context, entry.index);
    }
  }
}
