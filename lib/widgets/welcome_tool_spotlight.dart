import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/welcome/welcome_controller.dart';

/// Rings a tool's button while the welcome painting uses that tool, so a new
/// user sees where it lives. The user's own selected tool does not change.
class WelcomeToolSpotlight extends StatelessWidget {
  /// Creates a [WelcomeToolSpotlight] around the button of [tool].
  const WelcomeToolSpotlight({super.key, required this.tool, required this.child});

  final Widget child;
  final ToolKind? tool;

  @override
  Widget build(BuildContext context) {
    final WelcomeController? controller = InheritedControllerScope.maybeOf<WelcomeController>(context, listen: false);
    if (controller == null) {
      return child;
    }
    return ValueListenableBuilder<ToolKind?>(
      valueListenable: controller.activeTool,
      builder: (BuildContext _, ToolKind? activeTool, Widget? button) {
        final bool isLit = activeTool != null && activeTool == tool;
        return AnimatedContainer(
          key: isLit ? Keys.welcomeToolSpotlight : null,
          duration: AppDefaults.toolPanelRevealAnimationDuration,
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(
              color: isLit ? AppColors.orange : AppColors.transparent,
              width: AppStroke.regular,
            ),
          ),
          child: button,
        );
      },
      child: child,
    );
  }
}
