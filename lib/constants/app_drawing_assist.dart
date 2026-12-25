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

  /// Whether symmetry painting is on when the editor starts: off, so strokes
  /// never mirror until the artist opts in.
  static const bool symmetryEnabledDefault = false;

  /// Fewest segments a radial symmetry repeats a stroke into.
  static const int symmetryRadialSegmentsMin = 2;

  /// Most segments a radial symmetry repeats a stroke into.
  static const int symmetryRadialSegmentsMax = 16;

  /// Segments a radial symmetry starts with.
  static const int symmetryRadialSegmentsDefault = 6;

  /// Whether radial symmetry also mirrors each segment (kaleidoscope) rather
  /// than only rotating it.
  static const bool symmetryRadialMirrorDefault = true;

  /// Where the symmetry centre starts, as a fraction of the canvas width and
  /// height: the middle of the canvas.
  static const double symmetryCenterFractionDefault = 0.5;

  /// Distance (screen pixels) within which a dragged symmetry centre snaps to
  /// the canvas's vertical or horizontal midline.
  static const double symmetryCenterSnapScreen = 12.0;

  /// The symmetry axis snaps to multiples of this angle (degrees) while it is
  /// rotated by its handle.
  static const double symmetryAngleSnapDegrees = 45.0;

  /// How close (degrees) a rotated symmetry axis must come to a snap angle to
  /// lock onto it.
  static const double symmetryAngleSnapToleranceDegrees = 4.0;

  /// Diameter (screen pixels) of the symmetry guide's centre and rotate
  /// handles.
  static const double symmetryHandleSize = 28.0;

  /// Distance (screen pixels) from the symmetry centre to its rotate handle,
  /// measured along the primary axis.
  static const double symmetryRotateHandleDistance = 96.0;

  /// On-screen width of the symmetry guide's light core line.
  static const double symmetryGuideLineWidth = 1.5;

  /// On-screen width of the dark halo under the guide line, which keeps it
  /// visible over light and dark artwork alike.
  static const double symmetryGuideHaloWidth = 3.5;

  /// Opacity of the guide line's light core.
  static const double symmetryGuideLineOpacity = 0.9;

  /// Opacity of the guide line's dark halo.
  static const double symmetryGuideHaloOpacity = 0.35;

  /// Whether the ruler is on when the editor starts: off, so strokes never
  /// snap until the artist opts in.
  static const bool rulerEnabledDefault = false;

  /// On-screen thickness of the ruler bar, which is also the diameter of the
  /// grips at its ends. Fixed in screen pixels so the ruler stays easy to grab
  /// at any zoom.
  static const double rulerThicknessScreen = 48.0;

  /// Diameter (screen pixels) of the round grip drawn at each end of the
  /// ruler; the whole square end of the bar takes the drag.
  static const double rulerGripSize = 32.0;

  /// How far (screen pixels) beside a ruler edge a stroke may start and still
  /// lock onto that edge.
  static const double rulerSnapDistanceScreen = 40.0;

  /// A newly placed ruler's length, as a fraction of the view's shortest side.
  static const double rulerLengthViewFraction = 0.7;

  /// Shortest a newly placed ruler is on screen.
  static const double rulerLengthMinScreen = 240.0;

  /// Longest a newly placed ruler is on screen.
  static const double rulerLengthMaxScreen = 720.0;

  /// The ruler snaps to multiples of this angle (degrees) while it is turned
  /// by a grip: 15° steps hold level, plumb, 30°, 45° and 60° by hand.
  static const double rulerAngleSnapDegrees = 15.0;

  /// How close (degrees) a turned ruler must come to a snap angle to lock onto
  /// it; small, so any angle in between can still be set.
  static const double rulerAngleSnapToleranceDegrees = 1.5;

  /// Largest angle (degrees) the ruler's angle slider sets: a ruler at 180°
  /// is level again, so the slider stops one degree short.
  static const int rulerAngleMaxDegrees = 179;

  /// Opacity of the ruler bar's dark fill: the artwork under it stays visible.
  static const double rulerFillOpacity = 0.45;

  /// Opacity of the ruler's tick marks.
  static const double rulerTickOpacity = 0.7;

  /// Fewest screen pixels between two of the ruler's minor tick marks.
  static const double rulerMinTickSpacingScreen = 6.0;

  /// Every this many minor tick marks, the ruler draws a longer major one.
  static const int rulerMajorTickInterval = 5;

  /// Length of a minor tick mark, as a fraction of the ruler's thickness.
  static const double rulerMinorTickFraction = 0.15;

  /// Length of a major tick mark, as a fraction of the ruler's thickness.
  static const double rulerMajorTickFraction = 0.3;

  /// Mantissas of the tick spacings the ruler picks from (times a power of
  /// ten canvas pixels), so its ticks always fall on round canvas distances.
  static const List<double> rulerTickSteps = <double>[1, 2, 5];
}
