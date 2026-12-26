/// How symmetry painting repeats a stroke around the symmetry guide.
enum SymmetryMode {
  /// Mirrors across a vertical axis: what is drawn on the left appears on the
  /// right.
  vertical,

  /// Mirrors across a horizontal axis: what is drawn on top appears below.
  horizontal,

  /// Mirrors across both axes, so every stroke appears in all four quadrants.
  both,

  /// Repeats the stroke around the centre in equal segments.
  radial,
}
