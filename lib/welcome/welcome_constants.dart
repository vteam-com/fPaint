import 'dart:ui';

/// Timing and layout of the welcome painting.
///
/// Step times are fractions of [duration]. Lengths are in artwork units: the
/// painting is [artworkSize] and is then scaled to fit the canvas.
class WelcomeStyle {
  /// From the first stroke until the invitation is fully shown.
  static const Duration duration = Duration(milliseconds: 8500);

  /// How long the welcome takes to clear once the user starts.
  static const Duration leaveDuration = Duration(milliseconds: 320);

  static const double skyEnd = 0.13;
  static const double lightEnd = 0.18;
  static const double cloudsEnd = 0.24;
  static const double farRidgeEnd = 0.3;
  static const double peaksEnd = 0.38;
  static const double litFacesEnd = 0.43;
  static const double snowEnd = 0.47;
  static const double lakeEnd = 0.55;
  static const double reflectionEnd = 0.63;
  static const double treesEnd = 0.68;
  static const double glintsEnd = 0.75;
  static const double birdsEnd = 0.78;
  static const double signatureEnd = 0.83;

  /// The finished painting rests until here, then fades to a ghost of itself
  /// while the invitation appears.
  static const double invitationStart = 0.91;

  /// Opacity of the painting behind the invitation.
  static const double ghostOpacity = 0.16;

  static const Size artworkSize = Size(400, 260);

  /// Where the lake meets the land.
  static const double horizon = 172.0;

  /// Largest share of the canvas width and height the painting takes; the rest
  /// stays white, like the margin around a taped sheet.
  static const double canvasShare = 0.88;

  /// Strokes run past the painting's edges by this much, so it has none of
  /// their round ends inside.
  static const double overshoot = 16.0;

  static const double wideBrush = 46.0;
  static const double mediumBrush = 26.0;
  static const double cloudBrush = 6.0;
  static const double cloudBlur = 2.5;
  static const double glintWidth = 1.8;
  static const double pencilWidth = 1.3;

  /// Distance between passes of a zigzag, as a share of the brush width. Two
  /// passes must fit in one width where they part, or gaps would show.
  static const double passSpacing = 0.45;

  static const double lightRadius = 17.0;
  static const double lightX = 262.0;
  static const double glowWidth = 78.0;
  static const double glowBlur = 20.0;
  static const double glowOpacity = 0.55;

  static const double treeSpacing = 9.0;
  static const double shoreHeight = 4.0;
  static const double rightTreesStart = 306.0;

  static const double reflectionOpacity = 0.5;
  static const double reflectionStretch = 0.8;

  static const double signatureScale = 0.6;
  static const double signatureRight = 386.0;
  static const double signatureTop = 236.0;
  static const double letterGap = 5.5;
  static const double wordGap = 8.0;

  /// The badge showing the tool at work, in screen pixels.
  static const double toolBadgeSize = 38.0;
  static const double toolIconSize = 22.0;
  static const double toolBadgeShadow = 6.0;

  /// The invitation, in screen pixels, shrunk if the canvas is narrower.
  static const double invitationFontSize = 30.0;
  static const double invitationShare = 0.8;
}

/// Path commands understood in the stroke strings below.
const String welcomeMoveCommand = 'M';
const String welcomeLineCommand = 'L';
const String welcomeCurveCommand = 'C';

/// Separates the commands and numbers of a stroke string.
const String welcomeTokenSeparator = ' ';

const String welcomeCloudStrokes =
    'M 20 44 C 60 38 100 46 150 40 M 196 30 C 250 24 300 34 384 26 M 214 88 C 250 84 280 90 306 85';
const String welcomeFarRidge =
    'M 0 128 L 40 108 L 78 122 L 130 96 L 180 124 L 230 132 L 275 126 L 320 108 L 360 120 L 400 102 L 400 174 L 0 174';
const String welcomePeaks =
    'M -10 174 L 40 128 L 72 100 L 112 52 L 150 98 L 186 134 L 236 174 '
    'M 250 174 L 290 138 L 318 100 L 342 72 L 366 102 L 410 150 L 410 174';

/// The faces of the peaks turned to the light, between them.
const String welcomeLitFaces =
    'M 112 52 L 150 98 L 186 134 L 236 174 L 176 174 L 150 140 L 134 118 L 124 88 '
    'M 342 72 L 318 100 L 290 138 L 250 174 L 304 174 L 322 140 L 330 112 L 338 92';
const String welcomeSnow =
    'M 112 52 L 130 74 L 124 84 L 117 76 L 110 88 L 103 77 L 95 82 L 94 73.5 '
    'M 342 72 L 356 89.5 L 350 97 L 345 90 L 339 99 L 334 91 L 326 90.7';
const String welcomeGlints =
    'M 254 180 L 271 180 M 249 187 L 262 187 M 266 187 L 279 187 M 256 194 L 284 194 M 243 201 L 268 201 '
    'M 250 209 L 290 209 M 238 217 L 258 217 M 264 217 L 284 217 M 246 226 L 296 226 M 234 236 L 280 236 '
    'M 60 190 L 104 190 M 120 206 L 152 206 M 36 222 L 90 222 M 326 198 L 366 198';
const String welcomeBirds =
    'M 186 66 C 189 62 192 62 194 66 C 196 62 199 62 202 66 M 206 56 C 208 53 211 53 213 56 C 215 53 218 53 220 56 '
    'M 212 74 C 214 72 216 72 217 74 C 219 72 221 72 223 74';

/// Heights of the pines, from the left edge of each group.
const List<double> welcomeLeftTrees = <double>[30, 24, 33, 27, 20, 28, 22, 16, 23, 17, 12, 15, 9];
const List<double> welcomeRightTrees = <double>[10, 15, 12, 20, 16, 25, 21, 29, 24, 32, 27];

/// Single-line digits and letters, so the time is written stroke by stroke.
///
/// They span y 0 to 20. Only the characters a time needs are here;
/// `test/welcome/welcome_drawing_test.dart` fails when a language uses others.
const Map<String, String> welcomeGlyphStrokes = <String, String>{
  '0': 'M 6 0 C 2.5 0 0 4.5 0 10 C 0 15.5 2.5 20 6 20 C 9.5 20 12 15.5 12 10 C 12 4.5 9.5 0 6 0',
  '1': 'M 0 4 L 5 0 L 5 20',
  '2': 'M 0.5 5 C 0.5 2 2.8 0 6 0 C 9.2 0 11.5 2 11.5 5 C 11.5 10 3 14 0 20 L 12 20',
  '3':
      'M 0.5 2.5 C 2 0.8 3.8 0 6 0 C 9 0 11 1.9 11 4.7 C 11 7.6 8.8 9.4 5 9.4 '
      'C 9.3 9.4 12 11.3 12 14.6 C 12 17.9 9.5 20 6 20 C 3.5 20 1.3 19 0 17',
  '4': 'M 9 20 L 9 0 L 0 14 L 12 14',
  '5': 'M 11 0 L 2 0 L 1 8.8 C 2.5 7.8 4 7.3 6 7.3 C 9.6 7.3 12 9.8 12 13.5 C 12 17.4 9.5 20 6 20 C 3.5 20 1.3 19 0 17',
  '6':
      'M 10 0 C 4 3 0 8 0 13.7 C 0 17.5 2.5 20 6 20 C 9.5 20 12 17.5 12 14 C 12 10.5 9.5 8.2 6 8.2 C 3 8.2 0.7 10 0 13',
  '7': 'M 0 0 L 12 0 L 4 20',
  '8':
      'M 6 9.3 C 2.8 9.3 1 7.5 1 4.7 C 1 1.9 3 0 6 0 C 9 0 11 1.9 11 4.7 C 11 7.5 9.2 9.3 6 9.3 '
      'C 2.3 9.3 0 11.4 0 14.6 C 0 17.9 2.4 20 6 20 C 9.6 20 12 17.9 12 14.6 C 12 11.4 9.7 9.3 6 9.3',
  '9': 'M 12 7 C 11.3 10 9 11.8 6 11.8 C 2.5 11.8 0 9.5 0 6 C 0 2.5 2.5 0 6 0 C 9.5 0 12 2.5 12 6.3 C 12 12 8 17 2 20',
  ':': 'M 0 8 L 0 8.5 M 0 18 L 0 18.5',
  'A': 'M 0 20 L 7 0 L 14 20 M 2.5 13 L 11.5 13',
  'M': 'M 0 20 L 0 0 L 8 13 L 16 0 L 16 20',
  'P': 'M 0 20 L 0 0 L 6 0 C 10 0 12 2.2 12 5.5 C 12 8.8 10 11 6 11 L 0 11',
};
