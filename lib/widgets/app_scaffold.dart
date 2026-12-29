import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// A simple scaffold replacement using only widgets-layer APIs.
///
/// Provides a dark background and the default text style, replacing the Material
/// [Scaffold] widget. The text style is set here rather than taken from above:
/// a host app may have none, or its own.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.backgroundColor = AppColors.background,
  });

  /// Background color (defaults to [AppColors.background]).
  final Color backgroundColor;

  /// The primary content of the scaffold.
  final Widget body;
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: DefaultTextStyle(style: AppTextStyle.body, child: body),
    );
  }
}
