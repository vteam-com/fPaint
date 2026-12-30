import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Shared title header used by side-panel sections.
class SidePanelHeader extends StatelessWidget {
  const SidePanelHeader({
    required this.title,
    super.key,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.medium,
      AppSpacing.small,
      AppSpacing.medium,
      AppSpacing.small,
    ),
    this.trailing,
    this.isStacked = false,
  });

  /// Whether [trailing] goes under the title, where a narrow panel would shrink
  /// it beside the title.
  final bool isStacked;

  final EdgeInsetsGeometry padding;
  final String title;

  /// Optional actions pinned to the end of the header row.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Widget headerTitle = Opacity(
      opacity: AppVisual.half,
      child: AppText(title, variant: AppTextVariant.title),
    );

    final Widget? trailingAction = trailing;

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (BuildContext _, BoxConstraints constraints) {
          if (!constraints.hasBoundedWidth) {
            return Align(
              alignment: AlignmentDirectional.centerStart,
              child: headerTitle,
            );
          }

          final Widget fittedTitle = FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: headerTitle,
          );
          // The title gives way so the actions keep their full hit target as
          // the panel narrows. They shrink only when they alone are too wide,
          // as while the panel is opening, rather than overflow the row.
          final Widget? fittedAction = trailingAction == null
              ? null
              : ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                  child: FittedBox(fit: BoxFit.scaleDown, child: trailingAction),
                );
          return SizedBox(
            width: constraints.maxWidth,
            child: isStacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      fittedTitle,
                      ?fittedAction,
                    ],
                  )
                : Row(
                    children: <Widget>[
                      Expanded(child: fittedTitle),
                      ?fittedAction,
                    ],
                  ),
          );
        },
      ),
    );
  }
}
