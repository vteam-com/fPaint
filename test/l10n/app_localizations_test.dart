import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/command_shortcut.dart';
import 'package:fpaint/models/shortcut_category.dart';

/// Placeholder text passed to every parameterised message; each message must
/// interpolate its first argument, so the output is expected to contain it.
const String _sampleText = 'fPaintSample';

/// Placeholder number passed as the second argument of two-parameter messages.
const int _sampleNumber = 42;

/// Language code that the generated catalogue does not support.
const String _unsupportedLanguageCode = 'xx';

/// Locales shipped by the app, paired with the expected translation of
/// [AppLocalizations.about] (a spot-check that the right catalogue loaded).
const Map<String, String> _expectedAboutByLanguageCode = <String, String>{
  'en': 'About fPaint',
  'es': 'Acerca de fPaint',
  'fr': 'À propos de fPaint',
};

/// Accesses every getter and parameterised method declared on
/// [AppLocalizations] so that each locale file is fully exercised by
/// code-coverage.
///
/// The member list is generated from `lib/l10n/app_localizations.dart` and kept
/// in alphabetical order. When a new key is added to the ARB files, add it
/// here too: the "every string is exercised" test names any that is missing.
void _exerciseAllStrings(AppLocalizations l10n) {
  // Getters ---------------------------------------------------------------
  expect(l10n.about, isNotEmpty);
  expect(l10n.addAsNewLayer, isNotEmpty);
  expect(l10n.addText, isNotEmpty);
  expect(l10n.apply, isNotEmpty);
  expect(l10n.availablePlatforms, isNotEmpty);
  expect(l10n.back, isNotEmpty);
  expect(l10n.blendModeColorBurnDescription, isNotEmpty);
  expect(l10n.blendModeColorBurnLabel, isNotEmpty);
  expect(l10n.blendModeColorDescription, isNotEmpty);
  expect(l10n.blendModeColorDodgeDescription, isNotEmpty);
  expect(l10n.blendModeColorDodgeLabel, isNotEmpty);
  expect(l10n.blendModeColorLabel, isNotEmpty);
  expect(l10n.blendModeDarkenDescription, isNotEmpty);
  expect(l10n.blendModeDarkenLabel, isNotEmpty);
  expect(l10n.blendModeDifferenceDescription, isNotEmpty);
  expect(l10n.blendModeDifferenceLabel, isNotEmpty);
  expect(l10n.blendModeExclusionDescription, isNotEmpty);
  expect(l10n.blendModeExclusionLabel, isNotEmpty);
  expect(l10n.blendModeHardLightDescription, isNotEmpty);
  expect(l10n.blendModeHardLightLabel, isNotEmpty);
  expect(l10n.blendModeHueDescription, isNotEmpty);
  expect(l10n.blendModeHueLabel, isNotEmpty);
  expect(l10n.blendModeLightenDescription, isNotEmpty);
  expect(l10n.blendModeLightenLabel, isNotEmpty);
  expect(l10n.blendModeLinearDodgeDescription, isNotEmpty);
  expect(l10n.blendModeLinearDodgeLabel, isNotEmpty);
  expect(l10n.blendModeLuminosityDescription, isNotEmpty);
  expect(l10n.blendModeLuminosityLabel, isNotEmpty);
  expect(l10n.blendModeMultiplyDescription, isNotEmpty);
  expect(l10n.blendModeMultiplyLabel, isNotEmpty);
  expect(l10n.blendModeNormalDescription, isNotEmpty);
  expect(l10n.blendModeNormalLabel, isNotEmpty);
  expect(l10n.blendModeOverlayDescription, isNotEmpty);
  expect(l10n.blendModeOverlayLabel, isNotEmpty);
  expect(l10n.blendModeSaturationDescription, isNotEmpty);
  expect(l10n.blendModeSaturationLabel, isNotEmpty);
  expect(l10n.blendModeScreenDescription, isNotEmpty);
  expect(l10n.blendModeScreenLabel, isNotEmpty);
  expect(l10n.blendModeSoftLightDescription, isNotEmpty);
  expect(l10n.blendModeSoftLightLabel, isNotEmpty);
  expect(l10n.bold, isNotEmpty);
  expect(l10n.browseFiles, isNotEmpty);
  expect(l10n.brushCategoryInking, isNotEmpty);
  expect(l10n.brushCategoryLines, isNotEmpty);
  expect(l10n.brushCategorySketching, isNotEmpty);
  expect(l10n.brushColor, isNotEmpty);
  expect(l10n.brushLibrary, isNotEmpty);
  expect(l10n.brushSize, isNotEmpty);
  expect(l10n.brushSizeSliderEdgeLeft, isNotEmpty);
  expect(l10n.brushSizeSliderEdgeRight, isNotEmpty);
  expect(l10n.brushSizeSliderEdgeSubtitle, isNotEmpty);
  expect(l10n.brushSizeSliderEdgeTitle, isNotEmpty);
  expect(l10n.brushStyle, isNotEmpty);
  expect(l10n.brushStyleCrossHatch, isNotEmpty);
  expect(l10n.brushStyleDash, isNotEmpty);
  expect(l10n.brushStyleDashDot, isNotEmpty);
  expect(l10n.brushStyleDotted, isNotEmpty);
  expect(l10n.brushStyleGrain, isNotEmpty);
  expect(l10n.brushStyleHatch, isNotEmpty);
  expect(l10n.brushStyleHatchMarks, isNotEmpty);
  expect(l10n.brushStyleSlash, isNotEmpty);
  expect(l10n.brushStyleSoft, isNotEmpty);
  expect(l10n.brushStyleSolid, isNotEmpty);
  expect(l10n.cancel, isNotEmpty);
  expect(l10n.canvas, isNotEmpty);
  expect(l10n.canvasDimensionsMustBePositive, isNotEmpty);
  expect(l10n.canvasSizeTitle, isNotEmpty);
  expect(l10n.checkForUpdates, isNotEmpty);
  expect(l10n.close, isNotEmpty);
  expect(l10n.colorHue, isNotEmpty);
  expect(l10n.colorLabel, isNotEmpty);
  expect(l10n.colorLightness, isNotEmpty);
  expect(l10n.colorOpacity, isNotEmpty);
  expect(l10n.colorPickerModeSliders, isNotEmpty);
  expect(l10n.colorPickerModeWheel, isNotEmpty);
  expect(l10n.colorTolerance, isNotEmpty);
  expect(l10n.contentAlignment, isNotEmpty);
  expect(l10n.controlSizeAutomatic, isNotEmpty);
  expect(l10n.controlSizeCompact, isNotEmpty);
  expect(l10n.controlSizeLarge, isNotEmpty);
  expect(l10n.controlSizeSubtitle, isNotEmpty);
  expect(l10n.controlSizeTitle, isNotEmpty);
  expect(l10n.copied, isNotEmpty);
  expect(l10n.copyToClipboard, isNotEmpty);
  expect(l10n.create, isNotEmpty);
  expect(l10n.cut, isNotEmpty);
  expect(l10n.delete, isNotEmpty);
  expect(l10n.desktopSoftware, isNotEmpty);
  expect(l10n.discard, isNotEmpty);
  expect(l10n.discardAndOpen, isNotEmpty);
  expect(l10n.discardCurrentDocumentQuestion, isNotEmpty);
  expect(l10n.dropFileAddLayer, isNotEmpty);
  expect(l10n.dropFileOpen, isNotEmpty);
  expect(l10n.dropFilePrompt, isNotEmpty);
  expect(l10n.dropFileReference, isNotEmpty);
  expect(l10n.dropFileTitle, isNotEmpty);
  expect(l10n.duplicate, isNotEmpty);
  expect(l10n.editText, isNotEmpty);
  expect(l10n.effectBlur, isNotEmpty);
  expect(l10n.effectBrightness, isNotEmpty);
  expect(l10n.effectContrast, isNotEmpty);
  expect(l10n.effectGrayscale, isNotEmpty);
  expect(l10n.effectHueRotation, isNotEmpty);
  expect(l10n.effectIntensity, isNotEmpty);
  expect(l10n.effectNoise, isNotEmpty);
  expect(l10n.effectPixelate, isNotEmpty);
  expect(l10n.effectSaturation, isNotEmpty);
  expect(l10n.effectShadow, isNotEmpty);
  expect(l10n.effectSharpness, isNotEmpty);
  expect(l10n.effectSize, isNotEmpty);
  expect(l10n.effectVignette, isNotEmpty);
  expect(l10n.effects, isNotEmpty);
  expect(l10n.enterYourTextHere, isNotEmpty);
  expect(l10n.exportLabel, isNotEmpty);
  expect(l10n.exportTitle, isNotEmpty);
  expect(l10n.exportTooltip, isNotEmpty);
  expect(l10n.exportedLabel, isNotEmpty);
  expect(l10n.exportingLabel, isNotEmpty);
  expect(l10n.fileNotFound, isNotEmpty);
  expect(l10n.fillCloseGaps, isNotEmpty);
  expect(l10n.fillColor, isNotEmpty);
  expect(l10n.fillExpand, isNotEmpty);
  expect(l10n.fingerTapGesturesSubtitle, isNotEmpty);
  expect(l10n.fingerTapGesturesTitle, isNotEmpty);
  expect(l10n.flipHorizontalTooltip, isNotEmpty);
  expect(l10n.flipVerticalTooltip, isNotEmpty);
  expect(l10n.flutterAttribution, isNotEmpty);
  expect(l10n.fontColor, isNotEmpty);
  expect(l10n.fontSizeLabel, isNotEmpty);
  expect(l10n.fpaintLoadImage, isNotEmpty);
  expect(l10n.fromClipboard, isNotEmpty);
  expect(l10n.gestureRedo, isNotEmpty);
  expect(l10n.gestureUndo, isNotEmpty);
  expect(l10n.githubRepo, isNotEmpty);
  expect(l10n.gradientColorAdd, isNotEmpty);
  expect(l10n.gradientColorRemove, isNotEmpty);
  expect(l10n.gradientColors, isNotEmpty);
  expect(l10n.gradientPointColor, isNotEmpty);
  expect(l10n.gradientStopPosition, isNotEmpty);
  expect(l10n.hatchAngle, isNotEmpty);
  expect(l10n.hatchCrossed, isNotEmpty);
  expect(l10n.hatchCurve, isNotEmpty);
  expect(l10n.hatchLength, isNotEmpty);
  expect(l10n.hatchLineWidth, isNotEmpty);
  expect(l10n.hatchSpacing, isNotEmpty);
  expect(l10n.hatchTaper, isNotEmpty);
  expect(l10n.height, isNotEmpty);
  expect(l10n.hexColor, isNotEmpty);
  expect(l10n.hexColorCopiedToClipboard, isNotEmpty);
  expect(l10n.imageDimensionsMustBePositive, isNotEmpty);
  expect(l10n.imageSize, isNotEmpty);
  expect(l10n.imageSizeHint, isNotEmpty);
  expect(l10n.imageSizeTitle, isNotEmpty);
  expect(l10n.importLabel, isNotEmpty);
  expect(l10n.importTooltip, isNotEmpty);
  expect(l10n.invalidImageSizeDimensionsMustBeNumbers, isNotEmpty);
  expect(l10n.italic, isNotEmpty);
  expect(l10n.keepProportions, isNotEmpty);
  expect(l10n.keepSaveBackupsSubtitle, isNotEmpty);
  expect(l10n.keepSaveBackupsTitle, isNotEmpty);
  expect(l10n.keyboardShortcuts, isNotEmpty);
  expect(l10n.languageEnglish, isNotEmpty);
  expect(l10n.languageFrench, isNotEmpty);
  expect(l10n.languageLabel, isNotEmpty);
  expect(l10n.languageSpanish, isNotEmpty);
  expect(l10n.languageSubtitle, isNotEmpty);
  expect(l10n.languageSystem, isNotEmpty);
  expect(l10n.layerAdd, isNotEmpty);
  expect(l10n.layerAddAbove, isNotEmpty);
  expect(l10n.layerBackgroundColor, isNotEmpty);
  expect(l10n.layerBlend, isNotEmpty);
  expect(l10n.layerBlendMode, isNotEmpty);
  expect(l10n.layerChangeBlendMode, isNotEmpty);
  expect(l10n.layerClippedToBelow, isNotEmpty);
  expect(l10n.layerClipToBelow, isNotEmpty);
  expect(l10n.layerDelete, isNotEmpty);
  expect(l10n.layerEditsLocked, isNotEmpty);
  expect(l10n.layerHidden, isNotEmpty);
  expect(l10n.layerHide, isNotEmpty);
  expect(l10n.layerHideAllOthers, isNotEmpty);
  expect(l10n.layerLockEdits, isNotEmpty);
  expect(l10n.layerLockTransparency, isNotEmpty);
  expect(l10n.layerMergeBelow, isNotEmpty);
  expect(l10n.layerModify, isNotEmpty);
  expect(l10n.layerNameTitle, isNotEmpty);
  expect(l10n.layerOpacity, isNotEmpty);
  expect(l10n.layerPickerNoLayerFound, isNotEmpty);
  expect(l10n.layerPickerTooltip, isNotEmpty);
  expect(l10n.layerReleaseClip, isNotEmpty);
  expect(l10n.layerRename, isNotEmpty);
  expect(l10n.layerShow, isNotEmpty);
  expect(l10n.layerShowAll, isNotEmpty);
  expect(l10n.layerToggleVisibility, isNotEmpty);
  expect(l10n.layerTransparencyLocked, isNotEmpty);
  expect(l10n.layerUnlockEdits, isNotEmpty);
  expect(l10n.layerUnlockTransparency, isNotEmpty);
  expect(l10n.menuTooltip, isNotEmpty);
  expect(l10n.mobileApp, isNotEmpty);
  expect(l10n.moreOptions, isNotEmpty);
  expect(l10n.newCanvasSize, isNotEmpty);
  expect(l10n.newFromClipboard, isNotEmpty);
  expect(l10n.no, isNotEmpty);
  expect(l10n.openTitle, isNotEmpty);
  expect(l10n.paletteAddColor, isNotEmpty);
  expect(l10n.paletteDelete, isNotEmpty);
  expect(l10n.paletteEmpty, isNotEmpty);
  expect(l10n.paletteFromArtwork, isNotEmpty);
  expect(l10n.paletteFromPicture, isNotEmpty);
  expect(l10n.paletteName, isNotEmpty);
  expect(l10n.paletteNoColors, isNotEmpty);
  expect(l10n.paletteNoneYet, isNotEmpty);
  expect(l10n.paletteOptions, isNotEmpty);
  expect(l10n.paletteRemoveColor, isNotEmpty);
  expect(l10n.paletteRename, isNotEmpty);
  expect(l10n.palettes, isNotEmpty);
  expect(l10n.paste, isNotEmpty);
  expect(l10n.penOnlyDrawingAutoEnabled, isNotEmpty);
  expect(l10n.penOnlyDrawingSubtitle, isNotEmpty);
  expect(l10n.penOnlyDrawingTitle, isNotEmpty);
  expect(l10n.pencilSize, isNotEmpty);
  expect(l10n.pickColorFromCanvas, isNotEmpty);
  expect(l10n.platforms, isNotEmpty);
  expect(l10n.previewUnavailable, isNotEmpty);
  expect(l10n.privacyPolicy, isNotEmpty);
  expect(l10n.quickShapeSubtitle, isNotEmpty);
  expect(l10n.quickShapeTitle, isNotEmpty);
  expect(l10n.quitWithoutSaving, isNotEmpty);
  expect(l10n.recentFilesLabel, isNotEmpty);
  expect(l10n.referenceChoose, isNotEmpty);
  expect(l10n.referenceClose, isNotEmpty);
  expect(l10n.referenceFit, isNotEmpty);
  expect(l10n.referenceMakePalette, isNotEmpty);
  expect(l10n.referencePickHint, isNotEmpty);
  expect(l10n.referencePicture, isNotEmpty);
  expect(l10n.referenceResize, isNotEmpty);
  expect(l10n.refreshTopColors, isNotEmpty);
  expect(l10n.resetViewRotation, isNotEmpty);
  expect(l10n.resizeRotate, isNotEmpty);
  expect(l10n.rotateCanvasTooltip, isNotEmpty);
  expect(l10n.ruler, isNotEmpty);
  expect(l10n.rulerAngle, isNotEmpty);
  expect(l10n.rulerCenter, isNotEmpty);
  expect(l10n.rulerMoveHint, isNotEmpty);
  expect(l10n.rulerTurnHint, isNotEmpty);
  expect(l10n.runOnMostBrowsers, isNotEmpty);
  expect(l10n.savedBrushes, isNotEmpty);
  expect(l10n.savedBrushName, isNotEmpty);
  expect(l10n.savedBrushOptions, isNotEmpty);
  expect(l10n.savedBrushRename, isNotEmpty);
  expect(l10n.savedBrushSave, isNotEmpty);
  expect(l10n.saveLabel, isNotEmpty);
  expect(l10n.savedLabel, isNotEmpty);
  expect(l10n.savingLabel, isNotEmpty);
  expect(l10n.scale, isNotEmpty);
  expect(l10n.selectionAllLayers, isNotEmpty);
  expect(l10n.selectionIsHidden, isNotEmpty);
  expect(l10n.settings, isNotEmpty);
  expect(l10n.settingsTitle, isNotEmpty);
  expect(l10n.shapeArc, isNotEmpty);
  expect(l10n.shapeEllipse, isNotEmpty);
  expect(l10n.shapePolygon, isNotEmpty);
  expect(l10n.shapePolyline, isNotEmpty);
  expect(l10n.shortcutAddToSelection, isNotEmpty);
  expect(l10n.shortcutAlternateSeparator, isNotEmpty);
  expect(l10n.shortcutCategoryEditing, isNotEmpty);
  expect(l10n.shortcutCategoryFile, isNotEmpty);
  expect(l10n.shortcutCategorySelection, isNotEmpty);
  expect(l10n.shortcutCategoryView, isNotEmpty);
  expect(l10n.shortcutClickCanvas, isNotEmpty);
  expect(l10n.shortcutCopy, isNotEmpty);
  expect(l10n.shortcutDecreaseBrushSize, isNotEmpty);
  expect(l10n.shortcutDragOrScroll, isNotEmpty);
  expect(l10n.shortcutDragSelection, isNotEmpty);
  expect(l10n.shortcutDuplicateNewLayer, isNotEmpty);
  expect(l10n.shortcutDuplicateSameLayer, isNotEmpty);
  expect(l10n.shortcutEraseSelection, isNotEmpty);
  expect(l10n.shortcutFitCanvasToView, isNotEmpty);
  expect(l10n.shortcutFloodFillSampleAllLayers, isNotEmpty);
  expect(l10n.shortcutIncreaseBrushSize, isNotEmpty);
  expect(l10n.shortcutIntersectWithSelection, isNotEmpty);
  expect(l10n.shortcutNewLayer, isNotEmpty);
  expect(l10n.shortcutQuickMenu, isNotEmpty);
  expect(l10n.shortcutResizeBrushDrag, isNotEmpty);
  expect(l10n.shortcutRightClickOrHold, isNotEmpty);
  expect(l10n.shortcutRightDragSelection, isNotEmpty);
  expect(l10n.shortcutRotateViewClockwise, isNotEmpty);
  expect(l10n.shortcutRotateViewCounterClockwise, isNotEmpty);
  expect(l10n.shortcutRotateViewDrag, isNotEmpty);
  expect(l10n.shortcutRotateViewTwist, isNotEmpty);
  expect(l10n.shortcutSelectAll, isNotEmpty);
  expect(l10n.shortcutSelectLayerAtPixel, isNotEmpty);
  expect(l10n.shortcutSubtractFromSelection, isNotEmpty);
  expect(l10n.shortcutTwoFingerTwist, isNotEmpty);
  expect(l10n.shortcutWandSampleAllLayers, isNotEmpty);
  expect(l10n.shortcutZoomIn, isNotEmpty);
  expect(l10n.shortcutZoomOut, isNotEmpty);
  expect(l10n.sidePanelLayersSection, isNotEmpty);
  expect(l10n.sidePanelToolsSection, isNotEmpty);
  expect(l10n.startOver, isNotEmpty);
  expect(l10n.startOverTooltip, isNotEmpty);
  expect(l10n.strokeStabilizer, isNotEmpty);
  expect(l10n.symmetry, isNotEmpty);
  expect(l10n.symmetryBoth, isNotEmpty);
  expect(l10n.symmetryHorizontal, isNotEmpty);
  expect(l10n.symmetryMirrorSegments, isNotEmpty);
  expect(l10n.symmetryMoveCenter, isNotEmpty);
  expect(l10n.symmetryRadial, isNotEmpty);
  expect(l10n.symmetryResetAxis, isNotEmpty);
  expect(l10n.symmetryRotateAxis, isNotEmpty);
  expect(l10n.symmetrySegments, isNotEmpty);
  expect(l10n.symmetryVertical, isNotEmpty);
  expect(l10n.textAlignCenter, isNotEmpty);
  expect(l10n.textAlignLeft, isNotEmpty);
  expect(l10n.textAlignRight, isNotEmpty);
  expect(l10n.textColor, isNotEmpty);
  expect(l10n.textStyle, isNotEmpty);
  expect(l10n.toggleShell, isNotEmpty);
  expect(l10n.tolerance, isNotEmpty);
  expect(l10n.toolAdd, isNotEmpty);
  expect(l10n.toolBlurBrush, isNotEmpty);
  expect(l10n.toolBrush, isNotEmpty);
  expect(l10n.toolCircle, isNotEmpty);
  expect(l10n.toolCrop, isNotEmpty);
  expect(l10n.toolEraser, isNotEmpty);
  expect(l10n.toolFill, isNotEmpty);
  expect(l10n.toolHalftone, isNotEmpty);
  expect(l10n.toolHatchMarks, isNotEmpty);
  expect(l10n.toolHatching, isNotEmpty);
  expect(l10n.toolInvert, isNotEmpty);
  expect(l10n.toolLasso, isNotEmpty);
  expect(l10n.toolLine, isNotEmpty);
  expect(l10n.toolLinearGradient, isNotEmpty);
  expect(l10n.toolMagic, isNotEmpty);
  expect(l10n.toolPaintBucket, isNotEmpty);
  expect(l10n.toolPencil, isNotEmpty);
  expect(l10n.toolRadialGradient, isNotEmpty);
  expect(l10n.toolRectangle, isNotEmpty);
  expect(l10n.toolRemove, isNotEmpty);
  expect(l10n.toolSectionBrush, isNotEmpty);
  expect(l10n.toolSectionElements, isNotEmpty);
  expect(l10n.toolSelectionBrush, isNotEmpty);
  expect(l10n.toolSelector, isNotEmpty);
  expect(l10n.toolSmudge, isNotEmpty);
  expect(l10n.toolSolid, isNotEmpty);
  expect(l10n.toolText, isNotEmpty);
  expect(l10n.trackpadPressureSubtitle, isNotEmpty);
  expect(l10n.trackpadPressureTitle, isNotEmpty);
  expect(l10n.transform, isNotEmpty);
  expect(l10n.translate, isNotEmpty);
  expect(l10n.undo, isNotEmpty);
  expect(l10n.unsavedChanges, isNotEmpty);
  expect(l10n.unsavedChangesDiscardAndOpenPrompt, isNotEmpty);
  expect(l10n.unsavedChangesIndicatorTooltip, isNotEmpty);
  expect(l10n.unsavedChangesQuitPrompt, isNotEmpty);
  expect(l10n.updateAndRestart, isNotEmpty);
  expect(l10n.updateCheckFailed, isNotEmpty);
  expect(l10n.updateChecking, isNotEmpty);
  expect(l10n.updateFailed, isNotEmpty);
  expect(l10n.updateFailedInvalidBuild, isNotEmpty);
  expect(l10n.updateFailedNetwork, isNotEmpty);
  expect(l10n.updateFailedUnpack, isNotEmpty);
  expect(l10n.updateInstalling, isNotEmpty);
  expect(l10n.updateUpToDate, isNotEmpty);
  expect(l10n.webBrowser, isNotEmpty);
  expect(l10n.welcomeInvitation, isNotEmpty);
  expect(l10n.width, isNotEmpty);

  // Parameterised methods -------------------------------------------------
  expect(l10n.aboutVersion('1.0.0', '1'), isNotEmpty);
  expect(l10n.updateAvailable('1.0.0'), isNotEmpty);
  expect(l10n.colorUsage(_sampleText), contains(_sampleText));
  expect(l10n.degreesValue(_sampleText), contains(_sampleText));
  expect(l10n.deviceScreenResolution(_sampleText), contains(_sampleText));
  expect(l10n.dimensionsValue(_sampleText, _sampleNumber), contains(_sampleText));
  expect(l10n.downloadAsFile(_sampleText), contains(_sampleText));
  expect(l10n.duplicatedOnLayer(_sampleText), contains(_sampleText));
  expect(l10n.errorProcessingFile(_sampleText), contains(_sampleText));
  expect(l10n.errorReadingFile(_sampleText), contains(_sampleText));
  expect(l10n.failedToLoadImage(_sampleText), contains(_sampleText));
  expect(l10n.fileFormatNotSupported(_sampleText), contains(_sampleText));
  expect(l10n.fileFormatNotSupportedOnPlatform(_sampleText), contains(_sampleText));
  expect(l10n.layerLockedForEditing(_sampleText), contains(_sampleText));
  expect(l10n.layerPickerSelected(_sampleText), contains(_sampleText));
  expect(l10n.layerTransparencyLockedForErasing(_sampleText), contains(_sampleText));
  expect(l10n.paletteDefaultName(_sampleText), contains(_sampleText));
  expect(l10n.paletteDeleted(_sampleText), contains(_sampleText));
  expect(l10n.paletteSaved(_sampleText), contains(_sampleText));
  expect(l10n.percentageValue(_sampleText), contains(_sampleText));
  expect(l10n.pixelsValue(_sampleText), contains(_sampleText));
  expect(l10n.saveAsFile(_sampleText), contains(_sampleText));
  expect(l10n.savedBrushDefaultName(_sampleText, _sampleNumber), contains(_sampleText));
  expect(l10n.savedBrushDeleted(_sampleText), contains(_sampleText));
  expect(l10n.shortcutToolName(_sampleText), contains(_sampleText));
  expect(l10n.topColors(_sampleText), contains(_sampleText));
  expect(l10n.updateAvailableTooltip(_sampleText), contains(_sampleText));
  expect(l10n.updateFailedNotWritable(_sampleText), contains(_sampleText));
}

/// Members declared by the catalogue: `String get name;` and `String name(...);`.
final RegExp _catalogueMember = RegExp(r'^  String (?:get )?(\w+)(?:\(.*\))?;', multiLine: true);

void main() {
  test('every string is exercised', () {
    final String catalogue = File('lib/l10n/app_localizations.dart').readAsStringSync();
    final String thisTest = File('test/l10n/app_localizations_test.dart').readAsStringSync();
    final List<String> missing = <String>[
      for (final RegExpMatch member in _catalogueMember.allMatches(catalogue))
        if (!RegExp('l10n\\.${member.group(1)}\\b').hasMatch(thisTest)) member.group(1)!,
    ];
    expect(missing, isEmpty, reason: 'Add these to _exerciseAllStrings');
  });

  for (final MapEntry<String, String> entry in _expectedAboutByLanguageCode.entries) {
    final String languageCode = entry.key;

    group('AppLocalizations – $languageCode', () {
      late AppLocalizations l10n;

      setUp(() async {
        l10n = await AppLocalizations.delegate.load(Locale(languageCode));
      });

      test('all strings are non-empty and messages interpolate their arguments', () {
        _exerciseAllStrings(l10n);
      });

      test('locale name is $languageCode', () {
        expect(l10n.localeName, languageCode);
      });

      test('about returns the $languageCode translation', () {
        expect(l10n.about, entry.value);
      });
    });
  }

  group('AppLocalizations delegate', () {
    test('supports every shipped locale', () {
      for (final String languageCode in _expectedAboutByLanguageCode.keys) {
        final Locale locale = Locale(languageCode);
        expect(AppLocalizations.supportedLocales, contains(locale));
        expect(AppLocalizations.delegate.isSupported(locale), isTrue);
      }
    });

    test('rejects an unsupported locale', () {
      const Locale unsupported = Locale(_unsupportedLanguageCode);
      expect(AppLocalizations.delegate.isSupported(unsupported), isFalse);
      expect(() => lookupAppLocalizations(unsupported), throwsA(isA<FlutterError>()));
    });

    test('never asks to reload', () {
      expect(AppLocalizations.delegate.shouldReload(AppLocalizations.delegate), isFalse);
    });

    testWidgets('of(context) resolves the delegate-loaded instance', (WidgetTester tester) async {
      AppLocalizations? resolved;
      await tester.pumpWidget(
        Localizations(
          locale: Locale(_expectedAboutByLanguageCode.keys.first),
          delegates: AppLocalizations.localizationsDelegates,
          child: Builder(
            builder: (BuildContext context) {
              resolved = AppLocalizations.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved?.about, _expectedAboutByLanguageCode.values.first);
    });

    test('localizationsDelegates contains delegate', () {
      expect(AppLocalizations.localizationsDelegates, contains(AppLocalizations.delegate));
    });
  });

  test('the shortcuts help is translated', () {
    final AppLocalizations english = lookupAppLocalizations(const Locale('en'));
    for (final String language in <String>['es', 'fr']) {
      final AppLocalizations l10n = lookupAppLocalizations(Locale(language));
      for (final ShortcutCategory category in ShortcutCategory.values) {
        expect(category.label(l10n), isNot(category.label(english)), reason: '$language ${category.name}');
      }
      for (final ShortcutCommand command in ShortcutCommand.values) {
        expect(command.description(l10n), isNot(command.description(english)), reason: '$language ${command.name}');
      }
    }
  });
}
