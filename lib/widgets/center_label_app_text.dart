import 'package:flutter/widgets.dart';
import 'package:fpaint/widgets/material_free.dart';

/// The [AppText] the project builds alike in several places.
class CenterLabelAppText extends StatelessWidget {
  /// Creates the [AppText].
  const CenterLabelAppText(this.data, {super.key, this.color});

  /// Passed to [AppText]'s `color`.
  final Color? color;

  /// Passed to [AppText]'s `data`.
  final String data;
  @override
  Widget build(BuildContext context) {
    return AppText(data, variant: AppTextVariant.label, textAlign: TextAlign.center, color: color);
  }
}
