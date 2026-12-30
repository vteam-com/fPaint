// ignore: fcheck_one_class_per_file
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_buttons.dart';

/// One choice of an [AppSegmentedControl].
class AppSegment<T> {
  /// Creates the choice of [value], shown as [label].
  const AppSegment({required this.value, required this.label, this.key});

  /// The key of the segment's button.
  final Key? key;

  /// What the segment says.
  final String label;

  /// What the segment selects.
  final T value;
}

/// A choice between a few options that are always all in view, one of them
/// selected.
///
/// Not a switch: a switch turns one thing on or off, and leaves open which of
/// two options its "on" is.
class AppSegmentedControl<T> extends StatelessWidget {
  /// Creates the control over [segments], with [selected] highlighted.
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelected,
  });

  /// Called with the value of the segment pressed, the selected one included.
  final ValueChanged<T> onSelected;

  /// The options, from left to right.
  final List<AppSegment<T>> segments;

  /// The value of the highlighted segment.
  final T selected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Row(
        children: <Widget>[
          for (final AppSegment<T> segment in segments) Expanded(child: _buildSegment(context, segment)),
        ],
      ),
    );
  }

  /// One option, filled while it is the selected one.
  Widget _buildSegment(BuildContext context, AppSegment<T> segment) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);
    final bool isSelected = segment.value == selected;

    return Semantics(
      selected: isSelected,
      child: AppButton(
        key: segment.key,
        hoverScale: AppVisual.full,
        padding: const EdgeInsets.all(AppSpacing.thin),
        onPressed: () => onSelected(segment.value),
        child: Container(
          height: profile.iconButtonSize - AppSpacing.thin * AppMath.pair,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.activeFill : null,
            borderRadius: BorderRadius.circular(AppRadius.medium - AppSpacing.thin),
          ),
          child: Text(
            segment.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.body.copyWith(
              fontSize: profile.fontSize,
              color: isSelected ? AppColors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// A preview of [AppSegmentedControl].
@Preview(name: 'AppSegmentedControl')
Widget appSegmentedControlPreview() => AppSegmentedControl<int>(
  segments: const <AppSegment<int>>[
    AppSegment<int>(value: 0, label: 'Tools'),
    AppSegment<int>(value: 1, label: 'Layers'),
  ],
  selected: 0,
  onSelected: (int _) {},
);
