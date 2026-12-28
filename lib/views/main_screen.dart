import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/views/shell_top_bar.dart';
import 'package:fpaint/widgets/compact_layout.dart';
import 'package:fpaint/widgets/file_drop_target.dart';
import 'package:fpaint/widgets/input_contact_listener.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/side_panel_split_view.dart';
import 'package:fpaint/workflows/import_files.dart';

/// The editor's screen: the top toolbar, the side panel and the canvas.
///
/// It lays itself out for the room it is given, not for the device: its own
/// size picks the [WindowSizeClass] (see UX.md), so it adapts to rotation,
/// window resizing, and the pane a host app embeds it in.
class MainScreen extends StatefulWidget {
  /// Creates a [MainScreen] widget.
  const MainScreen({super.key});

  /// The minimum size of the side panel.
  final double minSidePanelSize = AppLayout.sidePanelCollapsed;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  /// Whether the editor reaches the edges of a phone or tablet screen, which
  /// insets tell. Once seen it holds: Android reports none while the immersive
  /// mode hides its bars, and the layout must not change each time a swipe
  /// brings them back.
  bool _isFullBleed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The view padding, unlike the padding, stays while the keyboard is up.
    _isFullBleed = _isFullBleed || MediaQuery.viewPaddingOf(context) != EdgeInsets.zero;
  }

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
          builder: (BuildContext context, BoxConstraints constraints) {
            shellProvider.syncWindowSizeClass(WindowSizeClass.fromSize(constraints.biggest));
            return _buildScaffold(
              context,
              shellProvider,
              appProvider,
              appPreferences,
              width: constraints.maxWidth,
            );
          },
        ),
      ),
    );
  }

  /// Raises the insets [child] sees to clear the screen's rounded corners,
  /// which the reported ones leave out: a foldable has none at the top.
  Widget _buildClearOfCorners(BuildContext context, Widget child) {
    final MediaQueryData media = MediaQuery.of(context);
    const double clearance = AppLayout.screenCornerClearance;

    return MediaQuery(
      data: media.copyWith(
        padding: EdgeInsets.fromLTRB(
          math.max(media.padding.left, clearance),
          math.max(media.padding.top, clearance),
          math.max(media.padding.right, clearance),
          math.max(media.padding.bottom, clearance),
        ),
      ),
      child: child,
    );
  }

  /// The main content of the medium and expanded layouts for the current shell
  /// mode: the canvas alone when the shell is hidden, otherwise the side panel
  /// and the canvas, sharing [width]. When full bleed the canvas runs under
  /// everything else.
  Widget _buildMainContent(
    ShellProvider shellProvider,
    AppPreferences appPreferences, {
    required double width,
  }) {
    if (shellProvider.shellMode == ShellMode.hidden) {
      return MainView(isFullBleed: _isFullBleed);
    }
    return SidePanelSplitView(
      key: Key('key_side_panel_size_${shellProvider.isSidePanelExpanded}_$_isFullBleed'),
      shellProvider: shellProvider,
      preferences: appPreferences,
      isFullBleed: _isFullBleed,
      collapsedWidth: widget.minSidePanelSize,
      editorWidth: width,
    );
  }

  /// Builds the layout for the size class: the toolbar floating over a
  /// full-bleed canvas when compact or on a screen with insets, above the
  /// canvas area otherwise.
  Widget _buildScaffold(
    BuildContext context,
    ShellProvider shellProvider,
    AppProvider appProvider,
    AppPreferences appPreferences, {
    required double width,
  }) {
    final Widget toolbar = ListenableBuilder(
      listenable: shellProvider,
      builder: (BuildContext _, Widget? _) => ShellTopBar(
        shellProvider: shellProvider,
        appProvider: appProvider,
        isNarrow: WindowSizeClass.isNarrow(width),
        hasSelectionBar: shellProvider.windowSizeClass.hasSelectionBar,
        isFloating: _isFullBleed,
      ),
    );

    return AppScaffold(
      backgroundColor: AppColors.shellChromeBackground,
      body: ListenableBuilder(
        listenable: shellProvider.mainScreenLayoutListenable,
        builder: (BuildContext _, Widget? _) {
          if (shellProvider.windowSizeClass == WindowSizeClass.compact) {
            final CompactLayout layout = CompactLayout(
              shellProvider: shellProvider,
              preferences: appPreferences,
              toolbar: toolbar,
            );
            // Most phones' own insets already keep the toolbar off the corners.
            return _isFullBleed && _hasExposedTopCorner(MediaQuery.paddingOf(context))
                ? _buildClearOfCorners(context, layout)
                : layout;
          }
          if (_isFullBleed) {
            return _buildClearOfCorners(
              context,
              Stack(
                children: <Widget>[
                  _buildMainContent(shellProvider, appPreferences, width: width),
                  Positioned(
                    left: AppMath.zero.toDouble(),
                    right: AppMath.zero.toDouble(),
                    top: AppMath.zero.toDouble(),
                    child: toolbar,
                  ),
                ],
              ),
            );
          }
          return Column(
            children: <Widget>[
              toolbar,
              Expanded(
                child: _buildMainContent(shellProvider, appPreferences, width: width),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Whether [insets] leave a top corner of the screen to the toolbar: nothing
  /// above it, nor beside it on one of the sides.
  bool _hasExposedTopCorner(EdgeInsets insets) =>
      insets.top < AppLayout.screenCornerClearance &&
      math.min(insets.left, insets.right) < AppLayout.screenCornerClearance;
}
