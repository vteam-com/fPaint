import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/notification_action.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_progress.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger(logNameAppSnackbar);

final GlobalKey<NavigatorState> appSnackBarNavigatorKey = GlobalKey<NavigatorState>();
final RegExp _pathSeparatorPattern = RegExp(r'[\\/]');
final TextStyle _snackBarBodyStyle = AppTextStyle.body.copyWith(
  color: AppColors.white,
);
final TextStyle _snackBarTitleStyle = AppTextStyle.bodyBold.copyWith(
  color: AppColors.white,
);
final TextStyle _snackBarSubtitleStyle = AppTextStyle.subtitle.copyWith(
  fontSize: AppFontSize.medium,
);

String _fileNameFromPath(String path) {
  final List<String> parts = path.split(_pathSeparatorPattern);
  return parts.isEmpty ? path : parts.last;
}

OverlayState? _resolveSnackBarOverlayState(BuildContext context) {
  return appSnackBarNavigatorKey.currentState?.overlay ?? Overlay.maybeOf(context, rootOverlay: true);
}

BuildContext? _resolveGlobalSnackBarContext() {
  return appSnackBarNavigatorKey.currentContext;
}

/// Builds the text block shown inside snackbar notifications.
Widget _buildSnackBarTextContent(
  String message, {
  String? subtitle,
}) {
  if (subtitle == null) {
    // Wrapped, not merely styled: this renders inside an overlay entry, where
    // a [Text] falls back to [WidgetsApp.textStyle] — MaterialApp's "consider
    // putting your text in a Material" style, drawn with doubled yellow
    // underlines — for want of a [DefaultTextStyle] ancestor. A style on the
    // [Text] alone left that fallback's decoration in place. Every label below
    // is wrapped the same way.
    return DefaultTextStyle(
      style: _snackBarBodyStyle,
      child: Text(message),
    );
  }

  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      DefaultTextStyle(
        style: _snackBarTitleStyle,
        child: Text(message),
      ),
      const SizedBox(height: AppSpacing.small),
      DefaultTextStyle(
        style: _snackBarSubtitleStyle,
        child: Text(subtitle),
      ),
    ],
  );
}

/// A notification overlay replacing Material [SnackBar] + [ScaffoldMessenger].
///
/// Use [AppNotificationOverlay.show] to display a transient message.
class AppNotificationOverlay {
  AppNotificationOverlay._();

  static OverlayEntry? _activeEntry;
  static Timer? _timer;

  /// Duration before auto-dismissal.
  static const Duration _defaultDuration = Duration(seconds: 4);

  /// Shows a text notification at the bottom of the screen.
  ///
  /// When [copyable] is true (e.g. for errors), a copy button appears on the far
  /// right that copies the full message (and [subtitle]) to the clipboard.
  ///
  /// With an [action], a button labelled with its [NotificationAction.label]
  /// appears on the far right; pressing it dismisses the notification and
  /// runs it.
  static void show(
    BuildContext context,
    String message, {
    String? subtitle,
    Duration? duration,
    bool isProgress = false,
    bool copyable = false,
    NotificationAction? action,
  }) {
    _dismiss();

    final OverlayState? overlayState = _resolveSnackBarOverlayState(context);
    if (overlayState == null) {
      return;
    }

    _activeEntry = OverlayEntry(
      builder: (BuildContext _) {
        return Positioned(
          bottom: AppSpacing.large,
          left: AppSpacing.large,
          right: AppSpacing.large,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.large,
                  vertical: AppSpacing.big,
                ),
                child: isProgress
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: subtitle == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                        children: <Widget>[
                          const SizedBox.square(
                            dimension: AppLayout.iconSize,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox.square(
                                dimension: AppLayout.loaderRadius,
                                child: AppProgressIndicator(),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.big),
                          Flexible(
                            child: _buildSnackBarTextContent(
                              message,
                              subtitle: subtitle,
                            ),
                          ),
                        ],
                      )
                    : copyable
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Flexible(
                            child: _buildSnackBarTextContent(
                              message,
                              subtitle: subtitle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.big),
                          AppButtonIcon(
                            icon: AppIcon.copy,
                            tooltip: context.l10n.copyToClipboard,
                            color: AppColors.white,
                            onPressed: () => _copyToClipboard(message, subtitle),
                          ),
                        ],
                      )
                    : action != null
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Flexible(
                            child: _buildSnackBarTextContent(
                              message,
                              subtitle: subtitle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.big),
                          AppButtonText(
                            key: Keys.notificationAction,
                            text: action.label,
                            onPressed: () {
                              _dismiss();
                              action.onPressed();
                            },
                          ),
                        ],
                      )
                    : _buildSnackBarTextContent(
                        message,
                        subtitle: subtitle,
                      ),
              ),
            ),
          ),
        );
      },
    );

    overlayState.insert(_activeEntry!);
    if (isProgress == false) {
      _timer = Timer(duration ?? _defaultDuration, _dismiss);
    }
  }

  /// Copies the notification's [message] (and [subtitle], when present) to the
  /// system clipboard.
  static void _copyToClipboard(String message, String? subtitle) {
    final String text = subtitle == null ? message : '$message\n$subtitle';
    unawaited(Clipboard.setData(ClipboardData(text: text)));
  }

  /// Dismisses the active notification overlay, if any.
  static void dismiss() {
    _dismiss();
  }

  static void _dismiss() {
    _timer?.cancel();
    _timer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }
}

/// Shows a notification overlay only when [context] is still mounted.
void showSnackBarIfMounted(
  BuildContext context,
  String message, {
  String? subtitle,
  Duration? duration,
  bool copyable = false,
}) {
  if (!context.mounted) {
    return;
  }

  AppNotificationOverlay.show(
    context,
    message,
    subtitle: subtitle,
    duration: duration,
    copyable: copyable,
  );
}

/// Shows a global notification overlay message using the app navigator context.
void showGlobalSnackBarMessage(
  String message, {
  String? subtitle,
  Duration? duration,
  bool copyable = false,
}) {
  final BuildContext? context = _resolveGlobalSnackBarContext();
  if (context == null) {
    return;
  }

  AppNotificationOverlay.show(
    context,
    message,
    subtitle: subtitle,
    duration: duration,
    copyable: copyable,
  );
}

/// Shows a persistent notification with a progress indicator.
void showGlobalProgressSnackBarMessage(
  String message, {
  String? subtitle,
}) {
  final BuildContext? context = _resolveGlobalSnackBarContext();
  if (context == null) {
    return;
  }

  AppNotificationOverlay.show(
    context,
    message,
    subtitle: subtitle,
    isProgress: true,
  );
}

/// Dismisses the active global notification, if any.
void dismissGlobalSnackBarMessage() {
  AppNotificationOverlay.dismiss();
}

/// Runs an asynchronous task while showing global progress feedback.
Future<T> runWithGlobalProgressSnackBar<T>({
  required Future<T> Function() task,
  required VoidCallback showInProgress,
  VoidCallback? showOnSuccess,
}) async {
  showInProgress();

  try {
    final T result = await task();
    if (showOnSuccess != null) {
      showOnSuccess();
    } else {
      dismissGlobalSnackBarMessage();
    }
    return result;
  } catch (e, stackTrace) {
    _log.warning('Task failed while showing snackbar progress', e, stackTrace);
    dismissGlobalSnackBarMessage();
    rethrow;
  }
}

/// Runs a file save task with global saving and saved notifications.
Future<T> runWithGlobalFileSaveSnackBar<T>({
  required String initialFilePath,
  required String Function() completedFilePathBuilder,
  required Future<T> Function() task,
  Duration? completedDuration,
}) {
  return runWithGlobalProgressSnackBar<T>(
    showInProgress: () {
      showGlobalSavingFileSnackBar(initialFilePath);
    },
    showOnSuccess: () {
      showGlobalSavedFileSnackBar(
        completedFilePathBuilder(),
        duration: completedDuration,
      );
    },
    task: task,
  );
}

/// Shows a persistent save-in-progress notification with the target file name.
void showGlobalSavingFileSnackBar(String filePath) {
  final BuildContext? context = _resolveGlobalSnackBarContext();
  if (context == null) {
    return;
  }

  showGlobalProgressSnackBarMessage(
    context.l10n.savingLabel,
    subtitle: _fileNameFromPath(filePath),
  );
}

/// Shows a global save confirmation snackbar with the saved file name.
void showGlobalSavedFileSnackBar(
  String filePath, {
  Duration? duration,
}) {
  final BuildContext? context = _resolveGlobalSnackBarContext();
  if (context == null) {
    return;
  }

  context.showSavedFileSnackBar(
    filePath,
    duration: duration,
  );
}

/// Convenience extension so any [BuildContext] can show a notification overlay.
extension AppSnackBarBuildContextX on BuildContext {
  /// Shows a notification overlay message if the context is still mounted.
  ///
  /// Pass [copyable] as true for errors so a copy button is shown.
  void showSnackBarMessage(
    String message, {
    String? subtitle,
    Duration? duration,
    bool copyable = false,
  }) {
    showSnackBarIfMounted(
      this,
      message,
      subtitle: subtitle,
      duration: duration,
      copyable: copyable,
    );
  }

  /// Shows a save confirmation snackbar with the saved file name as subtitle.
  void showSavedFileSnackBar(
    String filePath, {
    Duration? duration,
  }) {
    showSnackBarMessage(
      l10n.savedLabel,
      subtitle: _fileNameFromPath(filePath),
      duration: duration,
    );
  }
}
