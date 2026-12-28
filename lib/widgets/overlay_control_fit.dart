import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';

/// Where a row of on-canvas overlay controls goes, and how large its buttons
/// are.
///
/// The row is centered on the object it edits at the interaction profile's own
/// size. Given an area to stay in, as on a phone, it is also kept on screen,
/// with smaller gaps and buttons when it would not fit across.
class OverlayControlFit {
  const OverlayControlFit._({
    required this.buttonSize,
    required this.spacing,
    required this.left,
  });

  /// Fits groups of [groupButtonCounts] buttons, centered on [centerX], inside
  /// [area]; a null [area] leaves the row where and as large as it is.
  factory OverlayControlFit.resolve({
    required InteractionLayoutProfile profile,
    required List<int> groupButtonCounts,
    required double centerX,
    required Rect? area,
  }) {
    double widthFor(double buttonSize, double spacing) => overlayControlRowWidth(
      buttonSize: buttonSize,
      spacing: spacing,
      groupButtonCounts: groupButtonCounts,
    );

    double buttonSize = profile.buttonSize;
    double spacing = profile.buttonSpacing;
    double width = widthFor(buttonSize, spacing);
    if (area == null) {
      return OverlayControlFit._(
        buttonSize: buttonSize,
        spacing: spacing,
        left: centerX - width / AppMath.pair,
      );
    }

    if (width > area.width) {
      spacing = math.min(spacing, AppSpacing.small);
      final int buttonCount = groupButtonCounts.fold(AppMath.zero, (int sum, int count) => sum + count);
      final double sizeThatFits = (area.width - widthFor(AppMath.zero.toDouble(), spacing)) / buttonCount;
      buttonSize = sizeThatFits.clamp(
        math.min(AppInteraction.imagePlacementButtonSize, buttonSize),
        buttonSize,
      );
      width = widthFor(buttonSize, spacing);
    }

    return OverlayControlFit._(
      buttonSize: buttonSize,
      spacing: spacing,
      left: (centerX - width / AppMath.pair).clamp(area.left, math.max(area.left, area.right - width)),
    );
  }

  /// The side of each round button.
  final double buttonSize;

  /// The left edge of the row.
  final double left;

  /// The gap between buttons, and between groups.
  final double spacing;
}
