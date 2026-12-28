// ignore: fcheck_one_class_per_file
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_divider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/app_overlay.dart';
import 'package:fpaint/widgets/app_text.dart';

/// A popup menu item replacing Material [PopupMenuItem].
class AppPopupMenuItem<T> {
  const AppPopupMenuItem({
    required this.value,
    required this.child,
    this.key,
    this.startsGroup = false,
  });

  final T value;
  final Widget child;
  final Key? key;

  /// Whether a divider above this item sets it, and those after it, apart.
  final bool startsGroup;
}

/// Builds the standard popup menu entry: an optional leading [icon] (tinted
/// [iconColor]), the [text] label and an optional [subtitle] line beneath it.
///
/// [shortcut] is the keyboard shortcut label shown at the trailing edge, and
/// [startsGroup] draws a divider above the entry.
///
/// [key] is placed on the entry's content row so tests can find it.
AppPopupMenuItem<T> buildMenuItem<T>({
  required T value,
  required String text,
  String? subtitle,
  AppIcon? icon,
  Color? iconColor,
  Key? key,
  String? shortcut,
  bool startsGroup = false,
}) {
  return AppPopupMenuItem<T>(
    value: value,
    startsGroup: startsGroup,
    child: Row(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (icon != null) AppSvgIcon(icon: icon, size: AppSpacing.large, color: iconColor),
        if (icon != null) const SizedBox(width: AppSpacing.small),
        Flexible(
          fit: shortcut == null ? FlexFit.loose : FlexFit.tight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppText(text),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: AppSpacing.thin),
                AppText(
                  subtitle,
                  variant: AppTextVariant.subtitle,
                ),
              ],
            ],
          ),
        ),
        if (shortcut != null) ...<Widget>[
          const SizedBox(width: AppSpacing.large),
          AppText(shortcut, variant: AppTextVariant.subtitle),
        ],
      ],
    ),
  );
}

/// Returns the global point just below [context]'s render box: its
/// bottom-left corner, or its bottom-centre when [centered] is true.
///
/// Returns `null` when [context] is not laid out as a [RenderBox].
Offset? menuAnchorBelow(BuildContext context, {bool centered = false}) {
  final RenderObject? renderObject = context.findRenderObject();
  if (renderObject is! RenderBox) {
    return null;
  }
  return renderObject.localToGlobal(
    Offset(centered ? renderObject.size.width / AppMath.pair : 0, renderObject.size.height),
  );
}

/// Shows a popup menu of [items] anchored just below [context]'s widget
/// (see [menuAnchorBelow]), or just above it when the menu does not fit below
/// and there is more room above. Resolves to `null` when dismissed or when the
/// widget is not laid out.
Future<T?> showAppMenuBelow<T>({
  required BuildContext context,
  required List<AppPopupMenuItem<T>> items,
  bool centered = false,
}) async {
  final Offset? anchor = menuAnchorBelow(context, centered: centered);
  if (anchor == null) {
    return null;
  }
  return showAppMenu<T>(
    context: context,
    position: RelativeRect.fromLTRB(anchor.dx, anchor.dy, anchor.dx, anchor.dy),
    items: items,
    bottomWhenAbove: anchor.dy - context.size!.height,
  );
}

/// Shows a popup menu at the given position, replacing Material [showMenu].
///
/// With [bottomWhenAbove], a menu too tall for the room below [position] opens
/// upwards from there instead when that side has more room.
Future<T?> showAppMenu<T>({
  required BuildContext context,
  required RelativeRect position,
  required List<AppPopupMenuItem<T>> items,
  double? bottomWhenAbove,
}) async {
  final OverlayState overlayState = Overlay.of(context);
  final RenderObject? overlayRenderObject = overlayState.context.findRenderObject();
  if (overlayRenderObject is! RenderBox) {
    return null;
  }
  final RenderBox overlay = overlayRenderObject;
  final Size overlaySize = overlay.size;

  return showAppOverlay<T>(
    context: context,
    barrierColor: AppColors.transparent,
    builder: (BuildContext dialogContext) {
      return Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.pop(dialogContext),
              behavior: HitTestBehavior.opaque,
            ),
          ),
          Positioned.fill(
            child: CustomSingleChildLayout(
              delegate: _PopupMenuLayoutDelegate(
                Offset(
                  position.left,
                  position.top.clamp(0, math.max(0, overlaySize.height - AppLayout.popupMenuItemHeight)),
                ),
                bottomWhenAbove: bottomWhenAbove,
                topInset: MediaQuery.paddingOf(dialogContext).top,
              ),
              child: IntrinsicWidth(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: AppLayout.popupMenuMinWidth),
                  child: AppOverlaySurface(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final AppPopupMenuItem<T> item in items) ...<Widget>[
                            if (item.startsGroup)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: AppSpacing.small),
                                child: AppDivider(),
                              ),
                            AppOverlayMenuItem(
                              key: item.key,
                              onTap: () => Navigator.pop(dialogContext, item.value),
                              child: item.child,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// Lays a popup menu out at [anchor], moved left as far as its real width needs
/// to stay on screen, and no taller than the space below, or than the space
/// above when it opens upwards.
class _PopupMenuLayoutDelegate extends SingleChildLayoutDelegate {
  const _PopupMenuLayoutDelegate(this.anchor, {required this.bottomWhenAbove, required this.topInset});

  /// Where the menu's top-left corner goes when it fits.
  final Offset anchor;

  /// Where the menu's bottom edge goes when it opens upwards; null when it
  /// always opens downwards.
  final double? bottomWhenAbove;

  /// The part of the top of the screen an upwards menu keeps clear of.
  final double topInset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints(
      maxWidth: constraints.maxWidth,
      maxHeight: math.max(_roomBelow(constraints.maxHeight), _roomAbove),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    // Taller than the room below, it was given the room above.
    final bool opensUpwards = childSize.height > _roomBelow(size.height);
    return Offset(
      anchor.dx.clamp(0, math.max(0, size.width - childSize.width)),
      opensUpwards ? bottomWhenAbove! - childSize.height : anchor.dy,
    );
  }

  @override
  bool shouldRelayout(_PopupMenuLayoutDelegate oldDelegate) =>
      oldDelegate.anchor != anchor ||
      oldDelegate.bottomWhenAbove != bottomWhenAbove ||
      oldDelegate.topInset != topInset;

  double get _roomAbove => math.max(0, (bottomWhenAbove ?? 0) - topInset);

  double _roomBelow(double height) => math.max(0, height - anchor.dy);
}

/// A button that opens a popup menu, replacing Material [PopupMenuButton].
class AppPopupMenuButton<T> extends StatelessWidget {
  const AppPopupMenuButton({
    super.key,
    required this.itemBuilder,
    required this.onSelected,
    required this.child,
    this.tooltip,
  });
  final Widget child;
  final List<AppPopupMenuItem<T>> Function(BuildContext context) itemBuilder;
  final void Function(T value) onSelected;
  final String? tooltip;
  @override
  Widget build(BuildContext context) {
    return AppButton(
      tooltip: tooltip,
      onPressed: () async {
        final T? value = await showAppMenuBelow<T>(
          context: context,
          items: itemBuilder(context),
        );
        if (!context.mounted) {
          return;
        }
        if (value != null) {
          onSelected(value);
        }
      },
      child: child,
    );
  }
}
