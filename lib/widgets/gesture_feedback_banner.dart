import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/gesture_feedback_controller.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';

/// The label of a [GestureFeedbackController], faded in and out as a feedback
/// bubble. Never takes pointer input, so it can sit over the canvas.
class GestureFeedbackBanner extends StatelessWidget {
  /// Creates a banner showing [controller]'s label.
  const GestureFeedbackBanner({super.key, required this.controller});

  /// The label source.
  final GestureFeedbackController controller;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder<String?>(
        valueListenable: controller,
        builder: (BuildContext _, String? label, Widget? _) {
          return AnimatedSwitcher(
            duration: AppDefaults.toolPanelRevealAnimationDuration,
            child: label == null
                ? const SizedBox.shrink()
                : KeyedSubtree(
                    key: ValueKey<String>(label),
                    child: buildOverlayFeedbackBubble(label: label),
                  ),
          );
        },
      ),
    );
  }
}
