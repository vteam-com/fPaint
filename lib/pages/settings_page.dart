import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/platform_capabilities.dart';
import 'package:fpaint/helpers/trackpad_pressure.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/widgets/app_page_scaffold.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/shortcuts.dart';

/// A page that allows the user to modify application settings.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const String _languageCodeEn = 'en';
  static const String _languageCodeEs = 'es';
  static const String _languageCodeFr = 'fr';
  static const String _systemLanguage = 'system';
  @override
  Widget build(BuildContext context) {
    final AppPreferences appPreferences = AppPreferences.of(context, listen: true);
    final AppLocalizations l10n = context.l10n;

    final String selectedLanguage = appPreferences.languageCode ?? _systemLanguage;

    return AppPageScaffold(
      title: l10n.settings,
      contentWidth: AppLayout.dialogWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.large,
        children: <Widget>[
          AppListTile(
            title: AppText(l10n.languageLabel),
            subtitle: AppText(l10n.languageSubtitle, variant: AppTextVariant.subtitle),
            trailing: AppDropdown<String>(
              value: selectedLanguage,
              onChanged: (String? value) {
                if (value == null) {
                  return;
                }

                final String? languageCode = value == _systemLanguage ? null : value;
                appPreferences.setLanguageCode(languageCode);
              },
              items: <AppDropdownItem<String>>[
                AppDropdownItem<String>(
                  value: _systemLanguage,
                  child: AppText(l10n.languageSystem),
                ),
                AppDropdownItem<String>(
                  value: _languageCodeEn,
                  child: AppText(l10n.languageEnglish),
                ),
                AppDropdownItem<String>(
                  value: _languageCodeFr,
                  child: AppText(l10n.languageFrench),
                ),
                AppDropdownItem<String>(
                  value: _languageCodeEs,
                  child: AppText(l10n.languageSpanish),
                ),
              ],
            ),
          ),
          const AppDivider(),
          AppListTile(
            title: AppText(l10n.controlSizeTitle),
            subtitle: AppText(l10n.controlSizeSubtitle, variant: AppTextVariant.subtitle),
            trailing: AppDropdown<ControlSize>(
              key: Keys.settingsControlSizeDropdown,
              value: appPreferences.controlSize,
              onChanged: (ControlSize? value) {
                if (value != null) {
                  appPreferences.setControlSize(value);
                }
              },
              items: <AppDropdownItem<ControlSize>>[
                for (final ControlSize size in ControlSize.values)
                  AppDropdownItem<ControlSize>(
                    value: size,
                    child: AppText(_controlSizeLabel(l10n, size)),
                  ),
              ],
            ),
          ),
          const AppDivider(),
          AppListTile(
            title: AppText(l10n.brushSizeSliderEdgeTitle),
            subtitle: AppText(l10n.brushSizeSliderEdgeSubtitle, variant: AppTextVariant.subtitle),
            trailing: AppDropdown<CanvasEdge>(
              key: Keys.settingsBrushSizeSliderEdgeDropdown,
              value: appPreferences.brushSizeSliderEdge,
              onChanged: (CanvasEdge? value) {
                if (value != null) {
                  appPreferences.setBrushSizeSliderEdge(value);
                }
              },
              items: <AppDropdownItem<CanvasEdge>>[
                for (final CanvasEdge edge in CanvasEdge.values)
                  AppDropdownItem<CanvasEdge>(
                    value: edge,
                    child: AppText(_canvasEdgeLabel(l10n, edge)),
                  ),
              ],
            ),
          ),
          const AppDivider(),
          AppSwitchListTile(
            title: AppText(l10n.penOnlyDrawingTitle),
            subtitle: AppText(l10n.penOnlyDrawingSubtitle, variant: AppTextVariant.subtitle),
            value: appPreferences.penOnlyDrawing,
            onChanged: (bool value) => setState(() {
              appPreferences.setPenOnlyDrawing(value);
            }),
          ),
          const AppDivider(),
          AppSwitchListTile(
            key: Keys.settingsQuickShapeSwitch,
            title: AppText(l10n.quickShapeTitle),
            subtitle: AppText(l10n.quickShapeSubtitle, variant: AppTextVariant.subtitle),
            value: appPreferences.quickShape,
            onChanged: appPreferences.setQuickShape,
          ),
          if (supportsFingerTapGestures) ...<Widget>[
            const AppDivider(),
            AppSwitchListTile(
              key: Keys.settingsFingerTapGesturesSwitch,
              title: AppText(l10n.fingerTapGesturesTitle),
              subtitle: AppText(l10n.fingerTapGesturesSubtitle, variant: AppTextVariant.subtitle),
              value: appPreferences.fingerTapGestures,
              onChanged: appPreferences.setFingerTapGestures,
            ),
          ],
          if (TrackpadPressure.isSupported) ...<Widget>[
            const AppDivider(),
            AppSwitchListTile(
              title: AppText(l10n.trackpadPressureTitle),
              subtitle: AppText(l10n.trackpadPressureSubtitle, variant: AppTextVariant.subtitle),
              value: appPreferences.trackpadPressure,
              onChanged: (bool value) => setState(() {
                appPreferences.setTrackpadPressure(value);
              }),
            ),
          ],
          if (!kIsWeb) ...<Widget>[
            const AppDivider(),
            AppSwitchListTile(
              title: AppText(l10n.keepSaveBackupsTitle),
              subtitle: AppText(l10n.keepSaveBackupsSubtitle, variant: AppTextVariant.subtitle),
              value: appPreferences.keepSaveBackups,
              onChanged: (bool value) => setState(() {
                appPreferences.setKeepSaveBackups(value);
              }),
            ),
          ],
          const AppDivider(),
          AppButtonText(
            onPressed: () {
              showShortcutsHelp(context);
            },
            text: l10n.keyboardShortcuts,
          ),
        ],
      ),
    );
  }
}

/// The settings label for the brush size slider on [edge].
String _canvasEdgeLabel(AppLocalizations l10n, CanvasEdge edge) {
  return switch (edge) {
    CanvasEdge.left => l10n.brushSizeSliderEdgeLeft,
    CanvasEdge.right => l10n.brushSizeSliderEdgeRight,
  };
}

/// The settings label for [size].
String _controlSizeLabel(AppLocalizations l10n, ControlSize size) {
  return switch (size) {
    ControlSize.automatic => l10n.controlSizeAutomatic,
    ControlSize.compact => l10n.controlSizeCompact,
    ControlSize.large => l10n.controlSizeLarge,
  };
}
