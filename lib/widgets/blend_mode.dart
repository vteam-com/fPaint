import 'package:flutter/widgets.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_blend_mode.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Localized menu text for each [AppBlendMode].
extension AppBlendModeText on AppBlendMode {
  /// The blend mode's name as shown in the menu and layer tooltips.
  String label(AppLocalizations l10n) => _text(l10n).label;

  /// A one-line explanation of how the blend mode composites.
  String description(AppLocalizations l10n) => _text(l10n).description;

  /// The name and explanation of this mode, paired in one table so a mode
  /// can never gain one without the other.
  ({String label, String description}) _text(AppLocalizations l10n) {
    return switch (this) {
      AppBlendMode.normal => (label: l10n.blendModeNormalLabel, description: l10n.blendModeNormalDescription),
      AppBlendMode.darken => (label: l10n.blendModeDarkenLabel, description: l10n.blendModeDarkenDescription),
      AppBlendMode.multiply => (label: l10n.blendModeMultiplyLabel, description: l10n.blendModeMultiplyDescription),
      AppBlendMode.colorBurn => (label: l10n.blendModeColorBurnLabel, description: l10n.blendModeColorBurnDescription),
      AppBlendMode.lighten => (label: l10n.blendModeLightenLabel, description: l10n.blendModeLightenDescription),
      AppBlendMode.screen => (label: l10n.blendModeScreenLabel, description: l10n.blendModeScreenDescription),
      AppBlendMode.colorDodge => (
        label: l10n.blendModeColorDodgeLabel,
        description: l10n.blendModeColorDodgeDescription,
      ),
      AppBlendMode.linearDodge => (
        label: l10n.blendModeLinearDodgeLabel,
        description: l10n.blendModeLinearDodgeDescription,
      ),
      AppBlendMode.overlay => (label: l10n.blendModeOverlayLabel, description: l10n.blendModeOverlayDescription),
      AppBlendMode.softLight => (label: l10n.blendModeSoftLightLabel, description: l10n.blendModeSoftLightDescription),
      AppBlendMode.hardLight => (label: l10n.blendModeHardLightLabel, description: l10n.blendModeHardLightDescription),
      AppBlendMode.difference => (
        label: l10n.blendModeDifferenceLabel,
        description: l10n.blendModeDifferenceDescription,
      ),
      AppBlendMode.exclusion => (label: l10n.blendModeExclusionLabel, description: l10n.blendModeExclusionDescription),
      AppBlendMode.hue => (label: l10n.blendModeHueLabel, description: l10n.blendModeHueDescription),
      AppBlendMode.saturation => (
        label: l10n.blendModeSaturationLabel,
        description: l10n.blendModeSaturationDescription,
      ),
      AppBlendMode.color => (label: l10n.blendModeColorLabel, description: l10n.blendModeColorDescription),
      AppBlendMode.luminosity => (
        label: l10n.blendModeLuminosityLabel,
        description: l10n.blendModeLuminosityDescription,
      ),
    };
  }
}

/// Displays a popup menu for selecting blend modes.
///
/// Shows all supported blend modes in a contextual menu, allowing users to
/// select how layers should be composited together. Each menu item displays
/// the blend mode name and a description of its effect.
///
/// [context] The build context for displaying the menu.
/// [position] The screen position where the menu should appear.
/// [selectedBlendMode] The currently selected blend mode (for highlighting).
/// Returns the selected BlendMode, or `null` when the menu is dismissed
/// without a choice so callers can leave the current mode untouched.
Future<BlendMode?> showBlendModeMenu({
  required BuildContext context,
  Offset position = Offset.zero,
  BlendMode? selectedBlendMode,
}) async {
  final AppLocalizations l10n = context.l10n;
  return showAppMenu<BlendMode>(
    context: context,
    position: RelativeRect.fromLTRB(
      position.dx,
      position.dy,
      position.dx + 1,
      position.dy + 1,
    ),
    items: AppBlendMode.values.map((AppBlendMode mode) {
      return AppPopupMenuItem<BlendMode>(
        value: mode.blendMode,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppText(
              mode.label(l10n),
              variant: selectedBlendMode == mode.blendMode ? AppTextVariant.button : AppTextVariant.body,
            ),
            AppText(
              mode.description(l10n),
              variant: AppTextVariant.subtitle,
            ),
          ],
        ),
      );
    }).toList(),
  );
}

/// Returns the localized name of [blendMode] for layer tooltips.
///
/// Every mode fPaint offers has a translated label; a mode it does not offer
/// (only reachable from a hand-edited file) falls back to its capitalized enum
/// name.
String blendModeToText(BlendMode blendMode, AppLocalizations l10n) {
  final AppBlendMode? mode = AppBlendMode.fromBlendMode(blendMode);
  if (mode != null) {
    return mode.label(l10n);
  }
  return blendMode.name[0].toUpperCase() + blendMode.name.substring(1);
}
