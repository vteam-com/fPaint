import 'dart:ui' show Color, TextAlign;

import 'package:flutter/widgets.dart' show StatelessWidget, BuildContext, Text, TextOverflow, TextStyle, Widget;
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/interaction_density.dart';

/// Semantic text-style variant for [AppText].
///
/// Each value maps to a corresponding [AppTextStyle] constant.
enum AppTextVariant {
  /// Page titles, dialog titles, section headings.
  title,

  /// Default body text.
  body,

  /// Emphasized body text.
  bodyBold,

  /// Tooltips, overlay coordinates.
  label,

  /// Subtitles, list-tile descriptions, blend-mode hints.
  subtitle,

  /// Interactive elements — buttons, selected items, links.
  button,
}

/// A [Text] wrapper that selects its [TextStyle] from [AppTextStyle] by
/// [variant], with an optional [color] override.
///
/// Using [AppText] instead of raw [Text] gives a single control point for
/// typography throughout the app and eliminates most `style.copyWith` calls.
class AppText extends StatelessWidget {
  /// Creates an [AppText].
  const AppText(
    this.data, {
    super.key,
    this.variant = AppTextVariant.body,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  /// Optional color override applied on top of the variant's base style.
  final Color? color;

  /// The text to display.
  final String data;

  /// Optional maximum number of lines before the text is truncated.
  final int? maxLines;

  /// How visual overflow should be handled when the text exceeds its bounds.
  final TextOverflow? overflow;

  /// Horizontal alignment of the text within its parent.
  final TextAlign? textAlign;

  /// The semantic style variant to apply.
  final AppTextVariant variant;

  @override
  Widget build(BuildContext context) {
    TextStyle style = switch (variant) {
      AppTextVariant.title => AppTextStyle.title,
      AppTextVariant.body => AppTextStyle.body,
      AppTextVariant.bodyBold => AppTextStyle.bodyBold,
      AppTextVariant.label => AppTextStyle.label,
      AppTextVariant.subtitle => AppTextStyle.subtitle.copyWith(
        fontSize: InteractionDensity.of(context).captionFontSize,
      ),
      AppTextVariant.button => AppTextStyle.button,
    };

    if (color != null) {
      style = style.copyWith(color: color);
    }

    return Text(data, style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);
  }
}
