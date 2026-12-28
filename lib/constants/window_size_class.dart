import 'dart:ui' show Size;

import 'package:fpaint/constants/app_layout.dart';

/// How much room the editor has, which decides where its panels go.
///
/// Derived from the editor's own laid-out size, never from the device,
/// platform or screen, so it follows rotation, split view, window resizing,
/// and a host app that embeds the editor in part of its window.
enum WindowSizeClass {
  /// Narrow or short (a phone, a phone in landscape, a small host pane): the
  /// canvas fills the editor and the side panel opens as an overlay.
  compact,

  /// Mid-size (a tablet in portrait, split view, a narrow desktop window):
  /// the side panel starts collapsed to its narrow rail.
  medium,

  /// Wide: the side panel starts expanded beside the canvas.
  expanded;

  /// Whether the selection options get a bar of their own along the bottom of
  /// the canvas; only an expanded editor's toolbar has room for them all.
  bool get hasSelectionBar => this != WindowSizeClass.expanded;

  /// Whether a [width] is narrow, a phone held upright: controls then line up
  /// along the bottom, where a short but wide editor has room at its sides.
  static bool isNarrow(double width) => width < AppLayout.compactWidthBreakpoint;

  /// The size class for an editor laid out at [size].
  static WindowSizeClass fromSize(Size size) {
    if (isNarrow(size.width) || size.height < AppLayout.compactHeightBreakpoint) {
      return WindowSizeClass.compact;
    }
    if (size.width < AppLayout.expandedWidthBreakpoint) {
      return WindowSizeClass.medium;
    }
    return WindowSizeClass.expanded;
  }
}
