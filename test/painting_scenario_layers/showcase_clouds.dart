part of '../painting_scenario_test.dart';

// Clouds: long altostratus bands blocked in with the Soft brush, lit from
// below by the low sun, then pulled together with the Smudge tool and the Blur
// effect brush — the classic "block in, then blend" workflow. A sunset study
// lies beside the canvas as the reference picture: the gold of the rims comes
// from it, and its colors become a palette for later.

const String _cloudsLayerName = 'Clouds';

/// One cloud band: a gentle wave from [from] to [to].
typedef _CloudBand = ({Offset from, Offset to, double amplitude, double size});

const List<_CloudBand> _cloudBodies = <_CloudBand>[
  (from: Offset(-20, 116), to: Offset(470, 100), amplitude: 7, size: 30),
  (from: Offset(320, 152), to: Offset(1040, 136), amplitude: 6, size: 34),
  (from: Offset(-20, 206), to: Offset(430, 218), amplitude: 8, size: 26),
  (from: Offset(690, 196), to: Offset(1040, 206), amplitude: 6, size: 28),
  (from: Offset(370, 268), to: Offset(560, 260), amplitude: 4, size: 14),
  (from: Offset(670, 252), to: Offset(910, 262), amplitude: 4, size: 16),
];

/// Offset of the lit underside / gold rim below each band's centre line.
const double _cloudUndersideDrop = 11;
const double _cloudRimDrop = 17;
const double _cloudUndersideSizeRatio = 0.45;
const double _cloudRimSize = 4;

const Color _cloudBodyColor = Color(0xB45B3B7A);

/// The sunset study: dusk down to gold above a dark ridge.
const Size _studySize = Size(480, 320);
const List<Color> _studySkyColors = <Color>[
  Color(0xFF2B1D58),
  Color(0xFF8A3F7C),
  Color(0xFFEE7F4C),
  _studyGold,
  _studyGold,
];
const List<double> _studySkyStops = <double>[0, 0.35, 0.6, 0.7, 1];
const Color _studyGold = Color(0xFFFFD68F);
const Color _studyRidgeColor = _birdColor;
const Offset _studySunCenter = Offset(330, 200);
const double _studySunRadius = 26;
const Color _studySunColor = Color(0xFFFFF6DC);
const List<Offset> _studyRidge = <Offset>[
  Offset(0, 250), Offset(90, 214), Offset(170, 262), Offset(260, 246), Offset(400, 270), Offset(480, 240), //
  Offset(480, 320), Offset(0, 320),
];

/// Where the gold is taken from, as a fraction of the study.
const Offset _studyGoldSample = Offset(0.52, 0.74);
const String _studyPaletteName = 'Alpenglow';

/// Where the study is moved to, clear of the clouds.
const Offset _studyWindowCorner = Offset(40, 400);

/// Where the eyedropper samples the warm sky for the lit undersides.
const Offset _cloudUndersideSample = Offset(260, 400);

/// Bands whose centre lies within this distance of the sun get a gold rim.
const double _cloudRimReach = 330;

/// Smudge passes that drag each band sideways, as wind would.
const double _cloudSmudgeSize = 34;
const double _cloudSmudgeIntensity = 0.65;
const double _cloudSmudgeLength = 90;
const double _cloudSmudgeLift = 4;

/// Blur effect-brush passes that push the farthest clouds back.
const double _cloudBlurSize = 56;
const double _cloudBlurIntensity = 0.55;
const List<List<Offset>> _cloudBlurStrokes = <List<Offset>>[
  <Offset>[Offset(0, 112), Offset(160, 108), Offset(320, 104), Offset(460, 102)],
  <Offset>[Offset(0, 210), Offset(140, 214), Offset(280, 216), Offset(420, 218)],
];

/// The picture the reference window shows.
void _drawSunsetStudy(Canvas canvas) {
  final Rect bounds = Offset.zero & _studySize;
  canvas
    ..drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _studySkyColors,
          stops: _studySkyStops,
        ).createShader(bounds),
    )
    ..drawCircle(_studySunCenter, _studySunRadius, Paint()..color = _studySunColor)
    ..drawPath(Path()..addPolygon(_studyRidge, true), Paint()..color = _studyRidgeColor);
}

Future<void> paintShowcaseClouds(PaintingScenarioSession session) async {
  final WidgetTester tester = session.tester;
  await addLayerViaUi(tester, _cloudsLayerName);

  // Block in the dark bodies with the soft brush.
  await selectBrushTool(tester);
  await selectBrushStyleViaUi(tester, BrushStyle.soft);
  await pickBrushColorViaUi(tester, _cloudBodyColor);
  for (final _CloudBand band in _cloudBodies) {
    await setBrushSizeViaSlider(tester, band.size);
    await paintCanvasStroke(tester, _wavePoints(band.from, band.to, amplitude: band.amplitude));
  }

  // Lit undersides: borrow the ember orange straight from the sky.
  await eyedropBrushColorViaUi(tester, _cloudUndersideSample);
  for (final _CloudBand band in _cloudBodies) {
    await setBrushSizeViaSlider(tester, band.size * _cloudUndersideSizeRatio);
    await paintCanvasStroke(
      tester,
      _wavePoints(
        band.from + const Offset(0, _cloudUndersideDrop),
        band.to + const Offset(0, _cloudUndersideDrop),
        amplitude: band.amplitude,
      ),
    );
  }

  // Gold rims on the bands nearest the sun, in the gold of the sunset study
  // kept beside them.
  await openReferencePictureViaUi(tester, size: _studySize, draw: _drawSunsetStudy);
  await moveReferenceWindowViaUi(tester, canvasPoint: _studyWindowCorner);
  await makePaletteFromReferenceViaUi(tester, _studyPaletteName);
  await pickReferenceColorViaUi(tester, _studyGoldSample, expected: _studyGold);
  await setBrushSizeViaSlider(tester, _cloudRimSize);
  for (final _CloudBand band in _cloudBodies) {
    final Offset middle = Offset.lerp(band.from, band.to, AppVisual.half)!;
    if ((middle - _sunCenter).distance > _cloudRimReach) {
      continue;
    }
    await paintCanvasStroke(
      tester,
      _wavePoints(
        band.from + const Offset(0, _cloudRimDrop),
        band.to + const Offset(0, _cloudRimDrop),
        amplitude: band.amplitude,
      ),
    );
  }

  await closeReferencePictureViaUi(tester);

  // Blend: smudge each band downwind. More than the history cap of smudge
  // gestures lands on this layer, so it also exercises history compaction.
  await selectToolByKey(tester, Keys.toolSmudge);
  await setBrushSizeViaSlider(tester, _cloudSmudgeSize);
  await setBrushIntensityViaSlider(tester, _cloudSmudgeIntensity);
  for (final _CloudBand band in _cloudBodies) {
    final Offset start = Offset.lerp(band.from, band.to, AppVisual.half)!;
    await paintCanvasStroke(
      tester,
      _wavePoints(
        start,
        start + const Offset(_cloudSmudgeLength, -_cloudSmudgeLift),
        amplitude: _cloudSmudgeLift,
        samples: _waveSamples ~/ AppMath.pair,
      ),
    );
  }

  // Push the far-left clouds back by painting the Blur effect as a brush.
  await armEffectBrushViaUi(tester, SelectionEffect.blur, strength: _cloudBlurIntensity, brushSize: _cloudBlurSize);
  for (final List<Offset> stroke in _cloudBlurStrokes) {
    await paintCanvasStroke(tester, stroke);
  }
  await disarmEffectBrushViaUi(tester);
}
