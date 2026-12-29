part of 'app_provider.dart';

/// My brushes: brush settings saved under a name, and taking one of them up
/// again. [AppPreferences] stores them.
extension AppProviderSavedBrushes on AppProvider {
  /// Whether the active tool paints with the brush style, so a saved brush can
  /// be taken up without changing tool.
  bool get _activeToolTakesBrushStyle =>
      !effectBrushModel.isArmed && selectedTool.isSupported(ActionOptions.brushStyle);

  /// The settings the active tool paints with now, as a brush called [name].
  SavedBrush currentBrushAs(String name) => SavedBrush(
    name: name,
    size: brushSize,
    style: brushStyle,
    streamLine: preferences.streamLine,
    hatch: hatchPattern,
    marks: hatchMarks,
  );

  /// Whether the active tool paints like [brush] now.
  bool isSavedBrushActive(SavedBrush brush) =>
      _activeToolTakesBrushStyle && brush.paintsLike(currentBrushAs(brush.name));

  /// Paints with [brush] from now on. The active tool keeps it when it has a
  /// brush style (the brush, or a line, rectangle or circle); any other gives
  /// way to the brush.
  ///
  /// The hatch settings change only with a style that uses them, so taking a
  /// plain brush never resets them.
  void applySavedBrush(SavedBrush brush) {
    if (!_activeToolTakesBrushStyle) {
      selectedTool = ToolKind.brush;
    }
    if (brush.style.isHatch) {
      hatchPattern = brush.hatch;
    } else if (brush.style == BrushStyle.hatchMarks) {
      hatchMarks = brush.marks;
    }
    brushStyle = brush.style;
    unawaited(preferences.setStreamLine(brush.streamLine));
    brushSize = brush.size.clamp(activeBrushSizeMin, activeBrushSizeMax);
  }

  /// Saves the current settings as a brush called [name], after the others.
  void saveCurrentBrush(String name) => insertSavedBrush(preferences.savedBrushes.length, currentBrushAs(name));

  /// Puts [brush] back among the saved ones, at [index] or at the end.
  void insertSavedBrush(int index, SavedBrush brush) => _editSavedBrushes(
    (List<SavedBrush> brushes) => brushes.insert(min(index, brushes.length), brush),
  );

  /// Renames the saved brush at [index].
  void renameSavedBrush(int index, String name) => _editSavedBrushes(
    (List<SavedBrush> brushes) => brushes[index] = brushes[index].renamed(name),
  );

  /// Deletes the saved brush at [index].
  void deleteSavedBrush(int index) => _editSavedBrushes(
    (List<SavedBrush> brushes) => brushes.removeAt(index),
  );

  void _editSavedBrushes(void Function(List<SavedBrush> brushes) edit) => unawaited(preferences.editSavedBrushes(edit));
}
