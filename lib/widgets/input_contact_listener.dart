import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/notification_action.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_snackbar.dart';

/// How long the pen-detected notice stays up, long enough to reach its Undo.
const Duration penOnlyDrawingNoticeDuration = Duration(seconds: 8);

/// Watches every completed pointer contact anywhere in the editor (canvas,
/// toolbars and panels alike), in the app and inside a host app.
///
/// - Each contact records the input that made it, so the controls size for
///   it ([ShellProvider.registerPointerContact]). Only a lifted pointer
///   counts: hovering, scrolling and pinching never resize the controls, and
///   nothing resizes under a pointer that is still down.
/// - The first pen contact turns pen-only drawing on, once, with a notice
///   that can undo it ([enablePenOnlyDrawingOnFirstPen]).
class InputContactListener extends StatelessWidget {
  /// Creates the listener around [child].
  const InputContactListener({
    super.key,
    required this.shellProvider,
    required this.preferences,
    required this.child,
  });

  /// The editor.
  final Widget child;

  /// Persisted settings holding pen-only drawing.
  final AppPreferences preferences;

  /// Shell state that records the dominant input.
  final ShellProvider shellProvider;
  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerUp: (PointerUpEvent event) => _onContactCompleted(context, event.kind),
      child: child,
    );
  }

  /// Records the input of a lifted [kind] pointer, and at the first pen
  /// contact turns pen-only drawing on and offers to undo that.
  void _onContactCompleted(BuildContext context, PointerDeviceKind kind) {
    shellProvider.registerPointerContact(kind);
    if (!isPenPointer(kind) || !enablePenOnlyDrawingOnFirstPen(preferences)) {
      return;
    }
    AppNotificationOverlay.show(
      context,
      context.l10n.penOnlyDrawingAutoEnabled,
      duration: penOnlyDrawingNoticeDuration,
      action: NotificationAction(
        label: context.l10n.undo,
        onPressed: () => unawaited(preferences.setPenOnlyDrawing(false)),
      ),
    );
  }
}

/// Whether [kind] is a pen: its tip or its eraser end.
bool isPenPointer(PointerDeviceKind kind) =>
    kind == PointerDeviceKind.stylus || kind == PointerDeviceKind.invertedStylus;

/// Turns pen-only drawing on at the first pen contact, and returns whether it
/// did.
///
/// Happens once per install: the first pen contact is recorded even when
/// pen-only drawing is already on, so turning it off later is final. With a
/// pen in hand, a resting palm or a stray finger should move the view, not
/// paint.
bool enablePenOnlyDrawingOnFirstPen(AppPreferences preferences) {
  if (preferences.firstPenContactHandled) {
    return false;
  }
  unawaited(preferences.setFirstPenContactHandled(true));
  if (preferences.penOnlyDrawing) {
    return false;
  }
  unawaited(preferences.setPenOnlyDrawing(true));
  return true;
}
