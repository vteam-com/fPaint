import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// The rounded panel surface behind one row of tool options.
class ToolOptionContainer extends StatelessWidget {
  /// Creates the [Container].
  const ToolOptionContainer({super.key, required this.child, required this.padding});

  /// Passed to [Container]'s `child`.
  final Widget? child;

  /// Passed to [Container]'s `padding`.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.panelBackground,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      padding: padding,
      child: child,
    );
  }
}
