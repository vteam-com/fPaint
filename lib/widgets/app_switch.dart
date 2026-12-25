import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/app_text.dart';

/// A toggle switch replacing Material [Switch].
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final ValueChanged<bool> onChanged;
  final bool value;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: SizedBox(
          width: AppLayout.switchTrackWidth,
          height: AppLayout.switchTrackHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: value ? AppColors.primary : AppColors.surfaceVariant,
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
