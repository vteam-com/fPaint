import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_text.dart';

/// A toggle switch replacing Material [Switch].
///
/// It answers in the whole height of the active control size's target, unless
/// [isDense].
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.isDense = false,
  });

  /// Whether to take no more room than the switch itself.
  final bool isDense;
  final ValueChanged<bool> onChanged;
  final bool value;
  @override
  Widget build(BuildContext context) {
    final Widget track = _buildTrack();

    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: isDense
              ? track
              : ConstrainedBox(
                  constraints: BoxConstraints(minHeight: InteractionDensity.of(context).iconButtonSize),
                  child: Center(widthFactor: 1, heightFactor: 1, child: track),
                ),
        ),
      ),
    );
  }

  /// The switch itself, its thumb on the right while it is on.
  Widget _buildTrack() {
    return SizedBox(
      width: AppLayout.switchTrackWidth,
      height: AppLayout.switchTrackHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: value ? AppColors.primary : AppColors.controlTrack,
          borderRadius: BorderRadius.circular(AppLayout.switchTrackHeight / AppMath.pair),
        ),
        child: Align(
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: const Padding(
            padding: EdgeInsets.all(AppLayout.switchThumbInset),
            child: SizedBox(
              width: AppLayout.switchThumbSize,
              height: AppLayout.switchThumbSize,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A settings row: [label] on the left and an [AppSwitch] (keyed [key]) on the
/// right, as the picker sheets show their on/off options.
Widget buildLabeledSwitch({
  required Key key,
  required String label,
  required bool value,
  required ValueChanged<bool> onChanged,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      Flexible(child: AppText(label)),
      AppSwitch(key: key, value: value, onChanged: onChanged),
    ],
  );
}
