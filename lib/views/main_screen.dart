import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/files/import_files.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/views/shell_top_bar.dart';
import 'package:fpaint/widgets/compact_tool_strip.dart';
import 'package:fpaint/widgets/file_drop_target.dart';
import 'package:fpaint/widgets/input_contact_listener.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/side_panel.dart';
import 'package:multi_split_view/multi_split_view.dart';

/// The editor's screen: the top toolbar, the side panel and the canvas.
///
/// It lays itself out for the room it is given, not for the device: its own
/// size picks the [WindowSizeClass] (see UX.md), so it adapts to rotation,
/// window resizing, and the pane a host app embeds it in.
class MainScreen extends StatelessWidget {
  /// Creates a [MainScreen] widget.
  const MainScreen({super.key});

  /// The minimum size of the side panel.
  final double minSidePanelSize = AppLayout.sidePanelCollapsed;
  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    final AppPreferences appPreferences = AppPreferences.of(context, listen: true);
    final AppProvider appProvider = AppProvider.of(context);

    if (appPreferences.isLoaded == false) {
      return const AppScaffold(
        backgroundColor: AppColors.shellChromeBackground,
        body: Center(
          child: SizedBox(
            width: AppLayout.loaderRadius,
            height: AppLayout.loaderRadius,
            child: AppProgressIndicator(),
          ),
        ),
      );
    }

    final ShellProvider shellProvider = ShellProvider.of(context);

    return InputContactListener(
      shellProvider: shellProvider,
      preferences: appPreferences,
      child: FileDropTarget(
        onFileDropped: (String path) => onFileDropped(context: context, path: path),
        // The editor's own box, not the screen: inside a host app the editor
        // may have only part of the window. Measured above everything that
        // reads the size class, so the toolbar and panels build with it.
        child: LayoutBuilder(
          builder: (BuildContext _, BoxConstraints constraints) {
            shellProvider.syncWindowSizeClass(WindowSizeClass.fromSize(constraints.biggest));
            return _buildScaffold(shellProvider, appProvider, appPreferences);
          },
        ),
      ),
    );
  }

  /// Builds the compact layout: the canvas fills the editor, with the current
  /// tool and color floating over it, and the full side panel opens over the
  /// canvas from the left, under the menu button that opens it.
  Widget _buildCompactLayout(
    ShellProvider shellProvider,
    AppPreferences appPreferences,
  ) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final AppProvider appProvider = AppProvider.of(context);
        final double panelWidth = math.min(
          constraints.maxWidth * AppLayout.compactPanelWidthFactor,
          AppLayout.compactPanelMaxWidth,
        );

        return Stack(
          children: <Widget>[
            const MainView(),
            if (!shellProvider.showMenu)
              Positioned(
                right: AppSpacing.large,
                bottom: AppSpacing.large,
                child: ListenableBuilder(
                  listenable: appProvider.mainViewCompositeListenable,
                  builder: (BuildContext _, Widget? strip) =>
                      appProvider.hasActiveTransformOverlay ? const SizedBox.shrink() : strip!,
                  child: CompactToolStrip(
                    appProvider: appProvider,
                    shellProvider: shellProvider,
                  ),
                ),
              ),
            if (shellProvider.showMenu)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () {
                    shellProvider.showMenu = false;
                  },
                  child: Container(
                    color: AppColors.black.withAlpha(AppLayout.overlayAlpha),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        key: Keys.compactPanelOverlay,
                        width: panelWidth,
                        // Taps inside the panel stay in the panel.
                        child: GestureDetector(
                          onTap: () {},
                          child: SidePanel(
                            minimal: false, // The overlay always shows the full panel.
                            preferences: appPreferences,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Builds the main content of the application based on the current shell mode.
  ///
  /// If the shell mode is hidden, the main view is returned. Otherwise, a multi-split view
  /// is returned, which contains the side panel and main view.
  Widget _buildMainContent(
    ShellProvider shellProvider,
    AppPreferences appPreferences,
  ) {
    if (shellProvider.shellMode == ShellMode.hidden) {
      return const MainView();
    }

    if (shellProvider.windowSizeClass == WindowSizeClass.compact) {
      return _buildCompactLayout(shellProvider, appPreferences);
    }
    return _buildSplitLayout(shellProvider, appPreferences);
  }

  /// Builds the toolbar above the canvas area laid out for the size class.
  Widget _buildScaffold(
    ShellProvider shellProvider,
    AppProvider appProvider,
    AppPreferences appPreferences,
  ) {
    return AppScaffold(
      backgroundColor: AppColors.shellChromeBackground,
      body: Column(
        children: <Widget>[
          ListenableBuilder(
            listenable: shellProvider,
            builder: (BuildContext _, Widget? _) {
              return ShellTopBar(
                shellProvider: shellProvider,
                appProvider: appProvider,
              );
            },
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: shellProvider.mainScreenLayoutListenable,
              builder: (BuildContext _, Widget? _) {
                final ShellMode shellMode = shellProvider.shellMode;

                return shellMode == ShellMode.hidden
                    ? _buildMainContent(
                        shellProvider,
                        appPreferences,
                      )
                    : MultiSplitViewTheme(
                        data: MultiSplitViewThemeData(
                          dividerPainter: DividerPainters.grooved1(
                            animationEnabled: true,
                            backgroundColor: AppColors.shellChromeBackground,
                            highlightedBackgroundColor: AppColors.shellChromeDividerHighlight,
                            color: AppColors.shellChromeDivider,
                            thickness: AppStroke.divider,
                            highlightedThickness: AppStroke.dividerHighlighted,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        child: _buildMainContent(
                          shellProvider,
                          appPreferences,
                        ),
                      );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the medium and expanded layouts: the side panel beside the canvas.
  ///
  /// Its expanded or collapsed state is remembered per size class, so a medium
  /// editor starts with the narrow rail and an expanded one with the panel.
  Widget _buildSplitLayout(
    ShellProvider shellProvider,
    AppPreferences appPreferences,
  ) {
    return MultiSplitView(
      key: Key('key_side_panel_size_${shellProvider.isSidePanelExpanded}'),
      axis: Axis.horizontal,
      onDividerDoubleTap: (int _) {
        shellProvider.isSidePanelExpanded = !shellProvider.isSidePanelExpanded;
      },
      initialAreas: <Area>[
        Area(
          size: shellProvider.isSidePanelExpanded ? AppLayout.sidePanelExpanded : minSidePanelSize,
          min: shellProvider.isSidePanelExpanded ? AppLayout.sidePanelExpandedMin : minSidePanelSize,
          max: shellProvider.isSidePanelExpanded ? AppLayout.sidePanelExpandedMax : minSidePanelSize,
          builder: (BuildContext _, Area _) => SidePanel(
            minimal: !shellProvider.isSidePanelExpanded,
            preferences: appPreferences,
          ),
        ),
        Area(
          builder: (BuildContext _, Area _) => const MainView(),
        ),
      ],
    );
  }
}
