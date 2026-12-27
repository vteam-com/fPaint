import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_icon.dart';

/// The round, draggable handle of an on-canvas drawing guide (the ruler's
/// grips, the symmetry guide's centre and rotate handles).
class GuideHandle extends StatelessWidget {
  /// Creates a handle showing [icon] on a disc of [discSize]. [gestureKey]
  /// identifies the part that takes the pointer.
  const GuideHandle({
    super.key,
    required this.gestureKey,
    required this.semanticsLabel,
    required this.cursor,
    required this.icon,
    required this.discSize,
    required this.onPanStart,
    required this.onPanUpdate,
    double? touchSize,
    this.onPanEnd,
    this.onDoubleTap,
  }) : touchSize = touchSize ?? discSize;

  final MouseCursor cursor;

  /// Diameter of the visible disc.
  final double discSize;
  final Key gestureKey;
  final AppIcon icon;
  final VoidCallback? onDoubleTap;

  /// Called when the drag ends or is cancelled.
  final VoidCallback? onPanEnd;
  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final String semanticsLabel;

  /// Side of the square that takes the pointer; the disc's size by default.
  final double touchSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      child: GestureDetector(
        key: gestureKey,
        behavior: HitTestBehavior.opaque,
        // Report the drag start where the pointer went down, not where it
        // crossed the slop, so the point grabbed stays under the pointer.
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: onPanStart,
        onPanUpdate: onPanUpdate,
        onPanEnd: (DragEndDetails _) => onPanEnd?.call(),
        onPanCancel: onPanEnd,
        onDoubleTap: onDoubleTap,
        child: MouseRegion(
          cursor: cursor,
          child: SizedBox.square(
            dimension: touchSize,
            child: Center(
              child: Container(
                width: discSize,
                height: discSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.overlayDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.accent, width: AppStroke.regular),
                ),
                child: AppSvgIcon(icon: icon, color: AppColors.white, size: discSize / AppMath.pair),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Converts [globalPosition] into the space of the widget built by [context].
Offset globalToLocalOf(BuildContext context, Offset globalPosition) {
  final RenderBox box = context.findRenderObject()! as RenderBox;
  return box.globalToLocal(globalPosition);
}
