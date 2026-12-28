import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:fpaint/widgets/shell_split_view_theme.dart';
import 'package:fpaint/widgets/side_panel.dart';
import 'package:multi_split_view/multi_split_view.dart';

/// The medium and expanded layouts: the side panel, and the canvas beside it.
///
/// On a screen with insets ([isFullBleed]) the canvas instead fills the editor
/// from edge to edge, and the panel floats over it as a card, clear of the
/// insets and of the toolbar above it.
///
/// Its expanded or collapsed state is remembered per size class, so a medium
/// editor starts with the narrow rail and an expanded one with the panel. Key
/// it by that state: each has its own widths.
class SidePanelSplitView extends StatefulWidget {
  /// Creates the split for [shellProvider]'s panel state.
  const SidePanelSplitView({
    super.key,
    required this.shellProvider,
    required this.preferences,
    required this.isFullBleed,
    required this.collapsedWidth,
    required this.editorWidth,
  });

  /// Width of the collapsed panel.
  final double collapsedWidth;

  /// Width the panel and the canvas share.
  final double editorWidth;

  /// Whether the canvas runs under the panel and the toolbar.
  final bool isFullBleed;

  /// The persisted preferences the panel reads.
  final AppPreferences preferences;

  /// The shell state that expands and collapses the panel.
  final ShellProvider shellProvider;

  @override
  State<SidePanelSplitView> createState() => _SidePanelSplitViewState();
}

class _SidePanelSplitViewState extends State<SidePanelSplitView> {
  static const BorderRadius _cardRadius = BorderRadius.all(Radius.circular(AppRadius.large));
  late double _panelWidth;

  /// The width the user last dragged the expanded panel to, which it returns to
  /// when the editor has room for it again.
  double _preferredWidth = AppLayout.sidePanelExpanded;
  late final MultiSplitViewController _splitController;
  @override
  void initState() {
    super.initState();
    final bool isExpanded = widget.shellProvider.isSidePanelExpanded;
    _panelWidth = isExpanded ? _expandedWidth : widget.collapsedWidth;
    _splitController = MultiSplitViewController(
      areas: <Area>[
        Area(
          size: _panelWidth,
          min: isExpanded ? AppLayout.sidePanelExpandedMin : widget.collapsedWidth,
          max: isExpanded ? AppLayout.sidePanelExpandedMax : widget.collapsedWidth,
          builder: (BuildContext _, Area _) => _buildPanel(isExpanded: isExpanded),
        ),
        Area(
          // Full bleed, the canvas lies behind the split and shows through.
          builder: (BuildContext _, Area _) => widget.isFullBleed ? const SizedBox.expand() : const MainView(),
        ),
      ],
    )..addListener(_followDivider);
  }

  @override
  void dispose() {
    _splitController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SidePanelSplitView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Rotated or resized: the open panel keeps the width it was given, up to its
    // share of the editor's.
    if (widget.shellProvider.isSidePanelExpanded && oldWidget.editorWidth != widget.editorWidth) {
      _panelWidth = _expandedWidth;
      _splitController.areas.first.size = _panelWidth;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget split = MultiSplitView(
      controller: _splitController,
      axis: Axis.horizontal,
      onDividerDoubleTap: (int _) {
        widget.shellProvider.isSidePanelExpanded = !widget.shellProvider.isSidePanelExpanded;
      },
    );
    return widget.isFullBleed ? _buildFullBleed(context, split) : ShellSplitViewTheme(child: split);
  }

  /// The canvas under everything, with [split] floating over its left side.
  Widget _buildFullBleed(BuildContext context, Widget split) {
    final MediaQueryData media = MediaQuery.of(context);
    final EdgeInsets insets = media.padding;
    final double cardWidth = _panelWidth + AppLayout.sidePanelDividerWidth;
    final double coveredWidth = insets.left + cardWidth;

    return Stack(
      children: <Widget>[
        // To what floats on the canvas, the panel is one more inset.
        MediaQuery(
          data: media.copyWith(padding: insets.copyWith(left: coveredWidth)),
          child: MainView(isFullBleed: true, coveredWidth: coveredWidth),
        ),
        Positioned.fill(
          left: insets.left,
          top: insets.top + AppLayout.shellTopBarHeight + AppSpacing.small,
          bottom: insets.bottom,
          child: MediaQuery.removePadding(
            context: context,
            removeLeft: true,
            removeTop: true,
            removeRight: true,
            removeBottom: true,
            child: Stack(
              children: <Widget>[
                Positioned(
                  key: Keys.sidePanelCard,
                  left: AppMath.zero.toDouble(),
                  top: AppMath.zero.toDouble(),
                  bottom: AppMath.zero.toDouble(),
                  width: cardWidth,
                  // Under the divider too, where a touch must not paint.
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.shellChromeBackground,
                      borderRadius: _cardRadius,
                    ),
                  ),
                ),
                ShellSplitViewTheme(dividerBackground: AppColors.transparent, child: split),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPanel({required bool isExpanded}) {
    final Widget panel = SidePanel(minimal: !isExpanded, preferences: widget.preferences);
    return widget.isFullBleed ? ClipRRect(borderRadius: _cardRadius, child: panel) : panel;
  }

  /// The expanded panel's width: the preferred one, up to its share of the
  /// editor's, and never less than its minimum.
  double get _expandedWidth => math.max(
    AppLayout.sidePanelExpandedMin,
    math.min(_preferredWidth, widget.editorWidth * AppLayout.sidePanelExpandedWidthFactor),
  );

  /// Keeps what floats on the canvas beside the panel while it is resized.
  void _followDivider() {
    final double width = _splitController.areas.first.size ?? _panelWidth;
    if (width != _panelWidth) {
      setState(() {
        _panelWidth = width;
        _preferredWidth = width;
      });
    }
  }
}
