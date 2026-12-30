/// The commands of the main menu.
///
/// Every menu surface runs the same commands: the in-app main menu, and the
/// macOS menu bar, whose items carry these names as their identifiers
/// (`macos/Runner/Base.lproj/MainMenu.xib`).
enum MainMenuCommand {
  /// Starts a new document.
  newFile,

  /// Opens the sheet to open a file or add it as a layer.
  openFile,

  /// Saves over the loaded file, or exports a document that has none.
  save,

  /// Opens the export panel.
  export,

  /// Resizes the canvas, leaving the artwork's scale alone.
  canvasSize,

  /// Resamples every layer to a new size.
  imageSize,

  /// Rotates the canvas, or the selected region, a quarter turn clockwise.
  rotateCanvas,

  /// Flips the canvas, or the selected region, left to right.
  flipCanvasHorizontal,

  /// Flips the canvas, or the selected region, top to bottom.
  flipCanvasVertical,

  /// Shows or hides the reference picture.
  referencePicture,

  /// Opens the settings page.
  settings,

  /// Shows the keyboard shortcuts.
  keyboardShortcuts,

  /// Shows the About box.
  about,

  /// Shows the About box and checks for a newer release right away.
  checkForUpdates,
}
