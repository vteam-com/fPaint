import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';
import 'package:fpaint/widgets/shell_selection_sub_toolbar.dart';

/// The selection options in a bar of their own along the bottom of the canvas,
/// where the toolbar has no room for them (see
/// [WindowSizeClass.hasSelectionBar]).
///
/// It shows while the selection options would, and scrolls sideways when they
/// do not all fit.
class SelectionBar extends StatelessWidget {
  /// Creates the bar for [appProvider]'s selection.
  const SelectionBar({
    super.key,
    required this.appProvider,
    required this.shellProvider,
    this.padding = EdgeInsets.zero,
  });

  /// The application state holding the selection.
  final AppProvider appProvider;

  /// The space around the bar while it shows.
  final EdgeInsets padding;

  /// The shell state that sizes the buttons.
  final ShellProvider shellProvider;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[appProvider.toolbarActionsListenable, shellProvider]),
      builder: (BuildContext context, Widget? _) {
        if (!appProvider.isSelecting) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: padding,
          child: Center(
            key: Keys.selectionBar,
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

  /// The height of the bar with buttons sized by [profile], for keeping what it
  /// would cover clear of it.
  static double heightFor(InteractionLayoutProfile profile) =>
      profile.iconSize + (AppSpacing.small + overlayControlSurfacePadding) * AppMath.pair;
}
