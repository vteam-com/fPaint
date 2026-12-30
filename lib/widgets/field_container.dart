import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// The padded inside of a form field (a dropdown, a text field), so they all
/// inset their content alike.
class FieldContainer extends StatelessWidget {
  /// Creates the [Container].
  const FieldContainer({super.key, required this.child, required this.constraints});

  /// Passed to [Container]'s `child`.
  final Widget? child;

  /// Passed to [Container]'s `constraints`.
  final BoxConstraints? constraints;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.small,
      ),
      constraints: constraints,
      child: child,
    );
  }
}
