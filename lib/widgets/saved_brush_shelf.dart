import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/notification_action.dart';
import 'package:fpaint/models/saved_brush.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/brush_style_labels.dart';
import 'package:fpaint/widgets/brush_tile.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/name_dialog.dart';
import 'package:fpaint/widgets/saved_brush_preview.dart';
import 'package:fpaint/widgets/text_secondary_label_app_text.dart';

/// What the menu of a saved brush offers.
enum _SavedBrushAction { rename, delete }

/// My brushes, at the top of the brush library: the brushes the artist saved,
/// and the button that saves the current settings as another one.
class SavedBrushShelf extends StatelessWidget {
  /// Creates the shelf over [appProvider]'s saved brushes.
  const SavedBrushShelf({super.key, required this.appProvider, required this.onTaken});

  /// Holds the saved brushes and the settings a new one is made of.
  final AppProvider appProvider;

  /// Called with a saved brush after it was taken up.
  final ValueChanged<SavedBrush> onTaken;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return ListenableBuilder(
      listenable: appProvider.toolOptionsRepaintListenable,
      builder: (BuildContext context, Widget? _) {
        final List<SavedBrush> brushes = appProvider.preferences.savedBrushes;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextSecondaryLabelAppText(l10n.savedBrushes),
                ),
                AppButtonText(
                  key: Keys.savedBrushSaveButton,
                  onPressed: () => _save(context),
                  text: l10n.savedBrushSave,
                ),
              ],
            ),
            if (brushes.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.small),
              Wrap(
                spacing: AppSpacing.medium,
                runSpacing: AppSpacing.medium,
                children: <Widget>[
                  for (int index = AppMath.zero; index < brushes.length; index++)
                    _buildTile(context, l10n, brushes[index], index),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  /// The tile of the saved [brush] at [index], with its rename and delete menu.
  Widget _buildTile(BuildContext context, AppLocalizations l10n, SavedBrush brush, int index) {
    return BrushTile(
      key: ValueKey<String>('${Keys.savedBrushTileKeyPrefixText}$index'),
      label: brush.name,
      isSelected: appProvider.isSavedBrushActive(brush),
      onTap: () {
        appProvider.applySavedBrush(brush);
        onTaken(brush);
      },
      preview: SavedBrushPreview(brush: brush),
      trailing: AppPopupMenuButton<_SavedBrushAction>(
        key: ValueKey<String>('${Keys.savedBrushMenuKeyPrefixText}$index'),
        tooltip: l10n.savedBrushOptions,
        itemBuilder: (BuildContext _) => <AppPopupMenuItem<_SavedBrushAction>>[
          buildMenuItem<_SavedBrushAction>(
            value: _SavedBrushAction.rename,
            text: l10n.savedBrushRename,
            icon: AppIcon.edit,
          ),
          buildMenuItem<_SavedBrushAction>(
            value: _SavedBrushAction.delete,
            text: l10n.delete,
            icon: AppIcon.playlistRemove,
          ),
        ],
        onSelected: (_SavedBrushAction action) => switch (action) {
          _SavedBrushAction.rename => _rename(context, brush, index),
          _SavedBrushAction.delete => _delete(context, brush, index),
        },
        child: const AppSvgIcon(icon: AppIcon.moreVert),
      ),
    );
  }

  /// Deletes at once and offers to undo, rather than asking first.
  void _delete(BuildContext context, SavedBrush brush, int index) {
    final AppLocalizations l10n = context.l10n;
    appProvider.deleteSavedBrush(index);
    AppNotificationOverlay.show(
      context,
      l10n.savedBrushDeleted(brush.name),
      action: NotificationAction(
        label: l10n.undo,
        onPressed: () => appProvider.insertSavedBrush(index, brush),
      ),
    );
  }

  /// Asks for a new name for the saved [brush] at [index].
  Future<void> _rename(BuildContext context, SavedBrush brush, int index) async {
    final String? name = await showNameDialog(
      context: context,
      title: context.l10n.savedBrushName,
      initialName: brush.name,
    );
    if (name != null) {
      appProvider.renameSavedBrush(index, name);
    }
  }

  /// Saves the current settings, suggesting a name that describes them.
  Future<void> _save(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final String? name = await showNameDialog(
      context: context,
      title: l10n.savedBrushName,
      initialName: l10n.savedBrushDefaultName(
        brushStyleLabel(l10n, appProvider.brushStyle),
        appProvider.brushSize.round(),
      ),
    );
    if (name != null) {
      appProvider.saveCurrentBrush(name);
    }
  }
}
