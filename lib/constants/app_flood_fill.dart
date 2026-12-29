/// Shared flood-fill tuning values and data-layout constants.
class AppFloodFill {
  static const int visitedMarker = 1;

  /// Marks a pixel the fill reached only through a gap it was told to close.
  static const int cutOffMarker = 2;
  static const int runStride = 3;
  static const int rowPixelHeight = 1;

  /// Horizontal step of a single pixel column along a scanline.
  static const int columnPixelWidth = 1;

  /// Offset of the `startX` field within a run triple (`[y, startX, endX]`).
  static const int runFieldStartX = 1;

  /// Offset of the `endX` field within a run triple (`[y, startX, endX]`).
  static const int runFieldEndX = 2;
  static const int toleranceDenominatorPercent = 100;
  static const int initialSpanStackCapacity = 1024;
  static const int initialRunCapacity = 4096;

  /// Widest gap in the line art, in canvas pixels, a fill can be told to close.
  static const int closeGapMax = 50;

  /// A passage is a gap only when it is at most this share, two thirds, as wide
  /// as the areas on both sides of it. Otherwise the shape just gets thinner.
  static const int gapShareNumerator = 2;
  static const int gapShareDenominator = 3;

  /// Farthest a fill can be told to reach under the lines, in canvas pixels.
  static const int expandMax = 20;

  /// Distance from a pixel to the one beside it, in the units gaps are measured
  /// in. With [diagonalStep] it stays close to the true distance at any angle.
  static const int straightStep = 3;

  /// Distance from a pixel to the one diagonal to it; see [straightStep].
  static const int diagonalStep = 4;

  /// How much less a pixel may stand out from the filled color than the ones an
  /// expanding fill crossed to get there (0–255), before it counts as the far
  /// side of the line. Lets the fill through the grain of a pencil line.
  static const int expandContrastDropMax = 12;

  /// Weights of the color channels in the brightness of a pixel, out of
  /// [brightnessWeightTotal].
  static const int brightnessWeightRed = 77;
  static const int brightnessWeightGreen = 150;
  static const int brightnessWeightBlue = 29;
  static const int brightnessWeightTotal = 256;
}
