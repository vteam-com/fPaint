import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_update_check.dart';
import 'package:fpaint/updates/app_release.dart';
import 'package:fpaint/updates/app_update_controller.dart';
import 'package:fpaint/updates/update_page.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/update_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// The About box's update line: checks for a newer fPaint on request, tells
/// what it found, and installs it.
///
/// Builds that don't update themselves open the page offering their newer
/// versions instead ([updatePageFor]); the web has none, so it shows nothing.
class AboutUpdateSection extends StatefulWidget {
  /// Creates an [AboutUpdateSection].
  const AboutUpdateSection({
    super.key,
    required this.controller,
    required this.confirmQuit,
    this.checkOnOpen = false,
  });

  /// Whether to check as soon as the section appears.
  final bool checkOnOpen;

  /// Asks whether unsaved work may be left behind to install an update.
  final UpdateQuitConfirmation confirmQuit;

  /// Finds and installs the releases.
  final AppUpdateController controller;

  @override
  State<AboutUpdateSection> createState() => _AboutUpdateSectionState();
}

class _AboutUpdateSectionState extends State<AboutUpdateSection> {
  bool _checking = false;
  AppUpdateCheck? _lastCheck;
  @override
  void initState() {
    super.initState();
    if (widget.checkOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((Duration _) => unawaited(_check()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppUpdateController controller = widget.controller;
    if (controller.updater == null && updatePageFor(defaultTargetPlatform) == null) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final AppLocalizations l10n = context.l10n;
        final AppRelease? release = controller.available;
        final String? status = _status(l10n, release);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.small,
          children: <Widget>[
            if (status != null) AppText(status),
            if (!_checking && !controller.installing)
              release == null
                  ? AppButtonText(
                      key: Keys.aboutCheckForUpdatesButton,
                      onPressed: _check,
                      text: l10n.checkForUpdates,
                    )
                  : AppButtonPrimary(
                      key: Keys.aboutInstallUpdateButton,
                      onPressed: () => installAvailableUpdate(context, controller, confirmQuit: widget.confirmQuit),
                      text: l10n.updateAndRestart,
                    ),
          ],
        );
      },
    );
  }

  /// Checks for a newer release, or opens the page offering them when this
  /// build does not update itself.
  Future<void> _check() async {
    if (!mounted) {
      return;
    }
    if (widget.controller.updater == null) {
      final Uri? page = updatePageFor(defaultTargetPlatform);
      if (page != null) {
        await launchUrl(page, mode: LaunchMode.externalApplication);
      }
      return;
    }
    setState(() => _checking = true);
    final AppUpdateCheck result = await widget.controller.check();
    if (mounted) {
      setState(() {
        _checking = false;
        _lastCheck = result;
      });
    }
  }

  /// What is going on, most pressing first; null before the first check.
  String? _status(AppLocalizations l10n, AppRelease? release) {
    if (widget.controller.installing) {
      return l10n.updateInstalling;
    }
    if (_checking) {
      return l10n.updateChecking;
    }
    if (release != null) {
      return l10n.updateAvailable(release.version.toString());
    }
    return switch (_lastCheck) {
      AppUpdateCheck.upToDate => l10n.updateUpToDate,
      AppUpdateCheck.failed => l10n.updateCheckFailed,
      AppUpdateCheck.updateAvailable || null => null,
    };
  }
}
