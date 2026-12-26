/// A side edge of the canvas area, for an on-canvas control that sits under
/// the painter's free hand.
enum CanvasEdge {
  /// The left edge, under a right-handed painter's free hand: the default.
  left,

  /// The right edge, under a left-handed painter's free hand.
  right;

  /// The value stored under [name], or [left] when [name] is unknown.
  static CanvasEdge fromName(String? name) => CanvasEdge.values.asNameMap()[name] ?? CanvasEdge.left;
}
