import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/ruler_end.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/models/ruler_stroke_lock.dart';

const Size _viewSize = Size(1200, 800);
const double _tolerance = 1e-9;

/// The length a ruler laid across [_viewSize] gets.
const double _placedLength = 800 * AppDrawingAssist.rulerLengthViewFraction;

/// Half the ruler's thickness in canvas pixels at zoom 1.
const double _halfThickness = AppDrawingAssist.rulerThicknessScreen / 2;

void main() {
  late RulerModel model;

  setUp(() => model = RulerModel());
  tearDown(() => model.dispose());

  /// Turns the ruler on and settles its placement in [_viewSize] seen through
  /// [viewport].
  void placeRuler({ViewportTransform? viewport}) {
    model.setEnabled(true);
    model.resolvePlacement(viewSize: _viewSize, viewport: viewport ?? ViewportTransform.identity());
  }

  void expectOffset(Offset? actual, Offset expected) {
    expect(actual, isNotNull);
    expect(actual!.dx, closeTo(expected.dx, _tolerance));
    expect(actual.dy, closeTo(expected.dy, _tolerance));
  }

  group('turning on and placement', () {
    test('starts off and unplaced', () {
      expect(model.enabled, isFalse);
      expect(model.center, isNull);
      expect(model.isPlacementPending, isFalse);
      expect(model.endOn(RulerEnd.start, 1), isNull);
    });

    test('turning on waits for the guide to place it; turning off cancels that', () {
      int notifications = 0;
      model.addListener(() => notifications++);
      model.setEnabled(true);
      expect(model.isPlacementPending, isTrue);
      model.setEnabled(true);
      expect(notifications, 1, reason: 'no change, no notification');
      model.setEnabled(false);
      expect(model.isPlacementPending, isFalse);
    });

    test('is laid level across the middle of the view, sized to the view', () {
      final ViewportTransform viewport = ViewportTransform(offset: const Offset(40, -30), scale: 2, rotation: 0.4);
      placeRuler(viewport: viewport);
      expect(model.isPlacementPending, isFalse);
      expectOffset(model.center, viewport.toCanvas(_viewSize.center(Offset.zero)));
      expect(model.angle, 0);
      expect(model.lengthScreen, closeTo(_placedLength, _tolerance));
    });

    test('its length stays within the supported range', () {
      model.setEnabled(true);
      model.resolvePlacement(viewSize: const Size(100, 100), viewport: ViewportTransform.identity());
      expect(model.lengthScreen, AppDrawingAssist.rulerLengthMinScreen);
      model.recenter();
      model.resolvePlacement(viewSize: const Size(4000, 4000), viewport: ViewportTransform.identity());
      expect(model.lengthScreen, AppDrawingAssist.rulerLengthMaxScreen);
    });

    test('turning it back on keeps it where it was while it is on screen', () {
      placeRuler();
      model.moveCenter(const Offset(100, 100));
      model.setAngle(1);
      model.setEnabled(false);
      placeRuler();
      expect(model.center, const Offset(100, 100));
      expect(model.angle, 1);
    });

    test('turning it back on brings it into view when it is off screen', () {
      placeRuler();
      model.moveCenter(const Offset(-500, 100));
      model.setEnabled(false);
      placeRuler();
      expectOffset(model.center, _viewSize.center(Offset.zero));
    });

    test('recentring lays it level in the middle of the view', () {
      placeRuler();
      model.moveCenter(const Offset(100, 100));
      model.setAngle(1);
      model.recenter();
      expect(model.isPlacementPending, isTrue);
      model.resolvePlacement(viewSize: _viewSize, viewport: ViewportTransform.identity());
      expectOffset(model.center, _viewSize.center(Offset.zero));
      expect(model.angle, 0);
    });

    test('beside a panel it is laid, and must be, in the part in view', () {
      const Offset origin = Offset(200, 0);
      void place() {
        model.setEnabled(true);
        model.resolvePlacement(viewSize: _viewSize, viewOrigin: origin, viewport: ViewportTransform.identity());
      }

      final Offset middle = (origin & _viewSize).center;
      place();
      expectOffset(model.center, middle);
      // Under the panel is not in view.
      model.moveCenter(const Offset(100, 100));
      model.setEnabled(false);
      place();
      expectOffset(model.center, middle);
    });

    test('settling with nothing pending changes nothing', () {
      int notifications = 0;
      model.addListener(() => notifications++);
      model.resolvePlacement(viewSize: _viewSize, viewport: ViewportTransform.identity());
      expect(model.center, isNull);
      expect(notifications, 0);
    });
  });

  group('moving and turning', () {
    setUp(placeRuler);

    test('moving to the same centre does not notify', () {
      int notifications = 0;
      model.addListener(() => notifications++);
      model.moveCenter(model.center!);
      expect(notifications, 0);
    });

    test('angles are normalized to one turn and read like a protractor', () {
      model.setAngle(-math.pi / 6);
      expect(model.angle, closeTo(math.pi * 11 / 6, _tolerance));
      expect(model.protractorDegrees, closeTo(30, _tolerance));
      expect(model.protractorWholeDegrees, 30);

      model.setAngle(math.pi / 6);
      expect(model.protractorWholeDegrees, 150, reason: 'clockwise on screen reads as the obtuse angle');

      model.setProtractorDegrees(179.8);
      expect(model.protractorWholeDegrees, 0, reason: 'a ruler reads the same from either end');
    });

    test('setting the same angle does not notify', () {
      model.setAngle(1);
      int notifications = 0;
      model.addListener(() => notifications++);
      model.setAngle(1 + math.pi * 2);
      expect(notifications, 0);
    });

    test('double-tap levelling makes it level, then plumb', () {
      model.setProtractorDegrees(30);
      model.toggleLevel();
      expect(model.protractorWholeDegrees, 0);
      model.toggleLevel();
      expect(model.protractorWholeDegrees, 90);
      model.toggleLevel();
      expect(model.protractorWholeDegrees, 0);
    });

    test('its ends sit half its on-screen length from the centre', () {
      model.moveCenter(const Offset(100, 100));
      const double scale = 2;
      final double half = model.lengthScreen / 2 / scale;
      expectOffset(model.endOn(RulerEnd.start, scale), Offset(100 - half, 100));
      expectOffset(model.endOn(RulerEnd.end, scale), Offset(100 + half, 100));
      expect(RulerEnd.start.opposite, RulerEnd.end);
      expect(RulerEnd.end.opposite, RulerEnd.start);
    });

    test('a grip swings it around the far end', () {
      const double scale = 1;
      final Offset pivot = model.endOn(RulerEnd.start, scale)!;
      final double angle = -38 * math.pi / 180;
      model.turnAbout(
        pivot,
        grabbed: RulerEnd.end,
        toward: pivot + Offset.fromDirection(angle, 50),
        scale: scale,
      );
      expect(model.protractorDegrees, closeTo(38, 1e-6));
      expectOffset(model.endOn(RulerEnd.start, scale), pivot);
    });

    test('the start grip swings it around the end grip', () {
      const double scale = 2;
      final Offset pivot = model.endOn(RulerEnd.end, scale)!;
      model.turnAbout(
        pivot,
        grabbed: RulerEnd.start,
        toward: pivot + Offset.fromDirection(math.pi / 2 + 0.3, 80),
        scale: scale,
      );
      expectOffset(model.endOn(RulerEnd.end, scale), pivot);
      expect(model.angle, closeTo(math.pi * 3 / 2 + 0.3, 1e-6));
    });

    test('a swing snaps to 15° steps when close, and only then', () {
      final Offset pivot = model.endOn(RulerEnd.start, 1)!;
      model.turnAbout(pivot, grabbed: RulerEnd.end, toward: pivot + Offset.fromDirection(-0.79, 50), scale: 1);
      expect(model.angle, closeTo(math.pi * 7 / 4, _tolerance), reason: '-45.3° snaps to -45°');
      model.turnAbout(pivot, grabbed: RulerEnd.end, toward: pivot + Offset.fromDirection(-0.70, 50), scale: 1);
      expect(model.protractorDegrees, closeTo(0.70 * 180 / math.pi, 1e-6), reason: '40.1° is left alone');
    });

    test('a swing onto the pivot itself is ignored', () {
      final Offset pivot = model.endOn(RulerEnd.start, 1)!;
      final Offset center = model.center!;
      model.turnAbout(pivot, grabbed: RulerEnd.end, toward: pivot, scale: 1);
      expect(model.center, center);
    });

    test('an unplaced ruler ignores swings', () {
      final RulerModel unplaced = RulerModel();
      addTearDown(unplaced.dispose);
      unplaced.turnAbout(Offset.zero, grabbed: RulerEnd.end, toward: const Offset(10, 10), scale: 1);
      expect(unplaced.center, isNull);
    });
  });

  group('stroke locks', () {
    test('a ruler that is off, unplaced or awaiting placement locks nothing', () {
      expect(model.strokeLockAt(Offset.zero, scale: 1), isNull);
      model.setEnabled(true);
      expect(model.strokeLockAt(Offset.zero, scale: 1), isNull, reason: 'placement pending');
      model.resolvePlacement(viewSize: _viewSize, viewport: ViewportTransform.identity());
      model.setEnabled(false);
      expect(model.strokeLockAt(model.center!, scale: 1), isNull);
    });

    test('a stroke started beside an edge locks onto that edge', () {
      placeRuler();
      final Offset center = model.center!;

      final RulerStrokeLock below = model.strokeLockAt(center + const Offset(40, _halfThickness + 10), scale: 1)!;
      expectOffset(below.project(center + const Offset(500, 70)), center + const Offset(500, _halfThickness));

      final RulerStrokeLock above = model.strokeLockAt(center + const Offset(-40, -_halfThickness - 10), scale: 1)!;
      expectOffset(above.project(center + const Offset(-90, -3)), center + const Offset(-90, -_halfThickness));
    });

    test('a stroke started too far away or past the ends draws freely', () {
      placeRuler();
      final Offset center = model.center!;
      const double reach = _halfThickness + AppDrawingAssist.rulerSnapDistanceScreen;
      expect(model.strokeLockAt(center + const Offset(0, reach + 1), scale: 1), isNull);
      expect(model.strokeLockAt(center + const Offset(0, reach - 1), scale: 1), isNotNull);
      final double pastEnd = _placedLength / 2 + _halfThickness + 1;
      expect(model.strokeLockAt(center + Offset(pastEnd, _halfThickness + 4), scale: 1), isNull);
    });

    test('distances are screen pixels, so zooming in narrows the reach in canvas pixels', () {
      placeRuler();
      final Offset center = model.center!;
      const double scale = 4;
      const double reach = (_halfThickness + AppDrawingAssist.rulerSnapDistanceScreen) / scale;
      expect(model.strokeLockAt(center + const Offset(0, reach + 1), scale: scale), isNull);
      final RulerStrokeLock lock = model.strokeLockAt(center + const Offset(0, reach - 1), scale: scale)!;
      expectOffset(lock.project(center + const Offset(20, 50)), center + const Offset(20, _halfThickness / scale));
    });

    test('a turned ruler locks along its own direction', () {
      placeRuler();
      model.setProtractorDegrees(90);
      final Offset center = model.center!;
      final RulerStrokeLock lock = model.strokeLockAt(center + const Offset(_halfThickness + 5, 30), scale: 1)!;
      final Offset projected = lock.project(center + const Offset(80, -200));
      expect(projected.dx, closeTo(center.dx + _halfThickness, 1e-6));
      expect(projected.dy, closeTo(center.dy - 200, 1e-6));
    });
  });
}
