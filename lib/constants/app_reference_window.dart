/// Layout and input constants for the floating reference window.
class AppReferenceWindow {
  /// Longest side a reference picture is kept at. It is only looked at and
  /// picked from, so a photo at full size would waste memory.
  static const int pictureMaxSide = 2048;

  /// Width the window opens at, where there is room.
  static const double defaultWidth = 300.0;

  /// Largest share of the view's width the window opens at. Enough on a phone
  /// for its name to fit beside the buttons.
  static const double defaultMaxWidthFraction = 0.65;

  /// Largest share of the view's height the picture opens at.
  static const double defaultMaxHeightFraction = 0.5;

  /// Buttons the title bar always has room for.
  static const int titleBarButtonCount = 4;

  /// Least width left beside the title bar's buttons to move the window by.
  static const double minTitleWidth = 40.0;

  /// Least height of the picture.
  static const double minPictureHeight = 80.0;

  /// Closest zoom into the picture; 1 shows all of it.
  static const double maxZoom = 16.0;

  /// Size of the bubble that shows the color about to be picked.
  static const double pickBubbleSize = 44.0;

  /// Distance between the pointer and the bubble, so a finger never covers it.
  static const double pickBubbleGap = 28.0;

  /// Size of the ring around the picked point.
  static const double pickRingSize = 12.0;
}
