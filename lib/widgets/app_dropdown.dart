// ignore: fcheck_one_class_per_file
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/app_popup_menu.dart';

/// A dropdown button replacement for Material [DropdownButton].
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T?> onChanged;
  final T? value;
  @override
  Widget build(BuildContext context) {
    final AppDropdownItem<T>? selected = items.cast<AppDropdownItem<T>?>().firstWhere(
      (AppDropdownItem<T>? item) => item?.value == value,
      orElse: () => null,
    );

    final InteractionLayoutProfile profile = InteractionDensity.of(context);

    return GestureDetector(
      onTap: () async {
        // The shared popup menu keeps the list on screen (clamped to the
        // overlay, scrollable when tall) instead of overflowing near an edge.
        final T? result = await showAppMenuBelow<T?>(
          context: context,
          items: <AppPopupMenuItem<T?>>[
            for (final AppDropdownItem<T> item in items) AppPopupMenuItem<T?>(value: item.value, child: item.child),
          ],
        );
        if (result != null) {
          onChanged(result);
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: IntrinsicWidth(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.divider),
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Container(
              constraints: BoxConstraints(minHeight: profile.iconButtonSize),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.small,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DefaultTextStyle(
                    style: AppTextStyle.body.copyWith(fontSize: profile.fontSize),
                    child: selected?.child ?? const SizedBox.shrink(),
                  ),
                  const SizedBox(width: AppSpacing.small),
                  AppSvgIcon(icon: AppIcon.arrowDropDown, size: profile.iconSize),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An item in an [AppDropdown], replacing Material [DropdownMenuItem].
class AppDropdownItem<T> {
  const AppDropdownItem({
    required this.value,
    required this.child,
  });

  final T? value;
  final Widget child;
}
