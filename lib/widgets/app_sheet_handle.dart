import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';

/// The grab handle on top of every sheet, which says it can be dragged.
class AppSheetHandle extends StatelessWidget {
  /// Creates the handle, centered in the sheet's width.
  const AppSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.medium),
      child: Center(
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.textSecondary,
            borderRadius: BorderRadius.all(Radius.circular(AppLayout.compactSheetHandleHeight)),
          ),
          child: SizedBox(
            width: AppLayout.compactSheetHandleWidth,
            height: AppLayout.compactSheetHandleHeight,
          ),
        ),
      ),
    );
  }
}

/// A preview of [AppSheetHandle].
@Preview(name: 'AppSheetHandle')
Widget appSheetHandlePreview() => const AppSheetHandle();
