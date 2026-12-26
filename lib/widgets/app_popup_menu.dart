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
/// (see [menuAnchorBelow]). Resolves to `null` when dismissed or when the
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
  );
}

/// Shows a popup menu at the given position, replacing Material [showMenu].
Future<T?> showAppMenu<T>({
  required BuildContext context,
  required RelativeRect position,
  required List<AppPopupMenuItem<T>> items,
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
/// to stay on screen, and no taller than the space below.
class _PopupMenuLayoutDelegate extends SingleChildLayoutDelegate {
  const _PopupMenuLayoutDelegate(this.anchor);

  /// Where the menu's top-left corner goes when it fits.
  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints(
      maxWidth: constraints.maxWidth,
      maxHeight: math.max(0, constraints.maxHeight - anchor.dy),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    return Offset(anchor.dx.clamp(0, math.max(0, size.width - childSize.width)), anchor.dy);
  }

  @override
  bool shouldRelayout(_PopupMenuLayoutDelegate oldDelegate) => oldDelegate.anchor != anchor;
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
