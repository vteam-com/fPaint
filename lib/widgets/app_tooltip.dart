import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// The devices that cannot hover, so they read a tooltip by holding instead.
const Set<PointerDeviceKind> _heldDevices = <PointerDeviceKind>{
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
};

/// A tooltip widget replacing Material [Tooltip].
///
/// A mouse shows it by hovering. A finger or a pen shows it by holding, when
/// [showsOnLongPress], for as long as it stays down: an icon can then be
/// identified without trying it out.
class AppTooltip extends StatefulWidget {
  const AppTooltip({
    super.key,
    required this.message,
    required this.child,
    this.showsOnLongPress = false,
  });
  final Widget child;
  final String message;

  /// Whether holding [child] with a finger or a pen shows [message]. Leave it
  /// off where holding already does something.
  final bool showsOnLongPress;
  @override
  State<AppTooltip> createState() => _AppTooltipState();
}

class _AppTooltipState extends State<AppTooltip> {
  OverlayEntry? _overlayEntry;
  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget hoverRegion = MouseRegion(
      onEnter: (_) => _show(isBelow: true),
      onExit: (_) => _hide(),
      child: widget.child,
    );
    if (!widget.showsOnLongPress) {
      return hoverRegion;
    }
    return GestureDetector(
      supportedDevices: _heldDevices,
      // Above, where the finger doesn't cover it.
      onLongPressStart: (LongPressStartDetails _) => _show(isBelow: false),
      onLongPressEnd: (LongPressEndDetails _) => _hide(),
      onLongPressCancel: _hide,
      excludeFromSemantics: true,
      child: hoverRegion,
    );
  }

  void _hide() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  /// Inserts an [OverlayEntry] showing the message below this widget, or above
  /// it, and always on screen.
  void _show({required bool isBelow}) {
    _hide();
    final RenderObject? renderObject = context.findRenderObject();
    if (renderObject == null || renderObject is! RenderBox) {
      return;
    }
    final OverlayState overlay = Overlay.of(context);
    final RenderBox box = renderObject;
    final Rect target = box.localToGlobal(Offset.zero, ancestor: overlay.context.findRenderObject()) & box.size;

    _overlayEntry = OverlayEntry(
      builder: (BuildContext _) {
        return Positioned.fill(
          child: IgnorePointer(
            child: CustomSingleChildLayout(
              delegate: _TooltipLayoutDelegate(target: target, isBelow: isBelow),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                    vertical: AppSpacing.small,
                  ),
                  // An overlay entry is its own tree root, so a [Text] inside
                  // it has no [DefaultTextStyle] between itself and the app and
                  // falls back to [WidgetsApp.textStyle] — which MaterialApp sets
                  // to a "consider putting your text in a Material" style drawn
                  // with doubled yellow underlines. Passing a style to the [Text]
                  // was not enough: the fallback still supplied the decoration
                  // that style leaves unset.
                  child: DefaultTextStyle(
                    style: AppTextStyle.label,
                    child: Text(widget.message),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }
}

/// Centers a tooltip below or above [target], on whichever side has room, and
/// clear of the screen's edges.
class _TooltipLayoutDelegate extends SingleChildLayoutDelegate {
  const _TooltipLayoutDelegate({required this.target, required this.isBelow});

  /// Whether the tooltip goes below the target when both sides have room.
  final bool isBelow;

  /// The area of the widget the tooltip is about.
  final Rect target;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => positionDependentBox(
    size: size,
    childSize: childSize,
    target: target.center,
    preferBelow: isBelow,
    verticalOffset: target.height / AppMath.pair + AppSpacing.small,
    margin: AppSpacing.small,
  );

  @override
  bool shouldRelayout(_TooltipLayoutDelegate oldDelegate) =>
      target != oldDelegate.target || isBelow != oldDelegate.isBelow;
}
