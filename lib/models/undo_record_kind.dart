// ignore: fcheck_one_class_per_file

/// What an undo record does, independent of its display name.
///
/// History policies match records by kind, never by name: names are display
/// text and collide (a painted Blur effect and a Blur pixel-brush stroke were
/// both recorded as `blur`, so the pixel-brush trim removed effect records from
/// the middle of history, where their positional layer undo no longer lines
/// up).
enum UndoRecordKind {
  /// A record no history policy singles out.
  general,

  /// A smudge/blur pixel-brush stroke. Each one restores a full layer
  /// snapshot, so the number kept in history is capped.
  pixelBrushStroke,
}

/// Display names of the undo records the providers create themselves, as the
/// undo/redo history tooltip lists them.
///
/// Records a UI command creates (rotate, flip, add/delete layer) take their
/// name from that command's localized label instead.
abstract final class UndoRecordNames {
  /// A committed selection transform (single- or cross-layer).
  static const String transform = 'Transform';

  /// A clipboard paste placed onto the canvas.
  static const String paste = 'Paste';

  /// Cropping the canvas to the selection.
  static const String crop = 'Crop';

  /// Merging a layer into the one below it.
  static const String mergeLayer = 'Merge Layer';

  /// Changing the canvas size without scaling its content.
  static const String resizeCanvas = 'Resize Canvas';

  /// Scaling the whole image to a new size.
  static const String resizeImage = 'Resize Image';

  /// Changing an existing text object's content or style.
  static const String editText = 'Edit Text';

  /// Removing a text object from its layer.
  static const String deleteText = 'Delete Text';
}
