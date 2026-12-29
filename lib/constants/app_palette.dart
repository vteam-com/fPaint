/// Constants for the artist's color palettes and for making one from a picture.
class AppPalette {
  /// Most colors a palette made from a picture starts with.
  static const int extractedColorCount = 12;

  /// Longest side of the copy of a picture its colors are read from. Small
  /// enough to be instant, large enough to keep a small bright accent.
  static const int sampleMaxSide = 160;

  /// Bits per channel that similar colors are grouped by.
  static const int binBitsPerChannel = 5;

  /// The trailing bits of a channel that grouping ignores.
  static const int binIgnoredBits = 3;

  /// Least opacity (0-255) of a pixel that counts.
  static const int minAlpha = 128;

  /// Least difference (0-1) between two colors of a palette.
  static const double minColorDistance = 0.07;

  /// Difference (0-1) beyond which being more different counts for nothing.
  static const double farColorDistance = 0.35;

  /// What a color without any saturation counts for; a fully saturated one
  /// counts for this and one more. Keeps a small accent over yet another grey.
  static const double neutralWeight = 0.35;

  /// How much the red, green and blue differences count when two colors are
  /// compared: the eye tells greens apart best.
  static const double redDistanceWeight = 0.3;
  static const double greenDistanceWeight = 0.5;
  static const double blueDistanceWeight = 0.2;
}
