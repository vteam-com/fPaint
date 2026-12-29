// ignore: fcheck_one_class_per_file
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/worker_isolate.dart';
import 'package:fpaint/providers/fill_expander.dart';
import 'package:fpaint/providers/fill_gap_closer.dart';
import 'package:fpaint/providers/fill_mask.dart';

/// Represents a region in an image, defined by its bounding box and a path.
class Region {
  double left = double.infinity;
  double top = double.infinity;

  /// Gets the offset of the region, which is the top-left corner of its bounding box.
  Offset get offset => Offset(left, top);

  /// The path that defines the shape of the region.
  Path path = Path();
}

/// Represents a point in a 2D space with integer coordinates.
class Point {
  Point(this.x, this.y);

  /// The x-coordinate of the point.
  int x;

  /// The y-coordinate of the point.
  int y;
}

/// Work package passed to the flood-fill isolate worker.
class _FloodFillTaskInput {
  const _FloodFillTaskInput({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.tolerance,
    required this.closeGap,
    required this.expand,
    required this.pixelData,
  });

  final int x;
  final int y;
  final int width;
  final int height;
  final int tolerance;

  /// Widest gap to close and distance to grow, in pixels of the raster.
  final int closeGap;
  final int expand;
  final TransferableBytes pixelData;
}

/// Compact flood-fill worker output containing horizontal runs.
class _FloodFillTaskOutput {
  const _FloodFillTaskOutput({
    required this.runs,
    required this.left,
    required this.top,
    required this.hasRegion,
  });

  final Int32List runs;
  final int left;
  final int top;
  final bool hasRegion;
}

/// Immutable run interval for one raster row.
class _RunSegment {
  const _RunSegment({
    required this.startX,
    required this.endXExclusive,
  });

  final int startX;
  final int endXExclusive;
}

/// Integer grid point used while tracing flood-fill contours.
class _GridPoint {
  const _GridPoint(this.x, this.y);

  final int x;
  final int y;

  @override
  bool operator ==(Object other) {
    return other is _GridPoint && other.x == x && other.y == y;
  }

  @override
  int get hashCode => Object.hash(x, y);
}

/// Directed boundary segment for one contour edge.
class _BoundarySegment {
  const _BoundarySegment({
    required this.start,
    required this.end,
  });

  final _GridPoint start;
  final _GridPoint end;
}

class _SpanStack {
  _SpanStack() : _capacity = AppFloodFill.initialSpanStackCapacity {
    _x = Int32List(_capacity);
    _y = Int32List(_capacity);
  }

  late Int32List _x;
  late Int32List _y;
  int _size = AppMath.zero;
  int _capacity;

  /// Returns true when no spans remain to process.
  bool get isEmpty => _size == AppMath.zero;

  /// Pushes a candidate pixel coordinate onto the span stack.
  void push(int x, int y) {
    if (_size >= _capacity) {
      _grow();
    }
    _x[_size] = x;
    _y[_size] = y;
    _size += AppMath.one;
  }

  /// Pops the most recently pushed candidate coordinate.
  Point pop() {
    _size -= AppMath.one;
    return Point(_x[_size], _y[_size]);
  }

  /// Doubles stack capacity while preserving existing span entries.
  void _grow() {
    final int nextCapacity = _capacity * AppMath.pair;
    final Int32List nextX = Int32List(nextCapacity);
    final Int32List nextY = Int32List(nextCapacity);
    nextX.setRange(AppMath.zero, _capacity, _x);
    nextY.setRange(AppMath.zero, _capacity, _y);
    _x = nextX;
    _y = nextY;
    _capacity = nextCapacity;
  }
}

class _RunBuffer {
  _RunBuffer() : _capacity = AppFloodFill.initialRunCapacity {
    _runs = Int32List(_capacity * AppFloodFill.runStride);
  }

  late Int32List _runs;
  int _size = AppMath.zero;
  int _capacity;

  /// Appends one horizontal run triple: y, startX, endX.
  void add(int y, int startX, int endX) {
    if (_size >= _capacity) {
      _grow();
    }

    final int base = _size * AppFloodFill.runStride;
    _runs[base] = y;
    _runs[base + AppFloodFill.runFieldStartX] = startX;
    _runs[base + AppFloodFill.runFieldEndX] = endX;
    _size += AppMath.one;
  }

  /// Returns a tightly-sized run list containing only populated entries.
  Int32List toTrimmedList() {
    return Int32List.fromList(
      _runs.sublist(AppMath.zero, _size * AppFloodFill.runStride),
    );
  }

  /// Doubles run capacity while preserving existing run triples.
  void _grow() {
    final int nextCapacity = _capacity * AppMath.pair;
    final Int32List next = Int32List(nextCapacity * AppFloodFill.runStride);
    next.setRange(
      AppMath.zero,
      _capacity * AppFloodFill.runStride,
      _runs,
    );
    _runs = next;
    _capacity = nextCapacity;
  }
}

/// The pixels one flood fill reads and the ones it has already taken.
///
/// Pixels are addressed by key (`y * width + x`). The one place that decides
/// whether a pixel belongs to the fill, so every scan direction agrees.
class _FloodFillScan {
  _FloodFillScan({
    required this.pixels,
    required this.width,
    required int seedKey,
    required this.tolerance,
    required this.visited,
  }) : targetRed = pixels[seedKey * AppMath.bytesPerPixel + AppMath.rgbChannelRed],
       targetGreen = pixels[seedKey * AppMath.bytesPerPixel + AppMath.rgbChannelGreen],
       targetBlue = pixels[seedKey * AppMath.bytesPerPixel + AppMath.rgbChannelBlue],
       targetAlpha = pixels[seedKey * AppMath.bytesPerPixel + AppMath.rgbChannelAlpha];

  final Uint8List pixels;

  /// Pixels waiting to be scanned, one per span found.
  final _SpanStack spanStack = _SpanStack();
  final int targetAlpha;
  final int targetBlue;
  final int targetGreen;
  final int targetRed;

  /// Largest difference from the seed colour allowed in each channel (0–255).
  final int tolerance;
  final Uint8List visited;
  final int width;

  /// Whether the pixel at [key] is not taken yet and close enough to the seed
  /// colour. Inlined: it runs several times for every pixel of the fill.
  @pragma('vm:prefer-inline')
  bool isFillable(int key) {
    if (visited[key] == AppFloodFill.visitedMarker) {
      return false;
    }
    final int index = key * AppMath.bytesPerPixel;
    return (pixels[index + AppMath.rgbChannelRed] - targetRed).abs() <= tolerance &&
        (pixels[index + AppMath.rgbChannelGreen] - targetGreen).abs() <= tolerance &&
        (pixels[index + AppMath.rgbChannelBlue] - targetBlue).abs() <= tolerance &&
        (pixels[index + AppMath.rgbChannelAlpha] - targetAlpha).abs() <= tolerance;
  }

  /// Takes every pixel from [firstKey] through [lastKey], both on one row.
  void markVisited(int firstKey, int lastKey) {
    visited.fillRange(firstKey, lastKey + AppMath.one, AppFloodFill.visitedMarker);
  }

  /// Pushes the first pixel of each fillable span of [row] between the [left]
  /// and [right] columns.
  void pushSpans(int row, int left, int right) {
    final int lastKey = row * width + right;
    int key = row * width + left;
    while (key <= lastKey) {
      if (isFillable(key)) {
        spanStack.push(key - row * width, row);
        do {
          key += AppFloodFill.columnPixelWidth;
        } while (key <= lastKey && isFillable(key));
      }
      // The pixel that ended the span is already known not to be fillable.
      key += AppFloodFill.columnPixelWidth;
    }
  }
}

/// Executes scan line flood-fill and returns compact horizontal run output.
_FloodFillTaskOutput _runFloodFillTask(_FloodFillTaskInput input) {
  final Uint8List pixels = input.pixelData.materialize();
  final int width = input.width;
  final int height = input.height;
  final int x = input.x;
  final int y = input.y;

  if (x < AppMath.zero || x >= width || y < AppMath.zero || y >= height) {
    return _FloodFillTaskOutput(
      runs: Int32List(0),
      left: AppMath.zero,
      top: AppMath.zero,
      hasRegion: false,
    );
  }

  final _FloodFillScan scan = _FloodFillScan(
    pixels: pixels,
    width: width,
    seedKey: y * width + x,
    tolerance: (AppLimits.rgbChannelMax * input.tolerance) ~/ AppFloodFill.toleranceDenominatorPercent,
    visited: Uint8List(width * height),
  );
  final _RunBuffer runBuffer = _RunBuffer();

  int minX = width;
  int minY = height;
  int maxX = AppMath.zero;
  int maxY = AppMath.zero;
  bool hasRegion = false;

  scan.spanStack.push(x, y);

  // Only in-bounds pixels are ever pushed, so the popped ones need no check.
  while (!scan.spanStack.isEmpty) {
    final Point point = scan.spanStack.pop();
    final int py = point.y;
    final int rowBase = py * width;
    if (!scan.isFillable(rowBase + point.x)) {
      continue;
    }

    int left = point.x;
    while (left > AppMath.zero && scan.isFillable(rowBase + left - AppFloodFill.columnPixelWidth)) {
      left -= AppFloodFill.columnPixelWidth;
    }
    int right = point.x;
    while (right < width - AppFloodFill.columnPixelWidth &&
        scan.isFillable(rowBase + right + AppFloodFill.columnPixelWidth)) {
      right += AppFloodFill.columnPixelWidth;
    }
    scan.markVisited(rowBase + left, rowBase + right);

    if (py < minY) {
      minY = py;
    }
    if (left < minX) {
      minX = left;
    }
    if (py > maxY) {
      maxY = py;
    }
    if (right > maxX) {
      maxX = right;
    }
    hasRegion = true;
    runBuffer.add(py, left, right);

    final int rowAbove = py - AppFloodFill.rowPixelHeight;
    if (rowAbove >= AppMath.zero) {
      scan.pushSpans(rowAbove, left, right);
    }
    final int rowBelow = py + AppFloodFill.rowPixelHeight;
    if (rowBelow < height) {
      scan.pushSpans(rowBelow, left, right);
    }
  }

  if (!hasRegion) {
    return _FloodFillTaskOutput(
      runs: Int32List(0),
      left: AppMath.zero,
      top: AppMath.zero,
      hasRegion: false,
    );
  }

  if (input.closeGap == AppMath.zero && input.expand == AppMath.zero) {
    return _FloodFillTaskOutput(
      runs: runBuffer.toTrimmedList(),
      left: minX,
      top: minY,
      hasRegion: true,
    );
  }

  final FillMask mask = FillMask(
    cells: scan.visited,
    width: width,
    height: height,
    left: minX,
    top: minY,
    right: maxX,
    bottom: maxY,
  );
  if (input.closeGap > AppMath.zero) {
    FillGapCloser(mask, gap: input.closeGap).close(seedX: x, seedY: y);
  }
  if (input.expand > AppMath.zero) {
    FillExpander(mask, pixels, seedKey: y * width + x).expand(input.expand);
  }
  return _outputFromMask(mask);
}

/// Reads the horizontal runs of [mask] back, with the tight corner they need:
/// closing a gap can shrink the fill to a small part of its box.
_FloodFillTaskOutput _outputFromMask(FillMask mask) {
  final _RunBuffer runBuffer = _RunBuffer();
  int minX = mask.right;
  int minY = mask.bottom;
  for (int y = mask.top; y <= mask.bottom; y += AppMath.one) {
    final int rowBase = y * mask.width;
    int x = mask.left;
    while (x <= mask.right) {
      if (!mask.isInside(rowBase + x)) {
        x += AppMath.one;
        continue;
      }
      final int start = x;
      while (x < mask.right && mask.isInside(rowBase + x + AppMath.one)) {
        x += AppMath.one;
      }
      runBuffer.add(y, start, x);
      minX = min(minX, start);
      minY = min(minY, y);
      x += AppMath.one;
    }
  }
  return _FloodFillTaskOutput(
    runs: runBuffer.toTrimmedList(),
    left: minX,
    top: minY,
    hasRegion: true,
  );
}

/// Builds a normalized contour path from horizontal run triples.
Path _buildPathFromRuns({
  required Int32List runs,
  required int left,
  required int top,
}) {
  final SplayTreeMap<int, List<_RunSegment>> groupedRuns = _groupRunsByRow(runs);
  final List<_BoundarySegment> boundarySegments = _buildBoundarySegments(groupedRuns);
  return _traceBoundaryPath(
    segments: boundarySegments,
    left: left,
    top: top,
  );
}

/// Groups flood-fill runs by row and normalizes them into sorted intervals.
SplayTreeMap<int, List<_RunSegment>> _groupRunsByRow(Int32List runs) {
  final SplayTreeMap<int, List<_RunSegment>> groupedRuns = SplayTreeMap<int, List<_RunSegment>>();

  int i = AppMath.zero;
  while (i < runs.length) {
    final int y = runs[i];
    final int startX = runs[i + AppFloodFill.runFieldStartX];
    final int endXExclusive = runs[i + AppFloodFill.runFieldEndX] + AppMath.one;
    groupedRuns
        .putIfAbsent(y, () => <_RunSegment>[])
        .add(
          _RunSegment(
            startX: startX,
            endXExclusive: endXExclusive,
          ),
        );
    i += AppFloodFill.runStride;
  }

  for (final MapEntry<int, List<_RunSegment>> entry in groupedRuns.entries) {
    entry.value.sort((_RunSegment a, _RunSegment b) {
      final int startCompare = a.startX.compareTo(b.startX);
      if (startCompare != AppMath.zero) {
        return startCompare;
      }
      return a.endXExclusive.compareTo(b.endXExclusive);
    });
    final List<_RunSegment> normalizedRuns = _normalizeRowRuns(entry.value);
    entry.value
      ..clear()
      ..addAll(normalizedRuns);
  }

  return groupedRuns;
}

/// Merges overlapping or touching row intervals into maximal runs.
List<_RunSegment> _normalizeRowRuns(List<_RunSegment> sortedRuns) {
  if (sortedRuns.isEmpty) {
    return const <_RunSegment>[];
  }

  final List<_RunSegment> normalizedRuns = <_RunSegment>[];
  _RunSegment currentRun = sortedRuns.first;
  for (final _RunSegment run in sortedRuns.skip(AppMath.one)) {
    if (run.startX <= currentRun.endXExclusive) {
      currentRun = _RunSegment(
        startX: currentRun.startX,
        endXExclusive: currentRun.endXExclusive >= run.endXExclusive ? currentRun.endXExclusive : run.endXExclusive,
      );
      continue;
    }

    normalizedRuns.add(currentRun);
    currentRun = run;
  }
  normalizedRuns.add(currentRun);
  return normalizedRuns;
}

/// Builds directed contour segments without invoking path unions.
List<_BoundarySegment> _buildBoundarySegments(
  SplayTreeMap<int, List<_RunSegment>> groupedRuns,
) {
  final List<_BoundarySegment> segments = <_BoundarySegment>[];
  Map<int, int> activeLeftEdges = <int, int>{};
  Map<int, int> activeRightEdges = <int, int>{};
  List<_RunSegment> previousRuns = const <_RunSegment>[];
  int previousY = AppMath.zero;
  bool hasPreviousRow = false;

  for (final MapEntry<int, List<_RunSegment>> entry in groupedRuns.entries) {
    final int currentY = entry.key;
    final List<_RunSegment> currentRuns = entry.value;
    final bool isConsecutiveRow = hasPreviousRow && currentY == previousY + AppMath.one;

    if (!hasPreviousRow) {
      _emitExposedHorizontalSegments(
        baseRuns: currentRuns,
        overlapRuns: const <_RunSegment>[],
        y: currentY,
        isTopBoundary: true,
        segments: segments,
      );
    } else if (isConsecutiveRow) {
      _emitExposedHorizontalSegments(
        baseRuns: previousRuns,
        overlapRuns: currentRuns,
        y: previousY + AppMath.one,
        isTopBoundary: false,
        segments: segments,
      );
      _emitExposedHorizontalSegments(
        baseRuns: currentRuns,
        overlapRuns: previousRuns,
        y: currentY,
        isTopBoundary: true,
        segments: segments,
      );
    } else {
      _emitExposedHorizontalSegments(
        baseRuns: previousRuns,
        overlapRuns: const <_RunSegment>[],
        y: previousY + AppMath.one,
        isTopBoundary: false,
        segments: segments,
      );
      _closeActiveVerticalEdges(
        activeEdges: activeLeftEdges,
        endYExclusive: previousY + AppMath.one,
        isLeftBoundary: true,
        segments: segments,
      );
      _closeActiveVerticalEdges(
        activeEdges: activeRightEdges,
        endYExclusive: previousY + AppMath.one,
        isLeftBoundary: false,
        segments: segments,
      );
      _emitExposedHorizontalSegments(
        baseRuns: currentRuns,
        overlapRuns: const <_RunSegment>[],
        y: currentY,
        isTopBoundary: true,
        segments: segments,
      );
    }

    activeLeftEdges = _advanceVerticalEdges(
      currentRuns: currentRuns,
      activeEdges: activeLeftEdges,
      currentY: currentY,
      previousY: previousY,
      isConsecutiveRow: isConsecutiveRow,
      isLeftBoundary: true,
      segments: segments,
    );
    activeRightEdges = _advanceVerticalEdges(
      currentRuns: currentRuns,
      activeEdges: activeRightEdges,
      currentY: currentY,
      previousY: previousY,
      isConsecutiveRow: isConsecutiveRow,
      isLeftBoundary: false,
      segments: segments,
    );

    previousRuns = currentRuns;
    previousY = currentY;
    hasPreviousRow = true;
  }

  if (!hasPreviousRow) {
    return segments;
  }

  _emitExposedHorizontalSegments(
    baseRuns: previousRuns,
    overlapRuns: const <_RunSegment>[],
    y: previousY + AppMath.one,
    isTopBoundary: false,
    segments: segments,
  );
  _closeActiveVerticalEdges(
    activeEdges: activeLeftEdges,
    endYExclusive: previousY + AppMath.one,
    isLeftBoundary: true,
    segments: segments,
  );
  _closeActiveVerticalEdges(
    activeEdges: activeRightEdges,
    endYExclusive: previousY + AppMath.one,
    isLeftBoundary: false,
    segments: segments,
  );
  return segments;
}

/// Emits the exposed horizontal edges for [baseRuns] after subtracting [overlapRuns].
void _emitExposedHorizontalSegments({
  required List<_RunSegment> baseRuns,
  required List<_RunSegment> overlapRuns,
  required int y,
  required bool isTopBoundary,
  required List<_BoundarySegment> segments,
}) {
  int overlapIndex = AppMath.zero;

  for (final _RunSegment baseRun in baseRuns) {
    int cursor = baseRun.startX;
    while (overlapIndex < overlapRuns.length && overlapRuns[overlapIndex].endXExclusive <= cursor) {
      overlapIndex += AppMath.one;
    }

    int scanIndex = overlapIndex;
    while (scanIndex < overlapRuns.length && overlapRuns[scanIndex].startX < baseRun.endXExclusive) {
      final _RunSegment overlapRun = overlapRuns[scanIndex];
      if (overlapRun.startX > cursor) {
        _addHorizontalBoundarySegment(
          startX: cursor,
          endXExclusive: overlapRun.startX,
          y: y,
          isTopBoundary: isTopBoundary,
          segments: segments,
        );
      }
      if (overlapRun.endXExclusive > cursor) {
        cursor = overlapRun.endXExclusive;
      }
      if (cursor >= baseRun.endXExclusive) {
        break;
      }
      scanIndex += AppMath.one;
    }

    if (cursor < baseRun.endXExclusive) {
      _addHorizontalBoundarySegment(
        startX: cursor,
        endXExclusive: baseRun.endXExclusive,
        y: y,
        isTopBoundary: isTopBoundary,
        segments: segments,
      );
    }
  }
}

/// Adds one oriented horizontal contour segment.
void _addHorizontalBoundarySegment({
  required int startX,
  required int endXExclusive,
  required int y,
  required bool isTopBoundary,
  required List<_BoundarySegment> segments,
}) {
  if (startX >= endXExclusive) {
    return;
  }

  final _GridPoint start = isTopBoundary ? _GridPoint(startX, y) : _GridPoint(endXExclusive, y);
  final _GridPoint end = isTopBoundary ? _GridPoint(endXExclusive, y) : _GridPoint(startX, y);
  segments.add(_BoundarySegment(start: start, end: end));
}

/// Advances one set of vertical contour edges by a single row.
Map<int, int> _advanceVerticalEdges({
  required List<_RunSegment> currentRuns,
  required Map<int, int> activeEdges,
  required int currentY,
  required int previousY,
  required bool isConsecutiveRow,
  required bool isLeftBoundary,
  required List<_BoundarySegment> segments,
}) {
  final Map<int, int> nextActiveEdges = <int, int>{};

  for (final _RunSegment run in currentRuns) {
    final int boundaryX = isLeftBoundary ? run.startX : run.endXExclusive;
    final int? existingStartY = isConsecutiveRow ? activeEdges.remove(boundaryX) : null;
    nextActiveEdges[boundaryX] = existingStartY ?? currentY;
  }

  if (activeEdges.isEmpty) {
    return nextActiveEdges;
  }

  _closeActiveVerticalEdges(
    activeEdges: activeEdges,
    endYExclusive: previousY + AppMath.one,
    isLeftBoundary: isLeftBoundary,
    segments: segments,
  );
  return nextActiveEdges;
}

/// Flushes the still-open vertical contour edges into boundary segments.
void _closeActiveVerticalEdges({
  required Map<int, int> activeEdges,
  required int endYExclusive,
  required bool isLeftBoundary,
  required List<_BoundarySegment> segments,
}) {
  for (final MapEntry<int, int> entry in activeEdges.entries) {
    final _GridPoint start = isLeftBoundary ? _GridPoint(entry.key, endYExclusive) : _GridPoint(entry.key, entry.value);
    final _GridPoint end = isLeftBoundary ? _GridPoint(entry.key, entry.value) : _GridPoint(entry.key, endYExclusive);
    segments.add(_BoundarySegment(start: start, end: end));
  }
}

/// Traces closed contour loops from the directed boundary segments.
Path _traceBoundaryPath({
  required List<_BoundarySegment> segments,
  required int left,
  required int top,
}) {
  final Path path = Path();
  if (segments.isEmpty) {
    return path;
  }

  final Map<_GridPoint, List<int>> outgoingByStart = <_GridPoint, List<int>>{};
  for (int i = AppMath.zero; i < segments.length; i += AppMath.one) {
    outgoingByStart.putIfAbsent(segments[i].start, () => <int>[]).add(i);
  }

  final List<bool> usedSegments = List<bool>.filled(segments.length, false);
  for (int i = AppMath.zero; i < segments.length; i += AppMath.one) {
    if (usedSegments[i]) {
      continue;
    }

    final _BoundarySegment startSegment = segments[i];
    path.moveTo(
      (startSegment.start.x - left).toDouble(),
      (startSegment.start.y - top).toDouble(),
    );

    int currentIndex = i;
    while (true) {
      final _BoundarySegment segment = segments[currentIndex];
      usedSegments[currentIndex] = true;
      path.lineTo(
        (segment.end.x - left).toDouble(),
        (segment.end.y - top).toDouble(),
      );

      if (segment.end == startSegment.start) {
        path.close();
        break;
      }

      final int? nextIndex = _findNextUnusedSegment(
        candidateIndices: outgoingByStart[segment.end],
        usedSegments: usedSegments,
      );
      if (nextIndex == null) {
        path.close();
        break;
      }
      currentIndex = nextIndex;
    }
  }

  return path;
}

/// Returns the next unconsumed segment that starts at the current contour point.
int? _findNextUnusedSegment({
  required List<int>? candidateIndices,
  required List<bool> usedSegments,
}) {
  if (candidateIndices == null) {
    return null;
  }

  for (final int index in candidateIndices) {
    if (!usedSegments[index]) {
      return index;
    }
  }
  return null;
}

/// Extracts a region from raw RGBA [pixels] using scan line flood fill.
///
/// The fill does not leak through a gap in the lines up to [closeGap] pixels
/// wide (see [FillGapCloser]), and reaches [expand] pixels under them (see
/// [FillExpander]).
Future<Region> extractRegionByColorEdgeAndOffsetFromPixels({
  required Uint8List pixels,
  required int width,
  required int height,
  required int x,
  required int y,
  required int tolerance,
  int closeGap = AppMath.zero,
  int expand = AppMath.zero,
}) async {
  final Region region = Region();

  if (x < AppMath.zero || x >= width || y < AppMath.zero || y >= height) {
    return region;
  }

  final _FloodFillTaskInput taskInput = _FloodFillTaskInput(
    x: x,
    y: y,
    width: width,
    height: height,
    tolerance: tolerance,
    closeGap: closeGap,
    expand: expand,
    pixelData: TransferableBytes(pixels),
  );

  final _FloodFillTaskOutput output;
  if (kIsWeb) {
    output = _runFloodFillTask(taskInput);
  } else {
    output = await runInWorkerIsolate<_FloodFillTaskOutput>(
      () => _runFloodFillTask(taskInput),
    );
  }

  if (!output.hasRegion || output.runs.isEmpty) {
    return region;
  }

  region.left = output.left.toDouble();
  region.top = output.top.toDouble();
  region.path = _buildPathFromRuns(
    runs: output.runs,
    left: output.left,
    top: output.top,
  );

  return region;
}
