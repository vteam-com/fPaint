/// Tuning for the Procreate/Sketchbook-style drawing assists: StreamLine
/// stroke stabilization, QuickShape hold-to-snap, and multi-finger tap
/// gestures.
class AppDrawingAssist {
  /// Default StreamLine amount (0 = off): existing strokes keep their exact
  /// feel until the artist opts in.
  static const double streamLineDefault = 0.0;

  /// Lowest StreamLine amount.
  static const double streamLineMin = 0.0;

  /// Highest StreamLine amount.
  static const double streamLineMax = 1.0;

  /// Length (screen pixels) of the pulled string at full StreamLine. The
  /// stroke tip trails the pointer by at most this much, so jitter shorter than
  /// it never reaches the canvas.
  static const double streamLineMaxRadiusScreen = 48.0;

  /// Whether QuickShape (hold at the end of a stroke to snap it) is on by
  /// default.
  static const bool quickShapeDefault = true;

  /// How long the pointer must rest at the end of a stroke before it snaps.
  static const Duration quickShapeHoldDuration = Duration(milliseconds: 550);

  /// Movement (screen pixels) tolerated while resting; moving further restarts
  /// the hold.
  static const double quickShapeHoldSlopScreen = 6.0;

  /// Shortest stroke (screen pixels of path) QuickShape will snap, so dots and
  /// tiny ticks are left alone.
  static const double quickShapeMinStrokeLengthScreen = 40.0;

  /// Points a stroke is resampled to (by arc length) before it is classified.
  static const int quickShapeResampleCount = 96;

  /// Points used to draw a snapped ellipse or arc.
  static const int quickShapeCurveSegments = 96;

  /// A stroke whose ends are closer than this fraction of its length is
  /// treated as closed (ellipse/polygon) rather than open (line/arc/polyline).
  static const double quickShapeClosedGapRatio = 0.18;

  /// Largest deviation from the chord, as a fraction of the chord length, for
  /// an open stroke to snap to a straight line.
  static const double quickShapeLineTolerance = 0.08;

  /// Largest mean radial deviation, as a fraction of the radius, for an open
  /// stroke to snap to a circular arc.
  static const double quickShapeArcTolerance = 0.08;

  /// Largest mean deviation of the normalized ellipse equation for a closed
  /// stroke to snap to an ellipse.
  static const double quickShapeEllipseTolerance = 0.11;

  /// Douglas–Peucker tolerance for corner detection, as a fraction of the
  /// stroke's bounding-box diagonal.
  static const double quickShapeCornerTolerance = 0.07;

  /// Largest mean distance of the stroke from its corner polyline, as a
  /// fraction of the stroke's bounding-box diagonal, for it to snap to a
  /// polyline or polygon. Angular strokes hug their corners (about 0.004);
  /// smooth curves and waves sit far off them (0.016 and up), so they are
  /// left as drawn instead of being flattened into facets.
  static const double quickShapeCornerFitTolerance = 0.012;

  /// Fewest corners an open stroke needs to snap to a polyline (a two-point
  /// polyline is a line).
  static const int quickShapeMinPolylineVertices = 3;

  /// Fewest corners a closed stroke needs to snap to a polygon (a triangle).
  static const int quickShapeMinPolygonVertices = 3;

  /// Most corners a stroke may have and still snap to a polyline/polygon;
  /// more means a freeform doodle, which is left as drawn.
  static const int quickShapeMaxVertices = 8;

  /// Polygons with this many corners may square up to a rectangle.
  static const int quickShapeRectangleVertices = 4;

  /// Largest angle (degrees) between a quadrilateral's edge and the nearest
  /// axis for it to square up into an axis-aligned rectangle.
  static const double quickShapeAxisSnapDegrees = 12.0;

  /// Longest a multi-finger tap may last from first contact to last lift.
  static const Duration fingerTapMaxDuration = Duration(milliseconds: 320);

  /// Movement (screen pixels) a finger may make and still count as a tap.
  static const double fingerTapSlop = 20.0;

  /// Fingers in the tap that undoes.
  static const int undoTapFingers = 2;

  /// Fingers in the tap that redoes.
  static const int redoTapFingers = 3;

  /// Whether multi-finger tap gestures are on by default.
  static const bool fingerTapGesturesDefault = true;

  /// How long the gesture-feedback banner ("Undo", "Ellipse") stays up.
  static const Duration feedbackLinger = Duration(milliseconds: 900);
}
