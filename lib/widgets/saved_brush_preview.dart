import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/saved_brush.dart';
import 'package:fpaint/widgets/brush_stroke_preview.dart';

/// The stroke [brush] paints, with its own hatch settings, and as wide as its
/// size up to what a preview has room for.
class SavedBrushPreview extends StatelessWidget {
  /// Creates a preview of [brush].
  const SavedBrushPreview({super.key, required this.brush});

  /// The brush to preview.
  final SavedBrush brush;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext _, BoxConstraints constraints) => BrushStrokePreview(
      style: brush.style,
      brushSize: math.min(
        brush.size,
        constraints.biggest.shortestSide * AppBrushLibrary.savedPreviewBrushSizeFraction,
      ),
      hatch: brush.hatch,
      marks: brush.marks,
    ),
  );
}
