import 'package:fpaint/constants/app_interaction.dart';
import 'package:fpaint/constants/app_math.dart';

/// Shared layout and sizing tokens.
class AppLayout {
  static const double minPanelExtent = 100.0;
  static const double sidePanelCollapsed = 100.0;
  static const double sidePanelExpanded = 400.0;
  static const double sidePanelExpandedMin = 300.0;
  static const double sidePanelExpandedMax = 600.0;

  /// Largest share of the editor's width the expanded side panel opens at, so
  /// a medium editor (an unfolded phone upright) keeps half for the artwork.
  static const double sidePanelExpandedWidthFactor = 0.5;

  /// Width of the divider beside the side panel, and between its sections.
  static const double sidePanelDividerWidth = 10.0;

  /// The least distance between the controls and the edges of a phone or tablet
  /// screen, which keeps those in a corner clear of its rounding.
  static const double screenCornerClearance = 16.0;
  static const double sidePanelTopDefault = 200.0;
  static const double modalSheetMaxHeightFactor = 0.9;

  /// Width of an adjustment's card (a color, a size, a pattern) docked at the
  /// bottom of a medium or expanded editor, where it leaves the canvas in view.
  static const double modalDockedMaxWidth = 440.0;

  /// Dragged down past this share of its height, a phone's sheet closes.
  static const double modalSheetDismissFactor = 0.25;

  /// Flicked down faster than this (pixels per second), it closes too.
  static const double modalSheetDismissVelocity = 700.0;

  /// Share of the editor's width the compact-layout panel overlay may cover.
  static const double compactPanelWidthFactor = 0.85;

  /// The compact-layout panel overlay is never wider than the expanded panel,
  /// so a phone in landscape keeps most of its canvas visible.
  static const double compactPanelMaxWidth = sidePanelExpanded;

  /// Share of the canvas height the compact panel sheet opens at, leaving
  /// artwork in view above it.
  static const double compactSheetHalfFactor = 0.55;

  /// Share of the canvas height the compact panel sheet covers dragged up.
  static const double compactSheetFullFactor = 0.95;

  /// Released lower than this share, the compact panel sheet closes.
  static const double compactSheetDismissFactor = 0.4;

  /// The least the compact panel sheet shrinks to under the finger.
  static const double compactSheetMinFactor = 0.25;

  /// Size of the grab handle on top of the compact panel sheet.
  static const double compactSheetHandleWidth = 36.0;
  static const double compactSheetHandleHeight = 5.0;
  static const double toolAttributeWidgetHeight = 110;
  static const int overlayAlpha = 128;

  /// Narrower than this, the editor uses the compact layout: the canvas fills
  /// it and the side panel opens as an overlay.
  static const double compactWidthBreakpoint = 600.0;

  /// Shorter than this, the editor uses the compact layout too, which catches
  /// a phone in landscape.
  static const double compactHeightBreakpoint = 480.0;

  /// From this width up, the side panel starts expanded: the 400 pt panel then
  /// takes at most about a third of the width. Below it, it starts as a rail.
  static const double expandedWidthBreakpoint = 1100.0;
  static const double appIconSize = 100.0;
  static const double dialogWidth = 400.0;
  static const double modalSheetContentMaxWidth = 600.0;
  static const double platformPageWidth = 400.0;
  static const double loaderRadius = 40.0;
  static const double loaderStrokeWidth = 4.0;
  static const double layerPreviewSize = 60.0;
  static const double layerPreviewCompactSize = 50.0;

  /// Side of a color swatch in a palette.
  static const double paletteSwatchSize = 36.0;
  static const double toolbarButtonSize = 50.0;
  static const double toolbarButtonWidth = 60.0;
  static const double iconSize = 24.0;

  /// Icon size for mouse-driven desktop density, matching the 16–18 pt glyphs
  /// of native desktop toolbars (Finder, Xcode) rather than touch targets.
  static const double iconSizeDense = 18.0;
  static const double recentFileMissingIconSize = 32.0;
  static const double sliderHeight = 30.0;
  static const double gridSelectorSize = 120.0;
  static const double previewRegionSize = 100.0;
  static const double magnifierWidgetWidth = 50.0;
  static const double magnifierTargetSize = previewRegionSize / AppInteraction.magnifierGridCount;
  static const double canvasDefaultWidth = 1024.0;
  static const double canvasDefaultHeight = 768.0;
  static const double desktopWindowWidth = 1200.0;
  static const double desktopWindowHeight = 900.0;
  static const double integrationTestTabletLandscapeWidth = 1600.0;
  static const double integrationTestTabletLandscapeHeight = 800.0;
  static const double thumbnailMaxHeight = 64.0;
  static const double shellTopBarHeight = toolbarButtonSize;
  static const double shortcutGroupWidth = 250.0;
  static const double shortcutDialogMaxWidth = 760.0;
  static const double shortcutHelpTwoColumnBreakpoint = 640.0;

  /// Minimum width of a single key cap, so narrow caps stay square-ish.
  static const double shortcutHelpKeyCapMinWidth = 28.0;

  /// Below this group width the caps stack under the description instead of
  /// sitting beside it, keeping the description readable.
  static const double shortcutHelpKeyColumnMinGroupWidth = 300.0;
  static const double shortcutHelpReadableTextMinWidth = 120.0;
  static const double separatorHeight = 15.0;
  static const double inputFieldWidth = 150.0;
  static const double gradientStopPositionFieldWidth = 52.0;
  static const double colorWheelDiameter = 200.0;
  static const double colorWheelThumbDiameter = 16.0;
  static const double colorWheelRingThickness = 22.0;
  static const double colorWheelTriangleInset = 8.0;
  static const int textLengthThreshold = 50;
  static const double textMaxWidthCompact = 800.0;
  static const double textMaxWidthNormal = 1000.0;

  // Control sizing
  static const double switchTrackWidth = 48.0;
  static const double switchTrackHeight = 24.0;
  static const double switchThumbSize = 20.0;
  static const double switchThumbInset = 2.0;
  static const double popupMenuMinWidth = 200.0;
  static const double popupMenuItemHeight = 48.0;
  static const double brushSizePreviewBorderWidth = 2.0;
  static const double brushSizePreviewDashLength = 6.0;

  /// Fraction of the canvas viewport height the brush size edge slider spans.
  static const double brushSizeEdgeSliderHeightFraction = 0.4;

  /// Longest the brush size edge slider track grows on tall viewports.
  static const double brushSizeEdgeSliderMaxLength = 320.0;

  /// Visible width of the brush size edge slider's track groove.
  static const double brushSizeEdgeSliderTrackWidth = 6.0;

  /// Distance from the quick menu centre to the centre of each tool slot.
  static const double quickMenuRingRadius = 112.0;

  /// Distance from the quick menu centre to the centre of each color swatch.
  static const double quickMenuColorRadius = 62.0;

  /// Diameter of one recent-color swatch in the quick menu.
  static const double quickMenuSwatchSize = 26.0;

  /// Diameter of the quick menu's centre puck (size / strength scrub).
  static const double quickMenuPuckSize = 56.0;

  /// Diameter of the backdrop disc drawn behind the quick menu slots.
  static const double quickMenuDiscSize = (quickMenuRingRadius + toolbarButtonSize) * AppMath.pair;

  /// Distance from the quick menu centre to the outer sub-ring (history,
  /// selection modes) that a Select or Undo slot expands.
  static const double quickMenuOuterRingRadius = 174.0;

  /// Arc distance between neighbouring outer sub-ring slots.
  static const double quickMenuSubmenuSpacing = 56.0;

  /// Furthest any quick menu slot reaches from the centre; the menu is kept
  /// this far inside the viewport so an expanded sub-ring is never cut off.
  static const double quickMenuReach = quickMenuOuterRingRadius + toolbarButtonSize / AppMath.pair;
}
