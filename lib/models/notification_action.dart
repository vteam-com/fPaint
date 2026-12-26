import 'package:flutter/foundation.dart';

/// A button offered on a notification, such as Undo.
class NotificationAction {
  /// Creates an action labelled [label] that runs [onPressed].
  const NotificationAction({required this.label, required this.onPressed});

  /// The button's label.
  final String label;

  /// Runs when the button is pressed, after the notification is dismissed.
  final VoidCallback onPressed;
}
