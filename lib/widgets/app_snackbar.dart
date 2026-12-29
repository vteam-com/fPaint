import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/notification_action.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/widgets/app_notification_card.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger(logNameAppSnackbar);

final GlobalKey<NavigatorState> appSnackBarNavigatorKey = GlobalKey<NavigatorState>();
final RegExp _pathSeparatorPattern = RegExp(r'[\\/]');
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

/// A notification overlay replacing Material [SnackBar] + [ScaffoldMessenger].
///
/// Use [AppNotificationOverlay.show] to display a transient message.
class AppNotificationOverlay {
  AppNotificationOverlay._();

  static OverlayEntry? _activeEntry;
  static Timer? _timer;

  /// Duration before auto-dismissal.
  static const Duration _defaultDuration = Duration(seconds: 4);

  /// Shows a text notification in an [AppNotificationCard].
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

    // The overlay can sit above the editor's scopes, which size the buttons.
    final Widget notification = reprovideEditorControllerScopes(
      context,
      AppNotificationCard(
        message: message,
        subtitle: subtitle,
        isProgress: isProgress,
        copyable: copyable,
        action: action,
        onAction: action == null
            ? null
            : () {
                _dismiss();
                action.onPressed();
              },
      ),
    );
    _activeEntry = OverlayEntry(
      builder: (BuildContext _) => Positioned.fill(child: notification),
    );

    overlayState.insert(_activeEntry!);
    if (isProgress == false) {
      _timer = Timer(duration ?? _defaultDuration, _dismiss);
    }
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
