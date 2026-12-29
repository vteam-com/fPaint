part of 'app_provider.dart';

/// The artist's palettes. [AppPreferences] stores them; one at a time is shown.
extension AppProviderPalettes on AppProvider {
  /// Which of the palettes is shown, or null while there are none.
  int? get selectedPaletteIndex {
    final int count = preferences.colorPalettes.length;
    return count == 0 ? null : preferences.selectedPaletteIndex.clamp(0, count - 1);
  }

  /// The palette that is shown, or null while there are none.
  ColorPalette? get selectedPalette {
    final int? index = selectedPaletteIndex;
    return index == null ? null : preferences.colorPalettes[index];
  }

  /// Shows the palette at [index].
  void selectPalette(int index) => _editPalettes((List<ColorPalette> _) => index);

  /// Keeps [palette], after the others, and shows it.
  void addPalette(ColorPalette palette) => _editPalettes((List<ColorPalette> palettes) {
    palettes.add(palette);
    return palettes.length - 1;
  });

  /// Puts [palette] back among the others, at [index] or at the end, and shows
  /// it.
  void insertPalette(int index, ColorPalette palette) => _editPalettes((List<ColorPalette> palettes) {
    final int position = min(index, palettes.length);
    palettes.insert(position, palette);
    return position;
  });

  /// Renames the palette at [index].
  void renamePalette(int index, String name) => _changePalette(index, (ColorPalette palette) => palette.renamed(name));

  /// Deletes the palette at [index] and shows the one that takes its place.
  void deletePalette(int index) => _editPalettes((List<ColorPalette> palettes) {
    palettes.removeAt(index);
    return index;
  });

  /// Adds [color] to the palette at [index].
  void addPaletteColor(int index, Color color) =>
      _changePalette(index, (ColorPalette palette) => palette.withColor(color));

  /// Takes the color at [colorIndex] out of the palette at [index].
  void removePaletteColor(int index, int colorIndex) =>
      _changePalette(index, (ColorPalette palette) => palette.withoutColorAt(colorIndex));

  void _changePalette(int index, ColorPalette Function(ColorPalette palette) change) =>
      _editPalettes((List<ColorPalette> palettes) {
        palettes[index] = change(palettes[index]);
        return index;
      });

  void _editPalettes(int Function(List<ColorPalette> palettes) edit) => unawaited(preferences.editColorPalettes(edit));
}
