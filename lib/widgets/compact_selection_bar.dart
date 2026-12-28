import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/shell_selection_sub_toolbar.dart';

/// The selection options on a narrow editor: a bar of their own along the
/// bottom of the canvas, since the toolbar has room for only one of them.
///
/// It shows while the selection options would, and scrolls sideways when they
/// do not all fit.
class CompactSelectionBar extends StatelessWidget {
  /// Creates the bar for [appProvider]'s selection.
  const CompactSelectionBar({
    super.key,
    required this.appProvider,
    required this.shellProvider,
  });

  /// The application state holding the selection.
  final AppProvider appProvider;

  /// The shell state that sizes the buttons.
  final ShellProvider shellProvider;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[appProvider.toolbarActionsListenable, shellProvider]),
      builder: (BuildContext context, Widget? _) {
        if (!shouldShowSelectionSubToolbar(appProvider)) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.medium),
          child: Center(
            key: Keys.compactSelectionBar,
            heightFactor: AppMath.one.toDouble(),
            child: buildSelectionSubToolbar(
              context: context,
              shellProvider: shellProvider,
              appProvider: appProvider,
              interactionProfile: shellProvider.interactionLayoutProfile,
              horizontallyScrollable: true,
            ),
          ),
        );
      },
    );
  }
}
