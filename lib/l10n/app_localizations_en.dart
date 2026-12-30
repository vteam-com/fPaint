// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get about => 'About fPaint';

  @override
  String aboutVersion(Object version, Object build) {
    return 'Version $version (build $build)';
  }

  @override
  String get addAsNewLayer => 'Add as new layer';

  @override
  String get addText => 'Add Text';

  @override
  String get apply => 'Apply';

  @override
  String get availablePlatforms => 'Available Platforms';

  @override
  String get back => 'Back';

  @override
  String get blendModeColorBurnDescription =>
      'Darkens the destination by increasing contrast based on the source color.';

  @override
  String get blendModeColorBurnLabel => 'Color Burn';

  @override
  String get blendModeColorDescription =>
      'Uses the source\'s hue and saturation, but keeps the destination\'s luminance.';

  @override
  String get blendModeColorDodgeDescription =>
      'Brightens the destination by reducing contrast based on the source color.';

  @override
  String get blendModeColorDodgeLabel => 'Color Dodge';

  @override
  String get blendModeColorLabel => 'Color';

  @override
  String get blendModeDarkenDescription => 'Keeps the darker color of the source and destination pixels.';

  @override
  String get blendModeDarkenLabel => 'Darken';

  @override
  String get blendModeDifferenceDescription =>
      'Subtracts the darker of the source and destination colors from the lighter one.';

  @override
  String get blendModeDifferenceLabel => 'Difference';

  @override
  String get blendModeExclusionDescription => 'Like Difference, but with lower contrast.';

  @override
  String get blendModeExclusionLabel => 'Exclusion';

  @override
  String get blendModeHardLightDescription =>
      'Applies multiply or screen based on the source color\'s intensity, creating a strong contrast.';

  @override
  String get blendModeHardLightLabel => 'Hard Light';

  @override
  String get blendModeHueDescription => 'Uses the source\'s hue and the destination\'s saturation and luminance.';

  @override
  String get blendModeHueLabel => 'Hue';

  @override
  String get blendModeLightenDescription => 'Keeps the lighter color of the source and destination pixels.';

  @override
  String get blendModeLightenLabel => 'Lighten';

  @override
  String get blendModeLinearDodgeDescription => 'Adds the source and destination colors, clamping at white.';

  @override
  String get blendModeLinearDodgeLabel => 'Linear Dodge (Add)';

  @override
  String get blendModeLuminosityDescription =>
      'Uses the source\'s luminance and the destination\'s hue and saturation.';

  @override
  String get blendModeLuminosityLabel => 'Luminosity';

  @override
  String get blendModeMultiplyDescription =>
      'Multiplies the source and destination colors, resulting in a darker output.';

  @override
  String get blendModeMultiplyLabel => 'Multiply';

  @override
  String get blendModeNormalDescription => 'Places the source image over the destination without blending.';

  @override
  String get blendModeNormalLabel => 'Normal';

  @override
  String get blendModeOverlayDescription =>
      'Combines multiply and screen modes: darkens dark areas, and lightens light areas.';

  @override
  String get blendModeOverlayLabel => 'Overlay';

  @override
  String get blendModeSaturationDescription =>
      'Uses the source\'s saturation and the destination\'s hue and luminance.';

  @override
  String get blendModeSaturationLabel => 'Saturation';

  @override
  String get blendModeScreenDescription =>
      'Multiplies the inverses of the source and destination colors, resulting in a lighter output.';

  @override
  String get blendModeScreenLabel => 'Screen';

  @override
  String get blendModeSoftLightDescription =>
      'Softens the contrast by darkening or lightening the destination depending on the source.';

  @override
  String get blendModeSoftLightLabel => 'Soft Light';

  @override
  String get bold => 'Bold';

  @override
  String get browseFiles => 'Browse Files...';

  @override
  String get brushCategoryInking => 'Inking';

  @override
  String get brushCategoryLines => 'Lines';

  @override
  String get brushCategorySketching => 'Sketching';

  @override
  String get brushColor => 'Brush Color';

  @override
  String get brushLibrary => 'Brush library';

  @override
  String get brushSize => 'Brush Size';

  @override
  String get brushSizeSliderEdgeLeft => 'Left';

  @override
  String get brushSizeSliderEdgeRight => 'Right';

  @override
  String get brushSizeSliderEdgeSubtitle =>
      'Shown on the canvas while the side panel is collapsed or closed. Put it under your free hand.';

  @override
  String get brushSizeSliderEdgeTitle => 'Brush size slider';

  @override
  String get brushStyle => 'Brush Style';

  @override
  String get brushStyleCrossHatch => 'Cross-hatch';

  @override
  String get brushStyleDash => 'Dash';

  @override
  String get brushStyleDashDot => 'Dash-Dot';

  @override
  String get brushStyleDotted => 'Dotted';

  @override
  String get brushStyleGrain => 'Grain';

  @override
  String get brushStyleHatch => 'Hatch';

  @override
  String get brushStyleHatchMarks => 'Hatch marks';

  @override
  String get brushStyleSlash => 'Slash';

  @override
  String get brushStyleSoft => 'Soft';

  @override
  String get brushStyleSolid => 'Solid';

  @override
  String get cancel => 'Cancel';

  @override
  String get canvas => 'Canvas Size...';

  @override
  String get canvasDimensionsMustBePositive => 'Canvas dimensions must be positive.';

  @override
  String get canvasSizeTitle => 'Canvas Size';

  @override
  String get checkForUpdates => 'Check for Updates';

  @override
  String get close => 'Close';

  @override
  String get colorHue => 'Hue';

  @override
  String get colorLabel => 'Color';

  @override
  String get colorLightness => 'Lightness';

  @override
  String get colorOpacity => 'Opacity';

  @override
  String get colorPickerModeSliders => 'Sliders';

  @override
  String get colorPickerModeWheel => 'Wheel';

  @override
  String get colorTolerance => 'Color Tolerance';

  @override
  String colorUsage(Object percentage) {
    return 'Usage $percentage';
  }

  @override
  String get contentAlignment => 'Content Alignment';

  @override
  String get controlSizeAutomatic => 'Automatic';

  @override
  String get controlSizeCompact => 'Compact';

  @override
  String get controlSizeLarge => 'Large';

  @override
  String get controlSizeSubtitle =>
      'Automatic follows your input: compact for a mouse or trackpad, larger for touch and pen.';

  @override
  String get controlSizeTitle => 'Control size';

  @override
  String get copied => 'Copied';

  @override
  String get copyToClipboard => 'Copy to clipboard';

  @override
  String get create => 'Create';

  @override
  String get cut => 'Cut';

  @override
  String degreesValue(Object value) {
    return '$value°';
  }

  @override
  String get delete => 'Delete';

  @override
  String get desktopSoftware => 'Desktop Software.';

  @override
  String deviceScreenResolution(Object resolution) {
    return 'Device Screen Resolution: $resolution';
  }

  @override
  String dimensionsValue(Object width, Object height) {
    return '$width × $height';
  }

  @override
  String get discard => 'Discard';

  @override
  String get discardAndOpen => 'Discard and Open';

  @override
  String get discardCurrentDocumentQuestion => 'Discard current document?';

  @override
  String downloadAsFile(Object fileName) {
    return 'Download as $fileName';
  }

  @override
  String get dropFileAddLayer => 'Add as New Layer';

  @override
  String get dropFileOpen => 'Open File';

  @override
  String get dropFilePrompt => 'Open the file, add it as a new layer, or keep it beside the canvas as a reference?';

  @override
  String get dropFileReference => 'Use as Reference';

  @override
  String get dropFileTitle => 'File Dropped';

  @override
  String get duplicate => 'Duplicate';

  @override
  String duplicatedOnLayer(Object layerName) {
    return 'Duplicated on $layerName';
  }

  @override
  String get editText => 'Edit Text';

  @override
  String get effectBlur => 'Blur';

  @override
  String get effectBrightness => 'Brightness';

  @override
  String get effectContrast => 'Contrast';

  @override
  String get effectGrayscale => 'Grayscale';

  @override
  String get effectHueRotation => 'Hue';

  @override
  String get effectIntensity => 'Intensity';

  @override
  String get effectNoise => 'Noise';

  @override
  String get effectPixelate => 'Pixelate';

  @override
  String get effects => 'Effects';

  @override
  String get effectSaturation => 'Saturation';

  @override
  String get effectShadow => 'Shadow';

  @override
  String get effectSharpness => 'Sharpness';

  @override
  String get effectSize => 'Size';

  @override
  String get effectVignette => 'Vignette';

  @override
  String get enterYourTextHere => 'Enter your text here...';

  @override
  String errorProcessingFile(Object error) {
    return 'Error processing file: $error';
  }

  @override
  String errorReadingFile(Object error) {
    return 'Error reading file: $error';
  }

  @override
  String get exportedLabel => 'Exported';

  @override
  String get exportingLabel => 'Exporting...';

  @override
  String get exportLabel => 'Export...';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportTooltip => 'Export...';

  @override
  String failedToLoadImage(Object error) {
    return 'Failed to load image: $error';
  }

  @override
  String fileFormatNotSupported(Object extension) {
    return 'File format .$extension is not supported';
  }

  @override
  String fileFormatNotSupportedOnPlatform(Object extension) {
    return 'File format .$extension is not supported on this platform';
  }

  @override
  String get fileNotFound => 'File not found';

  @override
  String get fillCloseGaps => 'Close gaps';

  @override
  String get fillColor => 'Fill Color';

  @override
  String get fillExpand => 'Expand under lines';

  @override
  String get fingerTapGesturesSubtitle =>
      'On a touchscreen, tap with two fingers to undo and with three fingers to redo. Touch and hold opens the quick menu.';

  @override
  String get fingerTapGesturesTitle => 'Finger tap gestures';

  @override
  String get flipHorizontalTooltip => 'Flip Horizontal';

  @override
  String get flipVerticalTooltip => 'Flip Vertical';

  @override
  String get flutterAttribution => 'Attribution';

  @override
  String get fontColor => 'Font Color';

  @override
  String get fontSizeLabel => 'Font Size';

  @override
  String get fpaintLoadImage => 'fPaint Load Image';

  @override
  String get fromClipboard => 'From Clipboard';

  @override
  String get gestureRedo => 'Redo';

  @override
  String get gestureUndo => 'Undo';

  @override
  String get githubRepo => 'GitHub Repo';

  @override
  String get gradientColorAdd => 'Add color stop';

  @override
  String get gradientColorRemove => 'Remove color stop';

  @override
  String get gradientColors => 'Gradient Colors';

  @override
  String get gradientPointColor => 'Gradient Point Color';

  @override
  String get gradientStopPosition => 'Position';

  @override
  String get hatchAngle => 'Angle';

  @override
  String get hatchCrossed => 'Cross-hatch';

  @override
  String get hatchCurve => 'Curve';

  @override
  String get hatchLength => 'Length';

  @override
  String get hatchLineWidth => 'Line weight';

  @override
  String get hatchSpacing => 'Spacing';

  @override
  String get hatchTaper => 'Taper';

  @override
  String get height => 'Height';

  @override
  String get hexColor => 'Hex Color';

  @override
  String get hexColorCopiedToClipboard => 'Hex Color copied to clipboard';

  @override
  String get imageDimensionsMustBePositive => 'Image dimensions must be positive.';

  @override
  String get imageSize => 'Image Size...';

  @override
  String get imageSizeHint => 'Scales every layer to the new size.';

  @override
  String get imageSizeTitle => 'Image Size';

  @override
  String get importLabel => 'Open...';

  @override
  String get importTooltip => 'Open...';

  @override
  String get invalidImageSizeDimensionsMustBeNumbers => 'Invalid image size: Dimensions must be numbers.';

  @override
  String get italic => 'Italic';

  @override
  String get keepProportions => 'Keep proportions';

  @override
  String get keepSaveBackupsSubtitle =>
      'Before overwriting a saved file, keep up to 3 timestamped backups of the previous version.';

  @override
  String get keepSaveBackupsTitle => 'Keep Save Backups';

  @override
  String get keyboardShortcuts => 'Keyboard Shortcuts';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'French';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSpanish => 'Spanish';

  @override
  String get languageSubtitle => 'Choose app language or follow system';

  @override
  String get languageSystem => 'System default';

  @override
  String get layerAdd => 'Add Layer';

  @override
  String get layerAddAbove => 'Add a layer above';

  @override
  String get layerBackgroundColor => 'Background Color';

  @override
  String get layerBlend => 'Blend: ';

  @override
  String get layerBlendMode => 'Blend Mode';

  @override
  String get layerChangeBlendMode => 'Change Blend Mode';

  @override
  String get layerClippedToBelow => 'Clipped to the layer below';

  @override
  String get layerClipToBelow => 'Clip to the layer below';

  @override
  String get layerDelete => 'Delete this layer';

  @override
  String get layerEditsLocked => 'Edits locked';

  @override
  String get layerHidden => 'Hidden';

  @override
  String get layerHide => 'Hide layer';

  @override
  String get layerHideAllOthers => 'Hide all other layers';

  @override
  String layerLockedForEditing(Object layerName) {
    return '$layerName is locked for editing.';
  }

  @override
  String get layerLockEdits => 'Lock layer edits';

  @override
  String get layerLockTransparency => 'Lock transparency';

  @override
  String get layerMergeBelow => 'Merge to below layer';

  @override
  String get layerModify => 'Modify';

  @override
  String get layerNameTitle => 'Layer Name';

  @override
  String get layerOpacity => 'Opacity: ';

  @override
  String get layerPickerNoLayerFound => 'No visible layer has a pixel here.';

  @override
  String layerPickerSelected(Object layerName) {
    return 'Selected $layerName';
  }

  @override
  String get layerPickerTooltip => 'Pick layer and color from canvas';

  @override
  String get layerReleaseClip => 'Stop clipping to the layer below';

  @override
  String get layerRename => 'Rename layer';

  @override
  String get layerShow => 'Show layer';

  @override
  String get layerShowAll => 'Show all layers';

  @override
  String get layerToggleVisibility => 'Hide/Show this layer';

  @override
  String get layerTransparencyLocked => 'Transparency locked';

  @override
  String layerTransparencyLockedForErasing(Object layerName) {
    return 'The transparency of $layerName is locked. Unlock it to erase.';
  }

  @override
  String get layerUnlockEdits => 'Unlock layer edits';

  @override
  String get layerUnlockTransparency => 'Unlock transparency';

  @override
  String get menuTooltip => 'Menu';

  @override
  String get mobileApp => 'Mobile app.';

  @override
  String get moreOptions => 'More options';

  @override
  String get newCanvasSize => 'New Canvas Size';

  @override
  String get newFromClipboard => 'New from Clipboard';

  @override
  String get no => 'No';

  @override
  String get openTitle => 'Open';

  @override
  String get paletteAddColor => 'Add the current color';

  @override
  String paletteDefaultName(Object number) {
    return 'Palette $number';
  }

  @override
  String get paletteDelete => 'Delete this palette';

  @override
  String paletteDeleted(Object name) {
    return 'Palette $name deleted';
  }

  @override
  String get paletteEmpty => 'Keep the colors you use together here.';

  @override
  String get paletteFromArtwork => 'New from this artwork';

  @override
  String get paletteFromPicture => 'New from a picture';

  @override
  String get paletteName => 'Palette name';

  @override
  String get paletteNoColors => 'This picture has no colors to keep.';

  @override
  String get paletteNoneYet => 'New palette';

  @override
  String get paletteOptions => 'Choose or make a palette';

  @override
  String get paletteRemoveColor => 'Remove this color';

  @override
  String get paletteRename => 'Rename this palette';

  @override
  String get palettes => 'My palettes';

  @override
  String paletteSaved(Object name) {
    return 'Saved $name to My palettes';
  }

  @override
  String get paste => 'Paste';

  @override
  String get pencilSize => 'Pencil Size';

  @override
  String get penOnlyDrawingAutoEnabled => 'Pen detected: only the pen draws now, and touch moves the view.';

  @override
  String get penOnlyDrawingSubtitle =>
      'When enabled, drawing tools accept pen input only; touch remains available for canvas navigation.';

  @override
  String get penOnlyDrawingTitle => 'Pen-only drawing';

  @override
  String percentageValue(Object value) {
    return '$value%';
  }

  @override
  String get pickColorFromCanvas => 'Pick color from canvas';

  @override
  String pixelsValue(Object value) {
    return '$value px';
  }

  @override
  String get platforms => 'Available on...';

  @override
  String get previewUnavailable => 'Preview unavailable';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get quickShapeSubtitle =>
      'Pause at the end of a stroke to turn it into a clean line, arc, ellipse, rectangle or polygon.';

  @override
  String get quickShapeTitle => 'Snap shapes on hold';

  @override
  String get quitWithoutSaving => 'Quit Without Saving';

  @override
  String get recentFilesLabel => 'Recent';

  @override
  String get referenceChoose => 'Choose another picture';

  @override
  String get referenceClose => 'Close the reference picture';

  @override
  String get referenceFit => 'Show the whole picture';

  @override
  String get referenceMakePalette => 'Make a palette from this picture';

  @override
  String get referencePickHint => 'Tap to pick a color. Pinch or scroll to zoom.';

  @override
  String get referencePicture => 'Reference picture';

  @override
  String get referenceResize => 'Resize the reference picture';

  @override
  String get refreshTopColors => 'Refresh colors';

  @override
  String get resetViewRotation => 'Reset Rotation';

  @override
  String get resizeRotate => 'Resize / Rotate';

  @override
  String get rotateCanvasTooltip => 'Rotate Canvas 90° CW';

  @override
  String get ruler => 'Ruler';

  @override
  String get rulerAngle => 'Ruler angle';

  @override
  String get rulerCenter => 'Center the ruler';

  @override
  String get rulerMoveHint => 'Drag to move the ruler. Double-tap to make it horizontal, then vertical.';

  @override
  String get rulerTurnHint => 'Drag to swing the ruler around its other end';

  @override
  String get runOnMostBrowsers => 'Run on any OS with most browsers.';

  @override
  String saveAsFile(Object fileName) {
    return 'Save as $fileName';
  }

  @override
  String savedBrushDefaultName(Object style, Object size) {
    return '$style $size px';
  }

  @override
  String savedBrushDeleted(Object name) {
    return 'Deleted $name';
  }

  @override
  String get savedBrushes => 'My brushes';

  @override
  String get savedBrushName => 'Brush name';

  @override
  String get savedBrushOptions => 'Brush options';

  @override
  String get savedBrushRename => 'Rename brush';

  @override
  String get savedBrushSave => 'Save this brush';

  @override
  String get savedLabel => 'Saved';

  @override
  String get saveLabel => 'Save';

  @override
  String get savingLabel => 'Saving...';

  @override
  String get scale => 'Scale';

  @override
  String get selectionAllLayers => 'All layers';

  @override
  String get selectionIsHidden => 'Selection is hidden.';

  @override
  String get settings => 'Settings...';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get shapeArc => 'Arc';

  @override
  String get shapeEllipse => 'Ellipse';

  @override
  String get shapePolygon => 'Polygon';

  @override
  String get shapePolyline => 'Polyline';

  @override
  String get shortcutAddToSelection => 'Add to Selection';

  @override
  String get shortcutAlternateSeparator => 'or';

  @override
  String get shortcutCategoryEditing => 'Editing';

  @override
  String get shortcutCategoryFile => 'File Operations';

  @override
  String get shortcutCategorySelection => 'Selection';

  @override
  String get shortcutCategoryView => 'View';

  @override
  String get shortcutClickCanvas => 'Click';

  @override
  String get shortcutCopy => 'Copy';

  @override
  String get shortcutDecreaseBrushSize => 'Decrease Brush Size';

  @override
  String get shortcutDragOrScroll => 'Drag or scroll';

  @override
  String get shortcutDragSelection => 'Drag Selection';

  @override
  String get shortcutDuplicateNewLayer => 'Duplicate on New Layer';

  @override
  String get shortcutDuplicateSameLayer => 'Duplicate in Same Layer';

  @override
  String get shortcutEraseSelection => 'Erase Selection';

  @override
  String get shortcutFitCanvasToView => 'Fit Canvas to View';

  @override
  String get shortcutFloodFillSampleAllLayers => 'Flood Fill: Sample All Layers';

  @override
  String get shortcutIncreaseBrushSize => 'Increase Brush Size';

  @override
  String get shortcutIntersectWithSelection => 'Intersect with Selection';

  @override
  String get shortcutNewLayer => 'New Layer';

  @override
  String get shortcutQuickMenu => 'Quick Menu (tools, colors, size)';

  @override
  String get shortcutResizeBrushDrag => 'Resize Brush';

  @override
  String get shortcutRightClickOrHold => 'Right-click or touch-and-hold';

  @override
  String get shortcutRightDragSelection => 'Right-drag';

  @override
  String get shortcutRotateViewClockwise => 'Rotate View Clockwise';

  @override
  String get shortcutRotateViewCounterClockwise => 'Rotate View Counter-Clockwise';

  @override
  String get shortcutRotateViewDrag => 'Rotate View (mouse)';

  @override
  String get shortcutRotateViewTwist => 'Rotate View (trackpad or touch)';

  @override
  String get shortcutSelectAll => 'Select All';

  @override
  String get shortcutSelectLayerAtPixel => 'Select Layer at Tapped Pixel';

  @override
  String get shortcutSubtractFromSelection => 'Subtract from Selection';

  @override
  String shortcutToolName(String tool) {
    return '$tool Tool';
  }

  @override
  String get shortcutTwoFingerTwist => 'Two-finger twist';

  @override
  String get shortcutWandSampleAllLayers => 'Edge Detection: Sample All Layers';

  @override
  String get shortcutZoomIn => 'Zoom In';

  @override
  String get shortcutZoomOut => 'Zoom Out';

  @override
  String get sidePanelLayersSection => 'Layers';

  @override
  String get sidePanelToolsSection => 'Tools';

  @override
  String get startOver => 'New...';

  @override
  String get startOverTooltip => 'New...';

  @override
  String get strokeStabilizer => 'Stabilizer';

  @override
  String get symmetry => 'Symmetry';

  @override
  String get symmetryBoth => 'Mirror in four quadrants';

  @override
  String get symmetryHorizontal => 'Mirror top and bottom';

  @override
  String get symmetryMirrorSegments => 'Mirror each segment';

  @override
  String get symmetryMoveCenter => 'Drag to move the symmetry center. Double-tap to recenter it.';

  @override
  String get symmetryRadial => 'Repeat around the center';

  @override
  String get symmetryResetAxis => 'Center the axis';

  @override
  String get symmetryRotateAxis => 'Drag to rotate the symmetry axis';

  @override
  String get symmetrySegments => 'Segments';

  @override
  String get symmetryVertical => 'Mirror left and right';

  @override
  String get textAlignCenter => 'Center';

  @override
  String get textAlignLeft => 'Left';

  @override
  String get textAlignRight => 'Right';

  @override
  String get textColor => 'Text Color';

  @override
  String get textStyle => 'Text Style';

  @override
  String get toggleShell => 'Toggle Shell';

  @override
  String get tolerance => 'Tolerance';

  @override
  String get toolAdd => 'Add';

  @override
  String get toolBlurBrush => 'Blur Brush';

  @override
  String get toolBrush => 'Brush';

  @override
  String get toolCircle => 'Circle';

  @override
  String get toolCrop => 'Crop';

  @override
  String get toolEraser => 'Eraser';

  @override
  String get toolFill => 'Fill';

  @override
  String get toolHalftone => 'Halftone';

  @override
  String get toolHatching => 'Hatching';

  @override
  String get toolHatchMarks => 'Hatch marks';

  @override
  String get toolInvert => 'Invert';

  @override
  String get toolLasso => 'Lasso';

  @override
  String get toolLine => 'Line';

  @override
  String get toolLinearGradient => 'Linear Gradient';

  @override
  String get toolMagic => 'Edge Detection';

  @override
  String get toolPaintBucket => 'Paint Bucket';

  @override
  String get toolPencil => 'Pencil';

  @override
  String get toolRadialGradient => 'Radial Gradient';

  @override
  String get toolRectangle => 'Rectangle';

  @override
  String get toolRemove => 'Remove';

  @override
  String get toolSectionBrush => 'Brush';

  @override
  String get toolSectionElements => 'Elements';

  @override
  String get toolSelectionBrush => 'Selection Brush';

  @override
  String get toolSelector => 'Selector';

  @override
  String get toolSmudge => 'Smudge';

  @override
  String get toolSolid => 'Solid';

  @override
  String get toolText => 'Text';

  @override
  String topColors(Object count) {
    return 'Top $count colors';
  }

  @override
  String get trackpadPressureSubtitle =>
      'Press harder on a Force Touch trackpad to paint wider Brush strokes. The Pencil keeps a constant width.';

  @override
  String get trackpadPressureTitle => 'Trackpad pressure';

  @override
  String get transform => 'Transform';

  @override
  String get translate => 'Translate';

  @override
  String get undo => 'Undo';

  @override
  String get unsavedChanges => 'Unsaved Changes';

  @override
  String get unsavedChangesDiscardAndOpenPrompt =>
      'You have unsaved changes. Do you want to discard them and open the new file?';

  @override
  String get unsavedChangesIndicatorTooltip => 'Document has unsaved changes';

  @override
  String get unsavedChangesQuitPrompt => 'You have unsaved changes. Do you want to quit anyway?';

  @override
  String get updateAndRestart => 'Update and Restart';

  @override
  String updateAvailable(Object version) {
    return 'fPaint $version is available.';
  }

  @override
  String updateAvailableTooltip(Object version) {
    return 'Update to fPaint $version and restart';
  }

  @override
  String get updateCheckFailed => 'Could not check for updates. Check your connection and try again.';

  @override
  String get updateChecking => 'Checking for updates...';

  @override
  String get updateFailed => 'Update failed';

  @override
  String get updateFailedInvalidBuild => 'The downloaded update is damaged. Try again later.';

  @override
  String get updateFailedNetwork => 'The update could not be downloaded. Check your connection and try again.';

  @override
  String updateFailedNotWritable(Object folder) {
    return 'fPaint cannot write in $folder. Move fPaint to a folder you can write in, then update again.';
  }

  @override
  String get updateFailedUnpack => 'The downloaded update could not be unpacked.';

  @override
  String get updateInstalling => 'Downloading the update...';

  @override
  String get updateUpToDate => 'fPaint is up to date.';

  @override
  String get webBrowser => 'Web Browser';

  @override
  String get welcomeInvitation => 'Draw anywhere to begin';

  @override
  String get width => 'Width';
}
