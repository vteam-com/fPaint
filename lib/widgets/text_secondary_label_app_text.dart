import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/material_free.dart';

/// The [AppText] the project builds alike in several places.
class TextSecondaryLabelAppText extends StatelessWidget {
  /// Creates the [AppText].
  const TextSecondaryLabelAppText(this.data, {super.key});

  /// Passed to [AppText]'s `data`.
  final String data;

  @override
  Widget build(BuildContext context) {
    return AppText(data, variant: AppTextVariant.label, color: AppColors.textSecondary);
  }
}
