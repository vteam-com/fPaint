import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';

/// How the icon buttons of a toolbar sit on their shared surface.
///
/// A finger-sized button is wider than its icon and the space around it, so it
/// already brings most of the room a surface leaves between and around its
/// buttons. Taking that room off keeps every toolbar as tight as with a mouse,
/// and all of them equally high.
extension ToolbarButtonMetrics on InteractionLayoutProfile {
  /// The side of a toolbar's icon button.
  double get toolbarButtonSize => math.max(_toolbarIconExtent, iconButtonSize);

  /// The narrowest a toolbar's icon button gets where a row has to fit.
  double get toolbarButtonMinWidth => _toolbarIconExtent;

  /// The room a surface leaves around its icon buttons.
  double get toolbarSurfacePadding =>
      math.max(AppMath.zero.toDouble(), overlayControlSurfacePadding - _toolbarOverhang / AppMath.pair);

  /// The height of a surface around one row of icon buttons.
  double get toolbarSurfaceHeight => toolbarButtonSize + toolbarSurfacePadding * AppMath.pair;

  /// The gap between two icon buttons that would sit [spacing] apart if they
  /// were no larger than their icons ask for.
  double toolbarSpacing(double spacing) => math.max(AppMath.zero.toDouble(), spacing - _toolbarOverhang);

  double get _toolbarIconExtent => iconSize + AppSpacing.small * AppMath.pair;

  double get _toolbarOverhang => toolbarButtonSize - _toolbarIconExtent;
}

/// Builds a standard icon action button for shell and selection toolbars,
/// [width] wide where a row has to fit and square otherwise.
Widget buildToolbarIconButton({
  Key? key,
  String? tooltip,
  required AppIcon icon,
  required InteractionLayoutProfile interactionProfile,
  bool enabled = true,
  bool isSelected = false,
  Color? color,
  bool useSourceColors = false,
  double? width,
  required VoidCallback onPressed,
}) {
  return AppButtonIcon(
    key: key,
    tooltip: tooltip,
    icon: icon,
    isSelected: isSelected,
    color: color,
    size: interactionProfile.iconSize,
    constraints: BoxConstraints.tightFor(
      width: width ?? interactionProfile.toolbarButtonSize,
      height: interactionProfile.toolbarButtonSize,
    ),
    enabled: enabled,
    useSourceColors: useSourceColors,
    onPressed: onPressed,
  );
}

/// Wraps a row of toolbar icon buttons in the shared surface, sized for
/// [interactionProfile].
Widget buildToolbarSurface({
  required InteractionLayoutProfile interactionProfile,
  required Widget child,
}) {
  return buildOverlayControlSurface(
    padding: EdgeInsets.all(interactionProfile.toolbarSurfacePadding),
    child: child,
  );
}
