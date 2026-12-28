import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/providers/undo_provider.dart';
import 'package:fpaint/widgets/app_button_row.dart';
import 'package:fpaint/widgets/app_overlay.dart';

/// Dialog content container replacing Material [AlertDialog].
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.title,
    this.titleIcon,
    this.content,
    this.actions,
    this.maxWidth = AppLayout.dialogWidth,
  });
  final List<Widget>? actions;
  final Widget? content;
  final double maxWidth;

  /// The dialog title displayed as bold text.
  final String? title;

  /// An optional icon shown before the title text.
  final Widget? titleIcon;
  @override
  Widget build(BuildContext context) {
    // Room for the keyboard, the notch and a margin on a phone-sized screen; a
    // window wider than the dialog shows no difference.
    return SafeArea(
      minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Container(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: AppOverlaySurface(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.large),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (title != null)
                    () {
                      final String dialogTitle = title!;
                      return DefaultTextStyle(
                        style: AppTextStyle.title,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.large),
                          child: titleIcon != null
                              ? Row(
                                  spacing: AppSpacing.medium,
                                  children: <Widget>[
                                    titleIcon!,
                                    Text(dialogTitle),
                                  ],
                                )
                              : Text(dialogTitle),
                        ),
                      );
                    }(),
                  if (content != null)
                    Flexible(
                      child: SingleChildScrollView(
                        child: DefaultTextStyle(
                          style: AppTextStyle.body,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.large),
                            child: content!,
                          ),
                        ),
                      ),
                    ),
                  if (actions != null && actions!.isNotEmpty)
                    AppButtonRow(
                      actions: actions!,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a dialog using the widgets-layer [showGeneralDialog].
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showAppOverlay<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: builder,
  );
}

/// A preview of [AppDialog].
@Preview(name: 'AppDialog', wrapper: appDialogPreviewScopes)
Widget appDialogPreview() => const AppDialog();

/// Provides the scopes the app provides to its widgets, which the
/// previews of this file read.
Widget appDialogPreviewScopes(Widget child) => provideEditorControllerScopes(
  shell: ShellProvider(),
  preferences: AppPreferences(),
  app: AppProvider(),
  layers: LayersProvider(),
  undo: UndoProvider(),
  child: child,
);
