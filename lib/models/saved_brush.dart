import 'dart:convert';

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/json_values.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/models/hatch_pattern.dart';

/// A brush the artist set up and saved under a name: its size, style,
/// stabilizer and hatch settings.
///
/// The color is left out, so switching brushes never changes it. Immutable:
/// painting with other settings leaves the saved brush as it was.
class SavedBrush {
  const SavedBrush({
    required this.name,
    required this.size,
    this.style = BrushStyle.solid,
    this.streamLine = AppDrawingAssist.streamLineDefault,
    this.hatch = const HatchPattern(),
    this.marks = const HatchMarks(),
  });

  static const String _keyName = 'name';
  static const String _keySize = 'size';
  static const String _keyStyle = 'style';
  static const String _keyStreamLine = 'streamLine';
  static const String _keyHatch = 'hatch';
  static const String _keyMarks = 'marks';

  /// What the artist called it.
  final String name;

  /// The brush size, in canvas pixels.
  final double size;

  /// The brush style.
  final BrushStyle style;

  /// The stabilizer amount.
  final double streamLine;

  /// The hatch geometry, used by the hatch styles.
  final HatchPattern hatch;

  /// The mark geometry, used by [BrushStyle.hatchMarks].
  final HatchMarks marks;

  /// Reads a brush written by [encode], or returns null when [text] holds none:
  /// it is damaged, or names a style this version does not have.
  static SavedBrush? decode(String text) {
    final Map<String, Object?> json = decodeJsonObject(text);
    final BrushStyle? style = BrushStyle.values.asNameMap()[json[_keyStyle]];
    final String name = jsonString(json, _keyName, '');
    if (style == null || name.isEmpty) {
      return null;
    }
    return SavedBrush(
      name: name,
      size: jsonDouble(json, _keySize, AppDefaults.brushSize),
      style: style,
      streamLine: jsonDouble(json, _keyStreamLine, AppDrawingAssist.streamLineDefault),
      hatch: HatchPattern.fromJson(jsonObject(json[_keyHatch])),
      marks: HatchMarks.fromJson(jsonObject(json[_keyMarks])),
    );
  }

  /// Writes the brush as text for the preferences; see [decode].
  String encode() => jsonEncode(<String, Object>{
    _keyName: name,
    _keySize: size,
    _keyStyle: style.name,
    _keyStreamLine: streamLine,
    _keyHatch: hatch.toJson(),
    _keyMarks: marks.toJson(),
  });

  /// This brush under another [name].
  SavedBrush renamed(String name) => SavedBrush(
    name: name,
    size: size,
    style: style,
    streamLine: streamLine,
    hatch: hatch,
    marks: marks,
  );

  /// Whether [other] paints the same, whatever it is called. Hatch settings
  /// count only for a style that uses them.
  bool paintsLike(SavedBrush other) =>
      other.size == size &&
      other.style == style &&
      other.streamLine == streamLine &&
      (!style.isHatch || other.hatch == hatch) &&
      (style != BrushStyle.hatchMarks || other.marks == marks);
}
