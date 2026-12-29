import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/notification_action.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_overlay_surface.dart';
import 'package:fpaint/widgets/app_progress.dart';

const String _previewMessage = 'Saved';
const String _previewSubtitle = 'landscape.ora';

/// A short message over the editor, clear of the controls it has nothing to do
/// with.
///
/// On a phone the brush size slider, the tool strip, the sheets and the
/// keyboard all come from the bottom, so the message sits under the toolbar;
/// elsewhere it sits at the bottom.
class AppNotificationCard extends StatelessWidget {
  /// Creates the card saying [message].
  const AppNotificationCard({
    super.key,
    required this.message,
    this.subtitle,
    this.isProgress = false,
    this.copyable = false,
    this.action,
    this.onAction,
  });

  /// The one thing the message lets the user do, shown as a button.
  final NotificationAction? action;

  /// Whether a button copies the text, as for an error someone may report.
  final bool copyable;

  /// Whether the message stands for work still going on.
  final bool isProgress;

  /// What happened.
  final String message;

  /// Called when [action]'s button is pressed.
  final VoidCallback? onAction;

  /// The file or reason concerned.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isCompact = WindowSizeClass.fromSize(constraints.biggest) == WindowSizeClass.compact;
        final MediaQueryData media = MediaQuery.of(context);
        final EdgeInsets insets = EdgeInsets.fromLTRB(
          math.max(media.padding.left, AppSpacing.large),
          media.padding.top + AppLayout.shellTopBarHeight + AppSpacing.medium,
          math.max(media.padding.right, AppSpacing.large),
          math.max(media.padding.bottom, AppSpacing.large) + media.viewInsets.bottom,
        );

        return Padding(
          padding: insets,
          child: Align(
            alignment: isCompact ? Alignment.topCenter : Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppLayout.modalSheetContentMaxWidth),
              child: AppOverlaySurface(
                borderRadius: BorderRadius.circular(AppRadius.large),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.large,
                    vertical: AppSpacing.medium,
                  ),
                  child: _buildContent(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The text between the progress ring, when there is one, and the buttons.
  Widget _buildContent(BuildContext context) {
    final NotificationAction? action = this.action;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.big,
      children: <Widget>[
        if (isProgress)
          const SizedBox.square(
            dimension: AppLayout.iconSize,
            child: FittedBox(
              child: SizedBox.square(
                dimension: AppLayout.loaderRadius,
                child: AppProgressIndicator(),
              ),
            ),
          ),
        Flexible(child: _buildText(context)),
        if (copyable)
          AppButtonIcon(
            icon: AppIcon.copy,
            tooltip: context.l10n.copyToClipboard,
            color: AppColors.white,
            onPressed: _copyToClipboard,
          ),
        if (action != null)
          AppButtonText(
            key: Keys.notificationAction,
            text: action.label,
            onPressed: onAction ?? action.onPressed,
          ),
      ],
    );
  }

  /// The text, which brings its own style: an overlay has none above it but
  /// the framework's yellow-underlined warning.
  Widget _buildText(BuildContext context) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);
    final String? subtitle = this.subtitle;
    final TextStyle messageStyle = subtitle == null ? AppTextStyle.body : AppTextStyle.bodyBold;

    return Padding(
      // A line of text alone is lower than a button beside it.
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.thin,
        children: <Widget>[
          DefaultTextStyle(
            style: messageStyle.copyWith(color: AppColors.white, fontSize: profile.fontSize),
            child: Text(message),
          ),
          if (subtitle != null)
            DefaultTextStyle(
              style: AppTextStyle.subtitle.copyWith(fontSize: profile.captionFontSize),
              child: Text(subtitle),
            ),
        ],
      ),
    );
  }

  /// Copies the whole text to the system clipboard.
  void _copyToClipboard() {
    final String text = subtitle == null ? message : '$message\n$subtitle';
    unawaited(Clipboard.setData(ClipboardData(text: text)));
  }
}

/// A preview of [AppNotificationCard].
@Preview(name: 'AppNotificationCard')
Widget appNotificationCardPreview() => const AppNotificationCard(
  message: _previewMessage,
  subtitle: _previewSubtitle,
);
