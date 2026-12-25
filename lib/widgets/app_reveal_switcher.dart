import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// The tool-panel reveal: an [AnimatedSwitcher] that grows and fades a new
/// [child] in while the old one collapses and fades out.
///
/// Swap the child (a different type or key) to animate; pass a
/// [SizedBox.shrink] to collapse the area entirely. [SizeTransition] clips
/// the growing child itself, so no extra clip is needed.
class AppRevealSwitcher extends StatelessWidget {
  /// Creates an [AppRevealSwitcher].
  const AppRevealSwitcher({super.key, required this.child});

  /// The widget currently revealed.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppDefaults.toolPanelRevealAnimationDuration,
      reverseDuration: AppDefaults.toolPanelRevealAnimationDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: _revealTransition,
      child: child,
    );
  }

  static Widget _revealTransition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: SizeTransition(
        sizeFactor: animation,
        child: child,
      ),
    );
  }
}
