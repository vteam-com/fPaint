import 'dart:ui' show Color;

import 'package:fpaint/constants/app_colors.dart';
import 'package:fpaint/constants/app_effects.dart';

/// Shared persisted/default app values.
class AppDefaults {
  /// Name of the background layer a new document starts with, and of the
  /// single layer a flattened import (a PSD composite) becomes.
  static const String backgroundLayerName = 'Background';

  /// Name of an imported layer whose file stores none, and the stem of
  /// auto-numbered layer names (see [numberedLayerName]).
  static const String layerName = 'Layer';

  /// Name of the layer a clipboard paste creates when it lands on a new layer.
  static const String pastedLayerName = 'Pasted';

  /// Separator between [layerName] and an auto-generated layer number.
  static const String layerNumberSeparator = ' ';

  /// Returns the auto-generated name for the 1-based layer [number], such as
  /// "Layer 3". Used for new layers and for unnamed layers in imported files.
  static String numberedLayerName(int number) => '$layerName$layerNumberSeparator$number';

  static const double brushSize = 5.0;
  static const double smudgeIntensity = AppEffects.defaultIntensity;
  static const double blurBrushIntensity = AppEffects.defaultIntensity;
  // Starting raw tolerance for the Edge Detection wand's sample tap; the user
  // then drags on the canvas to grow/shrink the selection from there.
  static const int tolerance = 6;
  static const bool penOnlyDrawing = false;

  /// Brush color of a fresh install, before the user picks one.
  static const Color brushColor = AppColors.black;

  /// Fill color of a fresh install, before the user picks one.
  static const Color fillColor = AppColors.blue;
  static const bool keepSaveBackups = false;
  static const bool trackpadPressure = true;
  static const Duration brushSizePreviewDuration = Duration(milliseconds: 700);
  static const Duration buttonTapAnimationDuration = Duration(milliseconds: 100);
  static const Duration toolPanelRevealAnimationDuration = Duration(milliseconds: 140);
  static const Duration compactSheetAnimationDuration = Duration(milliseconds: 200);
  static const Duration layerRevealScrollDuration = Duration(milliseconds: 220);
  static const Duration debounceDuration = Duration(seconds: 1);

  /// Idle period before a layer rebuilds its thumbnail/raster cache.
  ///
  /// Deliberately long: the rebuild is expensive on large canvases and only
  /// feeds the layers panel, so it should run once the user pauses rather than
  /// between strokes.
  static const Duration thumbnailDebounceDuration = Duration(seconds: 3);
  static const Duration animationLoopDuration = Duration(seconds: 1);
  static const Duration clipboardAccessTimeout = Duration(seconds: 2);
  static const Duration recoverySaveDebounce = Duration(seconds: 2);

  /// Longest a dirty document waits for a recovery draft while the user keeps
  /// painting: each change restarts [recoverySaveDebounce], so without this cap
  /// a continuous session would never autosave until the app is backgrounded.
  static const Duration recoverySaveMaxWait = Duration(seconds: 30);
  static const Duration integrationEvidenceCollectionDelay = Duration(seconds: 2);
  static const Duration integrationVisualCheckpointDelay = Duration(milliseconds: 700);
  static const Duration fileImportFeedbackDuration = Duration(seconds: 3);
  static const int integrationEvidenceJpegQuality = 95;
  static const double renderedScreenshotPixelRatio = 1.0;
}
