import 'package:flutter/widgets.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Asks the user to confirm an action that throws work away.
///
/// Shows [title] (and [message], when given) with a destructive [confirmLabel]
/// button and a cancel button labelled [cancelLabel] (the localized "Cancel"
/// when omitted). Returns `true` only when the user chose [confirmLabel];
/// dismissing the dialog counts as cancelling.
///
/// Every discard, quit and replace-document prompt goes through here, so they
/// share one layout and one dismissal rule.
Future<bool> confirmDestructiveAction({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  String? message,
  String? cancelLabel,
}) async {
  final String resolvedCancelLabel = cancelLabel ?? context.l10n.cancel;
  final bool? confirmed = await showAppDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AppDialog(
        title: title,
        content: message == null ? null : AppText(message),
        actions: <Widget>[
          AppRowSecondaryButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            text: resolvedCancelLabel,
          ),
          AppRowDangerButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            text: confirmLabel,
          ),
        ],
      );
    },
  );

  return confirmed == true;
}

/// Asks the user whether they want to discard their current unsaved work.
///
/// Returns `true` when the user chose to discard, `false` otherwise.
///
/// - Parameters:
///   - context: The [BuildContext] used to display the dialog.
Future<bool> confirmDiscardCurrentWork(BuildContext context) {
  final AppLocalizations l10n = context.l10n;
  return confirmDestructiveAction(
    context: context,
    title: l10n.discardCurrentDocumentQuestion,
    confirmLabel: l10n.discard,
    cancelLabel: l10n.no,
  );
}

/// Returns whether the caller may replace the current document.
///
/// Proceeds straight away when [layers] has no unsaved changes; otherwise asks
/// via [confirmDiscardCurrentWork] and returns the user's answer.
Future<bool> confirmDiscardIfChanged(
  BuildContext context,
  LayersProvider layers,
) async {
  return !layers.hasChanged || await confirmDiscardCurrentWork(context);
}
