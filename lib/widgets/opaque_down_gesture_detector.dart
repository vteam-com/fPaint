import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// A [GestureDetector] for something dragged by hand (a guide handle, a window
/// title bar): its whole area takes the pointer, and a drag starts from the
/// point grabbed.
class OpaqueDownGestureDetector extends StatelessWidget {
  /// Creates the [GestureDetector].
  const OpaqueDownGestureDetector({
    super.key,
    required this.child,
    this.onDoubleTap,
    this.onPanCancel,
    this.onPanEnd,
    this.onPanStart,
    required this.onPanUpdate,
  });

  /// Passed to [GestureDetector]'s `child`.
  final Widget? child;

  /// Passed to [GestureDetector]'s `onDoubleTap`.
  final void Function()? onDoubleTap;

  /// Passed to [GestureDetector]'s `onPanCancel`.
  final void Function()? onPanCancel;

  /// Passed to [GestureDetector]'s `onPanEnd`.
  final void Function(DragEndDetails)? onPanEnd;

  /// Passed to [GestureDetector]'s `onPanStart`.
  final void Function(DragStartDetails)? onPanStart;

  /// Passed to [GestureDetector]'s `onPanUpdate`.
  final void Function(DragUpdateDetails)? onPanUpdate;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Report the drag start where the pointer went down, not where it
      // crossed the slop, so the point grabbed stays under the pointer.
      dragStartBehavior: DragStartBehavior.down,
      onDoubleTap: onDoubleTap,
      onPanCancel: onPanCancel,
      onPanEnd: onPanEnd,
      onPanStart: onPanStart,
      onPanUpdate: onPanUpdate,
      child: child,
    );
  }
}
