import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/compact_panel_sheet.dart';
import 'package:fpaint/widgets/compact_panel_tabs.dart';
import 'package:fpaint/widgets/compact_selection_bar.dart';
import 'package:fpaint/widgets/compact_tool_strip.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:fpaint/widgets/side_panel.dart';

/// The compact layout: the canvas fills the editor, with the layers, tool and
/// color floating over it.
///
/// The side panel opens over the canvas: from the bottom, within reach of a
/// thumb, when the editor is narrow (a phone upright), and from the left when
/// it is short instead (a phone on its side). Every control keeps clear of the
/// notch and the home indicator; the canvas runs under them.
class CompactLayout extends StatelessWidget {
  /// Creates the layout over [shellProvider]'s panel state.
  const CompactLayout({
    super.key,
    required this.shellProvider,
    required this.preferences,
  });

  /// The persisted preferences the panel reads.
  final AppPreferences preferences;

  /// The shell state that opens and closes the panel.
  final ShellProvider shellProvider;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool narrow = isNarrow(constraints.maxWidth);
        return Stack(
          children: <Widget>[
            const MainView(),
            if (!shellProvider.showMenu) _buildCanvasControls(context, showsSelectionBar: narrow),
            if (shellProvider.showMenu)
              if (narrow) _buildSheet() else _buildSideOverlay(context, constraints),
          ],
        );
      },
    );
  }

  /// Whether an editor [width] wide is too narrow for the selection options to
  /// share the toolbar, or for a panel beside a useful strip of canvas.
  static bool isNarrow(double width) => width < AppLayout.compactWidthBreakpoint;

  /// The controls along the bottom of the canvas, out of the way while a
  /// transform has its own.
  Widget _buildCanvasControls(BuildContext context, {required bool showsSelectionBar}) {
    final AppProvider appProvider = AppProvider.of(context);

    return Positioned(
      left: AppMath.zero.toDouble(),
      right: AppMath.zero.toDouble(),
      bottom: AppMath.zero.toDouble(),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(AppSpacing.medium),
        child: ListenableBuilder(
          listenable: appProvider.mainViewCompositeListenable,
          builder: (BuildContext _, Widget? controls) =>
              appProvider.hasActiveTransformOverlay ? const SizedBox.shrink() : controls!,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              CompactToolStrip(
                appProvider: appProvider,
                shellProvider: shellProvider,
              ),
              if (showsSelectionBar)
                CompactSelectionBar(
                  appProvider: appProvider,
                  shellProvider: shellProvider,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The panel as a sheet, over an undimmed canvas so the artwork keeps showing
  /// what an option changes.
  Widget _buildSheet() {
    return Positioned.fill(
      child: Stack(
        children: <Widget>[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _closePanel,
          ),
          CompactPanelSheet(
            header: CompactPanelTabs(shellProvider: shellProvider),
            onDismiss: _closePanel,
            child: _buildSidePanel(),
          ),
        ],
      ),
    );
  }

  /// The panel at the left edge, under the menu button that opens it.
  Widget _buildSideOverlay(BuildContext context, BoxConstraints constraints) {
    final double panelWidth = math.min(
      constraints.maxWidth * AppLayout.compactPanelWidthFactor,
      AppLayout.compactPanelMaxWidth,
    );

    return Positioned.fill(
      child: GestureDetector(
        onTap: _closePanel,
        child: Container(
          color: AppColors.black.withAlpha(AppLayout.overlayAlpha),
          alignment: Alignment.centerLeft,
          child: SizedBox(
            key: Keys.compactPanelOverlay,
            // The part under the notch is extra, not taken from the panel.
            width: panelWidth + MediaQuery.paddingOf(context).left,
            // Taps inside the panel stay in the panel.
            child: GestureDetector(
              onTap: () {},
              child: ColoredBox(
                color: AppColors.shellChromeBackground,
                child: SafeArea(
                  top: false,
                  right: false,
                  child: Column(
                    children: <Widget>[
                      CompactPanelTabs(shellProvider: shellProvider),
                      Expanded(child: _buildSidePanel()),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidePanel() {
    return SidePanel(
      minimal: false, // The overlay always shows the full panel.
      preferences: preferences,
      section: shellProvider.compactPanelSection,
    );
  }

  void _closePanel() {
    shellProvider.showMenu = false;
  }
}
