import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/quick_menu_geometry.dart';

const Offset _center = Offset(400, 300);
const int _slotCount = 8;
const double _farDistance = AppLayout.quickMenuRingRadius;
const double _positionTolerance = 0.001;
const Size _viewport = Size(800, 600);
const double _reach = AppLayout.quickMenuReach;

void main() {
  group('quickMenuSlotCenter', () {
    test('places the first slot straight above the centre', () {
      final Offset first = quickMenuSlotCenter(center: _center, index: 0, count: _slotCount);

      expect(first.dx, closeTo(_center.dx, _positionTolerance));
      expect(first.dy, closeTo(_center.dy - AppLayout.quickMenuRingRadius, _positionTolerance));
    });

    test('runs clockwise: a quarter of the ring lands to the right', () {
      final Offset quarter = quickMenuSlotCenter(center: _center, index: _slotCount ~/ 4, count: _slotCount);

      expect(quarter.dx, closeTo(_center.dx + AppLayout.quickMenuRingRadius, _positionTolerance));
      expect(quarter.dy, closeTo(_center.dy, _positionTolerance));
    });

    test('honours a custom radius', () {
      final Offset first = quickMenuSlotCenter(
        center: _center,
        index: 0,
        count: _slotCount,
        radius: AppLayout.quickMenuColorRadius,
      );

      expect((first - _center).distance, closeTo(AppLayout.quickMenuColorRadius, _positionTolerance));
    });
  });

  group('quickMenuSlotAt', () {
    test('picks nothing inside the flick radius', () {
      expect(quickMenuSlotAt(center: _center, point: _center, count: _slotCount), isNull);
      expect(
        quickMenuSlotAt(
          center: _center,
          point: _center + const Offset(0, -quickMenuFlickRadius / 2),
          count: _slotCount,
        ),
        isNull,
      );
    });

    test('maps each direction to the slot drawn there', () {
      for (int index = 0; index < _slotCount; index++) {
        final Offset slotCenter = quickMenuSlotCenter(
          center: _center,
          index: index,
          count: _slotCount,
          radius: _farDistance,
        );
        expect(quickMenuSlotAt(center: _center, point: slotCenter, count: _slotCount), index);
      }
    });

    test('only the direction matters past the flick radius', () {
      final Offset farAbove = _center + const Offset(0, -_farDistance * 3);

      expect(quickMenuSlotAt(center: _center, point: farAbove, count: _slotCount), 0);
    });

    test('a point just left of straight up still belongs to the first slot', () {
      final Offset slightlyLeft = _center + const Offset(-1, -_farDistance);

      expect(quickMenuSlotAt(center: _center, point: slightlyLeft, count: _slotCount), 0);
    });

    test('returns null for an empty ring', () {
      expect(quickMenuSlotAt(center: _center, point: _center + const Offset(0, -_farDistance), count: 0), isNull);
    });
  });

  group('quickMenuSubmenuSlotAt', () {
    int? slotAt(Offset point, {int count = 3}) => quickMenuSubmenuSlotAt(
      center: _center,
      point: point,
      parentIndex: 5,
      parentCount: _slotCount,
      count: count,
    );

    test('maps each point of the fan to the slot drawn there, wherever its parent sits', () {
      for (int parentIndex = 0; parentIndex < _slotCount; parentIndex++) {
        for (int index = 0; index < 4; index++) {
          final Offset slotCenter = quickMenuSubmenuSlotCenter(
            center: _center,
            parentIndex: parentIndex,
            parentCount: _slotCount,
            index: index,
            count: 4,
          );
          expect(
            quickMenuSubmenuSlotAt(
              center: _center,
              point: slotCenter,
              parentIndex: parentIndex,
              parentCount: _slotCount,
              count: 4,
            ),
            index,
          );
        }
      }
    });

    test('picks nothing near the inner ring, beside the fan, or in an empty ring', () {
      final Offset parent = quickMenuSlotCenter(center: _center, index: 5, count: _slotCount);
      final Offset outside = _center + (parent - _center) * 2;
      expect(slotAt(parent), isNull);
      expect(slotAt(outside), 1);
      expect(slotAt(outside, count: 0), isNull);
      expect(slotAt(_center - (parent - _center) * 2), isNull, reason: 'the opposite side');
    });
  });

  group('quickMenuSubmenuSlotCenter', () {
    test('sits on the outer ring', () {
      final Offset slot = quickMenuSubmenuSlotCenter(
        center: _center,
        parentIndex: 3,
        parentCount: _slotCount,
        index: 0,
        count: 2,
      );

      expect((slot - _center).distance, closeTo(AppLayout.quickMenuOuterRingRadius, _positionTolerance));
    });

    test('a single item lines up with its parent slot', () {
      final Offset parent = quickMenuSlotCenter(center: _center, index: 2, count: _slotCount);
      final Offset item = quickMenuSubmenuSlotCenter(
        center: _center,
        parentIndex: 2,
        parentCount: _slotCount,
        index: 0,
        count: 1,
      );
      final Offset parentDirection = (parent - _center) / AppLayout.quickMenuRingRadius;
      final Offset itemDirection = (item - _center) / AppLayout.quickMenuOuterRingRadius;

      expect(itemDirection.dx, closeTo(parentDirection.dx, _positionTolerance));
      expect(itemDirection.dy, closeTo(parentDirection.dy, _positionTolerance));
    });

    test('neighbouring items are the submenu spacing apart along the arc', () {
      Offset item(int index) => quickMenuSubmenuSlotCenter(
        center: _center,
        parentIndex: 0,
        parentCount: _slotCount,
        index: index,
        count: 5,
      );

      // Chord length for a small arc is just under the arc length.
      expect((item(1) - item(0)).distance, closeTo(AppLayout.quickMenuSubmenuSpacing, 1));
    });
  });

  group('clampQuickMenuAnchor', () {
    test('leaves an anchor with room around it untouched', () {
      expect(clampQuickMenuAnchor(_center, _viewport), _center);
    });

    test('pulls an anchor near the corner in so even an expanded sub-ring is visible', () {
      final Offset clamped = clampQuickMenuAnchor(Offset.zero, _viewport);

      expect(clamped, const Offset(_reach, _reach));
    });

    test('centres the menu when the viewport is smaller than the disc', () {
      const Size tiny = Size(100, 100);

      expect(clampQuickMenuAnchor(Offset.zero, tiny), const Offset(50, 50));
    });

    test('keeps clear of what floats over the canvas, then of the viewport edges', () {
      const Size viewport = Size(1000, 1000);
      const Rect clear = Rect.fromLTRB(400, 60, 1000, 1000);
      expect(
        clampQuickMenuAnchor(Offset.zero, viewport, clearArea: clear),
        clear.topLeft + const Offset(_reach, _reach),
      );

      // Too little room beside the panel: against the far edge, never past it.
      const Rect narrow = Rect.fromLTRB(700, 0, 1000, 1000);
      expect(clampQuickMenuAnchor(Offset.zero, viewport, clearArea: narrow).dx, viewport.width - _reach);
    });
  });
}
