import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:multi_split_view/multi_split_view.dart';

/// Gives the split views in [child] the shell's grooved, draggable divider.
class ShellSplitViewTheme extends StatelessWidget {
  /// Creates a [ShellSplitViewTheme] around [child].
  const ShellSplitViewTheme({super.key, required this.child});

  /// The subtree holding the split view.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiSplitViewTheme(
      data: MultiSplitViewThemeData(
        dividerPainter: DividerPainters.grooved1(
          animationEnabled: true,
          backgroundColor: AppColors.shellChromeBackground,
          highlightedBackgroundColor: AppColors.shellChromeDividerHighlight,
          color: AppColors.shellChromeDivider,
          thickness: AppStroke.divider,
          highlightedThickness: AppStroke.dividerHighlighted,
          strokeCap: StrokeCap.round,
        ),
      ),
      child: child,
    );
  }
}
