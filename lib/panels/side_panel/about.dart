import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/version.dart';
import 'package:fpaint/pages/platforms_page.dart';
import 'package:fpaint/panels/side_panel/attribution_dialog.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/updates/app_update_controller.dart';
import 'package:fpaint/widgets/about_update_section.dart';
import 'package:fpaint/widgets/app_logo_image.dart';
import 'package:fpaint/widgets/editor_page_route.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/workflows/quit_confirmation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shows the About box: fPaint's version and build number, its updates, and
/// everything there is to read about it (platforms, source code, privacy
/// policy, attribution).
///
/// Updates and platforms are the standalone app's: a host app embedding the
/// editor provides no [AppUpdateController] and shows neither.
///
/// [context] is the editor's; [checkForUpdates] checks for a newer version as
/// the box opens.
void showAboutBox(BuildContext context, {bool checkForUpdates = false}) {
  final AppLocalizations l10n = context.l10n;
  final Size screenSize = MediaQuery.sizeOf(context);
  final String screenResolution = '${screenSize.width.toInt()} x ${screenSize.height.toInt()}';
  // Read here: the dialog can build above the scopes of a host app.
  final LayersProvider? layers = LayersProvider.maybeOf(context);
  final bool isEmbedded = InheritedControllerScope.maybeOf<ShellProvider>(context, listen: false)?.isEmbedded ?? false;
  final AppUpdateController? updates = isEmbedded
      ? null
      : InheritedControllerScope.maybeOf<AppUpdateController>(context, listen: false);

  showAppDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AppDialog(
        title: appName,
        titleIcon: const AppLogoImage(size: AppLayout.appIconSize),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.medium,
          children: <Widget>[
            AppText(l10n.aboutVersion(packageVersion, packageBuildNumber)),
            if (updates != null)
              AboutUpdateSection(
                controller: updates,
                checkOnOpen: checkForUpdates,
                confirmQuit: (BuildContext context) async =>
                    layers == null || await confirmQuitWithUnsavedChanges(layers: layers, context: context),
              ),
            const AppDivider(),
            if (updates != null)
              AppButtonText(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  pushEditorPage(context, const PlatformsPage());
                },
                text: l10n.platforms,
              ),
            AppButtonText(
              onPressed: () => launchUrl(Uri.parse(AppConfig.repositoryUrl)),
              text: l10n.githubRepo,
            ),
            AppButtonText(
              onPressed: () => launchUrl(Uri.parse(AppConfig.privacyPolicyUrl)),
              text: l10n.privacyPolicy,
            ),
            AppButtonText(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await showAttributionDialog(context);
              },
              text: l10n.flutterAttribution,
            ),
            const AppDivider(),
            AppText(l10n.deviceScreenResolution(screenResolution), variant: AppTextVariant.subtitle),
            const AppText(AppConfig.applicationCopyright, variant: AppTextVariant.subtitle),
          ],
        ),
        actions: <Widget>[
          AppRowPrimaryButton(
            onPressed: () => Navigator.pop(dialogContext),
            text: l10n.close,
          ),
        ],
      );
    },
  );
}
