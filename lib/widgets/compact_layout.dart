import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/brush_size_edge_slider.dart';
import 'package:fpaint/widgets/compact_panel_sheet.dart';
import 'package:fpaint/widgets/compact_panel_tabs.dart';
import 'package:fpaint/widgets/compact_tool_strip.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:fpaint/widgets/selection_bar.dart';
import 'package:fpaint/widgets/side_panel.dart';

/// The compact layout: the canvas fills the editor from edge to edge, under the
/// notch and the home indicator too, with every control floating over it.
///
/// The side panel opens over the canvas: from the bottom, within reach of a
/// thumb, when the editor is narrow (a phone upright), and from the left when
/// it is short instead (a phone on its side). The controls keep clear
/// of the notch and the home indicator.
class CompactLayout extends StatelessWidget {
  /// Creates the layout over [shellProvider]'s panel state.
  const CompactLayout({
    super.key,
    required this.shellProvider,
    required this.preferences,
    required this.toolbar,
  });

  /// The persisted preferences the panel reads.
  final AppPreferences preferences;

  /// The shell state that opens and closes the panel.
  final ShellProvider shellProvider;

  /// The toolbar, which floats over the top of the canvas.
  final Widget toolbar;
  @override
  Widget build(BuildContext context) {
    final bool isShellVisible = shellProvider.shellMode != ShellMode.hidden;
    final bool isPanelOpen = isShellVisible && shellProvider.showMenu;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool narrow = WindowSizeClass.isNarrow(constraints.maxWidth);
        return Stack(
          children: <Widget>[
            const MainView(isFullBleed: true),
            if (!isPanelOpen) _buildCanvasControls(context, isNarrow: narrow, isShellVisible: isShellVisible),
            if (isPanelOpen) ...<Widget>[
              // The backdrop: any touch beside the panel closes it.
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: context.l10n.close,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _closePanel,
                    child: narrow ? null : ColoredBox(color: AppColors.black.withAlpha(AppLayout.overlayAlpha)),
                  ),
                ),
              ),
              _buildBelowToolbar(
                context,
                narrow ? _buildSheet() : _buildSidePanelOverlay(context, constraints),
              ),
            ],
            Positioned(
              left: AppMath.zero.toDouble(),
              right: AppMath.zero.toDouble(),
              top: AppMath.zero.toDouble(),
              child: toolbar,
            ),
          ],
        );
      },
    );
  }

  /// Places [panel] in the area under the toolbar, which stays usable; the top
  /// inset is spent there, so nothing inside adds it again.
  Widget _buildBelowToolbar(BuildContext context, Widget panel) {
    return Positioned.fill(
      top: MediaQuery.paddingOf(context).top + AppLayout.shellTopBarHeight,
      child: MediaQuery.removePadding(context: context, removeTop: true, child: panel),
    );
  }

  /// The controls along the bottom of the canvas, out of the way while a
  /// transform has its own.
  ///
  /// When [isNarrow], the brush size slider lies in the row beside the strip,
  /// where it covers no artwork, on the side the slider's edge setting names.
  /// The selection options lie under that row, or beside the strip when the
  /// editor is wide but short. A full surface canvas, without
  /// [isShellVisible], drops the strip.
  Widget _buildCanvasControls(BuildContext context, {required bool isNarrow, required bool isShellVisible}) {
    final AppProvider appProvider = AppProvider.of(context);

    return Positioned(
      left: AppMath.zero.toDouble(),
      right: AppMath.zero.toDouble(),
      bottom: AppMath.zero.toDouble(),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(AppSpacing.medium),
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[appProvider.mainViewCompositeListenable, preferences]),
          builder: (BuildContext _, Widget? _) {
            if (appProvider.hasActiveTransformOverlay) {
              return const SizedBox.shrink();
            }
            final CanvasEdge sliderEdge = isNarrow ? preferences.brushSizeSliderEdge : CanvasEdge.left;
            final List<Widget> row = <Widget>[
              Expanded(
                child: isNarrow && appProvider.canAdjustBrushSize
                    ? BrushSizeEdgeSlider(
                        appProvider: appProvider,
                        interactionProfile: shellProvider.interactionLayoutProfile,
                        edge: sliderEdge,
                        axis: Axis.horizontal,
                      )
                    : isNarrow
                    ? const SizedBox.shrink()
                    : SelectionBar(appProvider: appProvider, shellProvider: shellProvider),
              ),
              if (isShellVisible)
                CompactToolStrip(
                  appProvider: appProvider,
                  shellProvider: shellProvider,
                ),
            ];

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  spacing: AppSpacing.medium,
                  children: sliderEdge == CanvasEdge.left ? row : row.reversed.toList(),
                ),
                if (isNarrow)
                  SelectionBar(
                    appProvider: appProvider,
                    shellProvider: shellProvider,
                    padding: const EdgeInsets.only(top: AppSpacing.medium),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The panel as a sheet, over an undimmed canvas so the artwork keeps showing
  /// what an option changes.
  Widget _buildSheet() {
    return CompactPanelSheet(
      header: CompactPanelTabs(shellProvider: shellProvider),
      onDismiss: _closePanel,
      child: _buildSidePanel(),
    );
  }

  Widget _buildSidePanel() {
    return SidePanel(
      minimal: false, // The overlay always shows the full panel.
      preferences: preferences,
      section: shellProvider.compactPanelSection,
    );
  }

  /// The panel at the left edge, under the toolbar.
  Widget _buildSidePanelOverlay(BuildContext context, BoxConstraints constraints) {
    final double panelWidth = math.min(
      constraints.maxWidth * AppLayout.compactPanelWidthFactor,
      AppLayout.compactPanelMaxWidth,
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        key: Keys.compactPanelOverlay,
        // The part under the notch is extra, not taken from the panel.
        width: panelWidth + MediaQuery.paddingOf(context).left,
        // Taps inside the panel stay in the panel.
        child: GestureDetector(
          onTap: () {},
          child: ColoredBox(
            color: AppColors.surface,
            child: SafeArea(
              top: false,
              right: false,
              child: Column(
                children: <Widget>[
                  const SizedBox(height: AppSpacing.medium),
                  CompactPanelTabs(shellProvider: shellProvider),
                  Expanded(child: _buildSidePanel()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _closePanel() {
    shellProvider.showMenu = false;
  }
}
