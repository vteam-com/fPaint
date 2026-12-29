import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/effect_labels.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/effect_intensity_controls.dart';
import 'package:fpaint/widgets/locked_layer_guard.dart';
import 'package:fpaint/widgets/material_free.dart';

const int _effectPreviewBottomSheetWaitFrameCount = 120;
const Duration _effectPreviewBottomSheetWaitFrameDuration = Duration(milliseconds: 16);

/// Shows effect intensity controls for a live effect preview.
///
/// Leaving the dialog without pressing a button keeps the effect on show: with
/// its controls gone, a preview left behind could be neither applied nor
/// cancelled.
Future<void> showEffectPreviewBottomSheet(
  BuildContext context, {
  required AppProvider appProvider,
  required AppLocalizations l10n,
}) async {
  await showAppAdjustment<void>(
    context: context,
    builder: (BuildContext dialogContext) => EffectIntensityControls(
      appProvider: appProvider,
      l10n: l10n,
      sliderKey: Keys.effectIntensityDialogSlider,
      applyButtonKey: Keys.effectIntensityApplyButton,
      cancelButtonKey: Keys.effectIntensityCancelButton,
      onDismiss: () => Navigator.of(dialogContext).pop(),
    ),
  );
  if (appProvider.effectPreviewModel.isVisible) {
    await appProvider.confirmEffectPreview();
  }
}

/// Starts a selection-effect preview and opens the controls as soon as preview
/// mode becomes visible, without waiting for the preview render to finish.
Future<void> startEffectPreviewWithBottomSheet(
  BuildContext context, {
  required AppProvider appProvider,
  required AppLocalizations l10n,
  required SelectionEffect effect,
}) async {
  final Future<void> previewFuture = appProvider.startEffectPreview(effect);

  for (int i = 0; i < _effectPreviewBottomSheetWaitFrameCount; i++) {
    if (!context.mounted) {
      return;
    }

    if (appProvider.effectPreviewModel.isVisible && appProvider.effectPreviewModel.effect == effect) {
      unawaited(showEffectPreviewBottomSheet(context, appProvider: appProvider, l10n: l10n));
      break;
    }

    await Future<void>.delayed(_effectPreviewBottomSheetWaitFrameDuration);
  }

  await previewFuture;
}

/// Acts on an [effect] picked from a selection Effects menu — the one handler
/// behind every surface that offers the menu (the selection sub-toolbar and
/// the on-canvas selection overlay).
///
/// A locked layer shows the lock feedback and does nothing. Re-picking the
/// effect that is already previewing closes that preview; any other pick
/// starts its preview with the intensity controls.
Future<void> applySelectionEffectChoice(
  BuildContext context, {
  required AppProvider appProvider,
  required AppLocalizations l10n,
  required SelectionEffect effect,
}) async {
  if (!guardSelectedLayerUnlocked(context, appProvider)) {
    return;
  }
  if (appProvider.effectPreviewModel.isVisible && appProvider.effectPreviewModel.effect == effect) {
    appProvider.cancelEffectPreview();
    return;
  }
  await startEffectPreviewWithBottomSheet(context, appProvider: appProvider, l10n: l10n, effect: effect);
}

/// Opens a popup menu anchored below [context]'s widget listing every
/// [SelectionEffect] with its icon and localized label.
///
/// Resolves to the chosen effect, or `null` when the menu is dismissed.
Future<SelectionEffect?> showSelectionEffectsMenu(
  BuildContext context,
  AppLocalizations l10n,
) {
  return showAppMenuBelow<SelectionEffect>(
    context: context,
    centered: true,
    items: SelectionEffect.values
        .map(
          (SelectionEffect effect) => AppPopupMenuItem<SelectionEffect>(
            value: effect,
            child: Row(
              spacing: AppSpacing.medium,
              children: <Widget>[
                AppSvgIcon(
                  icon: effect.icon,
                  size: AppLayout.iconSize,
                ),
                AppText(effectLabel(l10n, effect)),
              ],
            ),
          ),
        )
        .toList(),
  );
}
