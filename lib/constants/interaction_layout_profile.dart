import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:fpaint/constants/app_layout.dart';

/// Resolved sizing profile for interactive controls.
class InteractionLayoutProfile {
  const InteractionLayoutProfile({
    required this.buttonSize,
    required this.buttonSpacing,
    required this.dragHandleSize,
    required this.edgeHandleSize,
    required this.imagePlacementHandleSize,
    required this.floatingButtonSize,
    required this.iconSize,
    required this.iconButtonSize,
    required this.railButtonSize,
    required this.fontSize,
    required this.captionFontSize,
  });

  final double buttonSize;
  final double buttonSpacing;
  final double dragHandleSize;
  final double edgeHandleSize;
  final double imagePlacementHandleSize;
  final double floatingButtonSize;
  final double iconSize;

  /// The side of the square an icon button answers in, whatever its icon.
  final double iconButtonSize;

  /// The same in the narrow rail, where two of them share the width and every
  /// tool has to fit above its options.
  final Size railButtonSize;

  /// The text size of everything pressed or typed in: buttons, fields, menu
  /// items and list rows.
  final double fontSize;

  /// The text size of the smaller explanations below those.
  final double captionFontSize;

  /// How high a slider answers: its track and thumb with room around them, and
  /// no less than an icon button.
  double get sliderHeight => math.max(AppLayout.sliderHeight, iconButtonSize);
}
