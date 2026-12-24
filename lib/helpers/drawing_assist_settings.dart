/// The read-only drawing-assist settings the canvas consults while painting.
///
/// A narrow slice of the app preferences, so input code depends only on the
/// three values it reads rather than on the whole preferences store.
abstract interface class DrawingAssistSettings {
  /// StreamLine stroke-stabilization amount (0 = off, 1 = full).
  double get streamLine;

  /// Whether holding at the end of a stroke snaps it to a clean shape.
  bool get quickShape;

  /// Whether a two-finger tap undoes and a three-finger tap redoes.
  bool get fingerTapGestures;
}
