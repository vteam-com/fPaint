import 'package:flutter/widgets.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_snackbar.dart';

/// Returns whether the selected layer of [appProvider] may be edited.
///
/// When the layer is locked, shows the localized "layer locked" snackbar on
/// [context] and returns `false`, so callers can write
/// `if (!guardSelectedLayerUnlocked(context, appProvider)) return;`.
bool guardSelectedLayerUnlocked(BuildContext context, AppProvider appProvider) {
  if (!appProvider.isSelectedLayerLocked) {
    return true;
  }
  context.showSnackBarMessage(
    context.l10n.layerLockedForEditing(appProvider.layers.selectedLayer.name),
  );
  return false;
}

/// Returns whether the selected layer of [appProvider] may be erased.
///
/// Erasing under the alpha lock would do nothing at all, so say why instead:
/// shows a localized snackbar on [context] and returns `false`.
bool guardSelectedLayerErasable(BuildContext context, AppProvider appProvider) {
  final LayerProvider layer = appProvider.layers.selectedLayer;
  if (!layer.preserveAlpha) {
    return true;
  }
  context.showSnackBarMessage(context.l10n.layerTransparencyLockedForErasing(layer.name));
  return false;
}
