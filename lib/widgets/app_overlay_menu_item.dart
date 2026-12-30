import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/row_container.dart';

/// Shared tappable menu item styling for dropdowns and popup menus.
class AppOverlayMenuItem extends StatelessWidget {
  const AppOverlayMenuItem({
    super.key,
    required this.child,
    required this.onTap,
  });

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final InteractionLayoutProfile profile = InteractionDensity.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: RowContainer(
          constraints: BoxConstraints(minHeight: profile.iconButtonSize),
          child: DefaultTextStyle(
            style: AppTextStyle.body.copyWith(fontSize: profile.fontSize),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
