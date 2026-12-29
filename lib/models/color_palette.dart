import 'dart:convert';
import 'dart:ui' show Color;

import 'package:fpaint/helpers/json_values.dart';

/// Colors the artist keeps together under a name.
///
/// Immutable: painting with its colors, or changing the current color, leaves
/// the palette as it was.
class ColorPalette {
  const ColorPalette({required this.name, required this.colors});

  static const String _keyName = 'name';
  static const String _keyColors = 'colors';

  /// What the artist called it.
  final String name;

  /// Its colors, in the order they are shown.
  final List<Color> colors;

  /// Reads a palette written by [encode], or returns null when [text] holds
  /// none. A color that cannot be read is left out.
  static ColorPalette? decode(String text) {
    final Map<String, Object?> json = decodeJsonObject(text);
    final String name = jsonString(json, _keyName, '');
    if (name.isEmpty) {
      return null;
    }
    final Object? colors = json[_keyColors];
    return ColorPalette(
      name: name,
      colors: <Color>[
        if (colors is List<Object?>)
          for (final int value in colors.whereType<int>()) Color(value),
      ],
    );
  }

  /// Writes the palette as text for the preferences; see [decode].
  String encode() => jsonEncode(<String, Object>{
    _keyName: name,
    _keyColors: <int>[for (final Color color in colors) color.toARGB32()],
  });

  /// This palette under another [name].
  ColorPalette renamed(String name) => ColorPalette(name: name, colors: colors);

  /// This palette with [color] at the end, unless it holds it already.
  ColorPalette withColor(Color color) => colors.any((Color other) => other.toARGB32() == color.toARGB32())
      ? this
      : ColorPalette(name: name, colors: <Color>[...colors, color]);

  /// This palette without the color at [index].
  ColorPalette withoutColorAt(int index) => ColorPalette(name: name, colors: List<Color>.of(colors)..removeAt(index));
}
