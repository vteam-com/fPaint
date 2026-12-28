import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/brush_size_edge_slider.dart';

/// Places the [BrushSizeEdgeSlider] on the canvas edge set in
/// [AppPreferences.brushSizeSliderEdge], and only while the side panel's own
/// Brush Size slider is off screen ([ShellProvider.isFullSidePanelVisible]),
/// so one size control is in view at a time.
///
/// Add it straight to the canvas [Stack]: when shown it builds a [Positioned].
class BrushSizeEdgeSliderOverlay extends StatelessWidget {
  /// Creates a [BrushSizeEdgeSliderOverlay] for [appProvider]'s brush size,
  /// following [shellProvider]'s panel state and control size.
  const BrushSizeEdgeSliderOverlay({
    super.key,
    required this.appProvider,
    required this.shellProvider,
  });

  /// The provider whose brush size the slider drives, and whose preferences
  /// pick its edge.
  final AppProvider appProvider;

  /// The shell whose side panel state decides whether the slider shows.
  final ShellProvider shellProvider;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[shellProvider, appProvider.preferences]),
      builder: (BuildContext _, Widget? _) {
        if (shellProvider.isFullSidePanelVisible) {
          return const SizedBox.shrink();
        }
        final CanvasEdge edge = appProvider.preferences.brushSizeSliderEdge;
        final bool onLeft = edge == CanvasEdge.left;
        // Clear of the notch when a phone is on its side.
        final EdgeInsets safeArea = MediaQuery.paddingOf(context);

        return Positioned(
          left: onLeft ? safeArea.left + AppSpacing.medium : null,
          right: onLeft ? null : safeArea.right + AppSpacing.medium,
          top: AppMath.zero.toDouble(),
          bottom: AppMath.zero.toDouble(),
          child: BrushSizeEdgeSlider(
            appProvider: appProvider,
            interactionProfile: shellProvider.interactionLayoutProfile,
            edge: edge,
          ),
        );
      },
    );
  }
}
