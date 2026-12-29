import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:fpaint/constants/constants.dart';

/// Angle of the first ring slot: straight up, so the ring reads like a clock.
const double _firstSlotAngle = -math.pi / AppMath.pair;

/// Angle between neighboring slots of an outer sub-ring.
const double _submenuStep = AppLayout.quickMenuSubmenuSpacing / AppLayout.quickMenuOuterRingRadius;

/// Distance from the centre beyond which a still-pressed pointer points at a
/// ring slot. Inside it (puck and color swatches) nothing is highlighted, so a
/// hold-and-release without moving leaves the menu open for taps.
const double quickMenuFlickRadius = AppLayout.quickMenuColorRadius + AppLayout.quickMenuSwatchSize;

/// Screen-space centre of ring slot [index] of [count] around [center],
/// running clockwise from the top.
Offset quickMenuSlotCenter({
  required Offset center,
  required int index,
  required int count,
  double radius = AppLayout.quickMenuRingRadius,
}) {
  final double angle = _firstSlotAngle + index * _slotSweep(count);
  return center + Offset(math.cos(angle), math.sin(angle)) * radius;
}

/// Screen-space centre of outer sub-ring slot [index] of [count], fanned
/// along the outer ring around inner slot [parentIndex] of [parentCount], so
/// the sub-ring opens right beside the slot that expanded it.
Offset quickMenuSubmenuSlotCenter({
  required Offset center,
  required int parentIndex,
  required int parentCount,
  required int index,
  required int count,
}) {
  final double angle =
      _firstSlotAngle +
      parentIndex * _slotSweep(parentCount) +
      (index - (count - AppMath.one) / AppMath.pair) * _submenuStep;
  return center + Offset(math.cos(angle), math.sin(angle)) * AppLayout.quickMenuOuterRingRadius;
}

/// The ring slot [point] points at from [center], or null while [point] is
/// still inside [quickMenuFlickRadius].
///
/// Only the direction matters past that radius, so a quick flick picks a slot
/// without the pointer having to land on its button.
int? quickMenuSlotAt({
  required Offset center,
  required Offset point,
  required int count,
}) {
  final Offset delta = point - center;
  if (count <= AppMath.zero || delta.distance < quickMenuFlickRadius) {
    return null;
  }

  final double sweep = _slotSweep(count);
  // Shift by half a sweep so each slot owns the wedge centred on it.
  final double angleFromFirst = math.atan2(delta.dy, delta.dx) - _firstSlotAngle + sweep / AppMath.pair;
  // Dart's % is non-negative for a positive divisor, so this wraps into [0, 2π).
  final double normalized = angleFromFirst % AppMath.radiansPerFullTurn;
  return normalized ~/ sweep % count;
}

/// The outer sub-ring slot [point] points at from [center], or null while
/// [point] is still nearer the inner ring, or to one side of the fan.
///
/// The slots are laid out as [quickMenuSubmenuSlotCenter] places them.
int? quickMenuSubmenuSlotAt({
  required Offset center,
  required Offset point,
  required int parentIndex,
  required int parentCount,
  required int count,
}) {
  const double nearestRadius = (AppLayout.quickMenuRingRadius + AppLayout.quickMenuOuterRingRadius) / AppMath.pair;
  final Offset delta = point - center;
  if (count <= AppMath.zero || delta.distance < nearestRadius) {
    return null;
  }
  final double parentAngle = _firstSlotAngle + parentIndex * _slotSweep(parentCount);
  // Measured from the start of the first slot's wedge, wrapped into [0, 2π).
  final double angle = math.atan2(delta.dy, delta.dx) - parentAngle + count * _submenuStep / AppMath.pair;
  final int slot = angle % AppMath.radiansPerFullTurn ~/ _submenuStep;
  return slot < count ? slot : null;
}

/// Moves [anchor] just far enough that the whole menu, including an expanded
/// sub-ring, stays inside [viewport]; a viewport too small for it centres it.
///
/// [clearArea] is the part of the viewport no panel or toolbar covers. The menu
/// stays inside it too, or as far inside as the viewport allows.
Offset clampQuickMenuAnchor(Offset anchor, Size viewport, {Rect? clearArea}) {
  final Offset clear = clearArea == null ? anchor : _clampInside(anchor, clearArea);
  return _clampInside(clear, Offset.zero & viewport);
}

Offset _clampInside(Offset anchor, Rect area) {
  return Offset(
    _clampAxis(anchor.dx, area.left, area.right),
    _clampAxis(anchor.dy, area.top, area.bottom),
  );
}

double _clampAxis(double value, double start, double end) {
  const double margin = AppLayout.quickMenuReach;
  if (end - start <= margin * AppMath.pair) {
    return (start + end) / AppMath.pair;
  }
  return value.clamp(start + margin, end - margin);
}

double _slotSweep(int count) => AppMath.radiansPerFullTurn / count;
