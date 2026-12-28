import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/symmetry_model.dart';

const Size _canvas = Size(200, 100);

void main() {
  late SymmetryModel model;
  late int notifications;

  setUp(() {
    model = SymmetryModel();
    notifications = 0;
    model.addListener(() => notifications++);
  });

  tearDown(() => model.dispose());

  test('starts off, vertical, centred and upright', () {
    expect(model.enabled, isFalse);
    expect(model.mode, SymmetryMode.vertical);
    expect(model.radialSegments, AppDrawingAssist.symmetryRadialSegmentsDefault);
    expect(model.radialMirror, AppDrawingAssist.symmetryRadialMirrorDefault);
    expect(model.centerOn(_canvas), const Offset(100, 50));
    expect(model.angle, 0);
    expect(model.strokeSymmetryFor(_canvas), isNull);
  });

  test('picking a mode turns symmetry on, once', () {
    model.setMode(SymmetryMode.radial);
    expect(model.enabled, isTrue);
    expect(model.mode, SymmetryMode.radial);
    model.setMode(SymmetryMode.radial);
    expect(notifications, 1);
  });

  test('turning symmetry off keeps the mode for next time', () {
    model.setMode(SymmetryMode.both);
    model.setEnabled(false);
    model.setEnabled(false);
    expect(model.enabled, isFalse);
    expect(model.mode, SymmetryMode.both);
    expect(notifications, 2);
    model.setEnabled(true);
    expect(model.strokeSymmetryFor(_canvas)!.copies, hasLength(3));
  });

  test('radial segments are clamped to the supported range', () {
    model.setRadialSegments(AppDrawingAssist.symmetryRadialSegmentsMax + 10);
    expect(model.radialSegments, AppDrawingAssist.symmetryRadialSegmentsMax);
    model.setRadialSegments(0);
    expect(model.radialSegments, AppDrawingAssist.symmetryRadialSegmentsMin);
    model.setRadialSegments(AppDrawingAssist.symmetryRadialSegmentsMin);
    expect(notifications, 2);
  });

  test('the radial mirror switch changes the copies', () {
    model.setMode(SymmetryMode.radial);
    model.setRadialSegments(4);
    expect(model.strokeSymmetryFor(_canvas)!.copies, hasLength(7));
    model.setRadialMirror(false);
    model.setRadialMirror(false);
    expect(model.strokeSymmetryFor(_canvas)!.copies, hasLength(3));
  });

  test('the centre moves as a canvas fraction and stays on the canvas', () {
    model.moveCenter(const Offset(50, 25), _canvas);
    expect(model.centerOn(const Size(400, 400)), const Offset(100, 100));
    model.moveCenter(const Offset(-40, 500), _canvas);
    expect(model.centerOn(const Size(400, 400)), const Offset(0, 400));
    model.moveCenter(const Offset(-40, 500), _canvas);
    model.moveCenter(const Offset(10, 10), Size.zero);
    expect(notifications, 2);
  });

  test('the angle is kept within one turn and resets with the axis', () {
    model.setAngle(-math.pi / 2);
    expect(model.angle, closeTo(math.pi * 1.5, 1e-9));
    model.setAngle(-math.pi / 2);
    model.moveCenter(Offset.zero, _canvas);
    model.resetAxis();
    expect(model.angle, 0);
    expect(model.centerOn(_canvas), const Offset(100, 50));
    model.resetAxis();
    expect(notifications, 3);
  });

  test('a stroke started while on mirrors around the current centre', () {
    model.setMode(SymmetryMode.vertical);
    model.moveCenter(const Offset(60, 50), _canvas);
    final StrokeSymmetry symmetry = model.strokeSymmetryFor(_canvas)!;
    expect(symmetry.pointsForEachCopy(const <Offset>[Offset(40, 10)]).last.single.dx, closeTo(80, 1e-9));
  });

  group('snapSymmetryAngle', () {
    double degrees(double value) => value * math.pi / 180;

    test('locks onto a nearby 45° step', () {
      expect(snapSymmetryAngle(degrees(43)), closeTo(degrees(45), 1e-9));
      expect(snapSymmetryAngle(degrees(-2)), closeTo(0, 1e-9));
    });

    test('locks on at the tolerance boundary', () {
      final double boundary =
          AppDrawingAssist.symmetryAngleSnapDegrees + AppDrawingAssist.symmetryAngleSnapToleranceDegrees;
      expect(snapSymmetryAngle(degrees(boundary)), closeTo(degrees(45), 1e-9));
    });

    test('leaves other angles alone', () {
      expect(snapSymmetryAngle(degrees(30)), degrees(30));
    });
  });
}
