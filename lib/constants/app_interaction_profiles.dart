import 'dart:ui' show Size;

import 'package:fpaint/constants/app_font_size.dart';
import 'package:fpaint/constants/app_interaction.dart';
import 'package:fpaint/constants/app_layout.dart';
import 'package:fpaint/constants/control_size.dart';
import 'package:fpaint/constants/interaction_input_modality.dart';
import 'package:fpaint/constants/interaction_layout_profile.dart';

/// Shared interaction profiles: compact for a mouse, large for touch and pen.
class AppInteractionProfiles {
  /// Desktop density: compact icons and tight spacing like native desktop
  /// toolbars, since a mouse pointer needs no finger-sized targets.
  static const InteractionLayoutProfile mouse = InteractionLayoutProfile(
    buttonSize: AppInteraction.imagePlacementButtonSize,
    buttonSpacing: AppInteraction.denseButtonSpacing,
    dragHandleSize: AppInteraction.selectionHandleSize,
    edgeHandleSize: AppInteraction.transformEdgeHandleSize,
    imagePlacementHandleSize: AppInteraction.imagePlacementHandleSize,
    floatingButtonSize: AppLayout.toolbarButtonSize,
    iconSize: AppLayout.iconSizeDense,
    iconButtonSize: _mouseIconButtonSize,
    railButtonSize: _mouseRailButtonSize,
    fontSize: AppFontSize.control,
    captionFontSize: AppFontSize.small,
  );

  static const double _mouseIconButtonSize = 28.0;
  static const Size _mouseRailButtonSize = Size.square(22.0);

  static const double _touchButtonSize = 48.0;
  static const double _touchDragHandleSize = 28.0;
  static const double _touchImageHandleSize = 24.0;
  static const double _touchEdgeHandleSize = 18.0;
  static const double _touchFloatingButtonSize = 60.0;
  static const double _touchButtonSpacing = 12.0;
  static const double _touchIconSize = 24.0;

  /// The smallest target a finger hits reliably, per Apple's and Google's
  /// guidelines.
  static const double _touchIconButtonSize = 44.0;
  static const Size _touchRailButtonSize = Size(40.0, 30.0);

  /// Touch and pen density: finger-sized targets. A pen shares it, so lifting
  /// the pen to pinch-zoom with two fingers never resizes the controls.
  static const InteractionLayoutProfile touch = InteractionLayoutProfile(
    buttonSize: _touchButtonSize,
    buttonSpacing: _touchButtonSpacing,
    dragHandleSize: _touchDragHandleSize,
    edgeHandleSize: _touchEdgeHandleSize,
    imagePlacementHandleSize: _touchImageHandleSize,
    floatingButtonSize: _touchFloatingButtonSize,
    iconSize: _touchIconSize,
    iconButtonSize: _touchIconButtonSize,
    railButtonSize: _touchRailButtonSize,
    fontSize: AppFontSize.controlLarge,
    captionFontSize: AppFontSize.captionLarge,
  );

  /// Returns the interaction layout profile that matches [modality].
  static InteractionLayoutProfile forModality(InteractionInputModality modality) {
    switch (modality) {
      case InteractionInputModality.pen:
      case InteractionInputModality.touch:
        return touch;
      case InteractionInputModality.mouse:
        return mouse;
    }
  }

  /// Returns the profile for the [controlSize] setting: a fixed size, or the
  /// one that matches [modality] when the setting is automatic.
  static InteractionLayoutProfile resolve(ControlSize controlSize, InteractionInputModality modality) {
    switch (controlSize) {
      case ControlSize.automatic:
        return forModality(modality);
      case ControlSize.compact:
        return mouse;
      case ControlSize.large:
        return touch;
    }
  }
}
