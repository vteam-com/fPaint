import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/l10n/app_localizations_en.dart';
import 'package:fpaint/l10n/app_localizations_es.dart';
import 'package:fpaint/l10n/app_localizations_fr.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('es'), Locale('fr')];

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About fPaint'**
  String get about;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} (build {build})'**
  String aboutVersion(Object version, Object build);

  /// No description provided for @addAsNewLayer.
  ///
  /// In en, this message translates to:
  /// **'Add as new layer'**
  String get addAsNewLayer;

  /// No description provided for @addText.
  ///
  /// In en, this message translates to:
  /// **'Add Text'**
  String get addText;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @availablePlatforms.
  ///
  /// In en, this message translates to:
  /// **'Available Platforms'**
  String get availablePlatforms;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @blendModeColorBurnDescription.
  ///
  /// In en, this message translates to:
  /// **'Darkens the destination by increasing contrast based on the source color.'**
  String get blendModeColorBurnDescription;

  /// No description provided for @blendModeColorBurnLabel.
  ///
  /// In en, this message translates to:
  /// **'Color Burn'**
  String get blendModeColorBurnLabel;

  /// No description provided for @blendModeColorDescription.
  ///
  /// In en, this message translates to:
  /// **'Uses the source\'s hue and saturation, but keeps the destination\'s luminance.'**
  String get blendModeColorDescription;

  /// No description provided for @blendModeColorDodgeDescription.
  ///
  /// In en, this message translates to:
  /// **'Brightens the destination by reducing contrast based on the source color.'**
  String get blendModeColorDodgeDescription;

  /// No description provided for @blendModeColorDodgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Color Dodge'**
  String get blendModeColorDodgeLabel;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get blendModeColorLabel;

  /// No description provided for @blendModeDarkenDescription.
  ///
  /// In en, this message translates to:
  /// **'Keeps the darker color of the source and destination pixels.'**
  String get blendModeDarkenDescription;

  /// No description provided for @blendModeDarkenLabel.
  ///
  /// In en, this message translates to:
  /// **'Darken'**
  String get blendModeDarkenLabel;

  /// No description provided for @blendModeDifferenceDescription.
  ///
  /// In en, this message translates to:
  /// **'Subtracts the darker of the source and destination colors from the lighter one.'**
  String get blendModeDifferenceDescription;

  /// No description provided for @blendModeDifferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get blendModeDifferenceLabel;

  /// No description provided for @blendModeExclusionDescription.
  ///
  /// In en, this message translates to:
  /// **'Like Difference, but with lower contrast.'**
  String get blendModeExclusionDescription;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Exclusion'**
  String get blendModeExclusionLabel;

  /// No description provided for @blendModeHardLightDescription.
  ///
  /// In en, this message translates to:
  /// **'Applies multiply or screen based on the source color\'s intensity, creating a strong contrast.'**
  String get blendModeHardLightDescription;

  /// No description provided for @blendModeHardLightLabel.
  ///
  /// In en, this message translates to:
  /// **'Hard Light'**
  String get blendModeHardLightLabel;

  /// No description provided for @blendModeHueDescription.
  ///
  /// In en, this message translates to:
  /// **'Uses the source\'s hue and the destination\'s saturation and luminance.'**
  String get blendModeHueDescription;

  /// No description provided for @blendModeHueLabel.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get blendModeHueLabel;

  /// No description provided for @blendModeLightenDescription.
  ///
  /// In en, this message translates to:
  /// **'Keeps the lighter color of the source and destination pixels.'**
  String get blendModeLightenDescription;

  /// No description provided for @blendModeLightenLabel.
  ///
  /// In en, this message translates to:
  /// **'Lighten'**
  String get blendModeLightenLabel;

  /// No description provided for @blendModeLinearDodgeDescription.
  ///
  /// In en, this message translates to:
  /// **'Adds the source and destination colors, clamping at white.'**
  String get blendModeLinearDodgeDescription;

  /// No description provided for @blendModeLinearDodgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Linear Dodge (Add)'**
  String get blendModeLinearDodgeLabel;

  /// No description provided for @blendModeLuminosityDescription.
  ///
  /// In en, this message translates to:
  /// **'Uses the source\'s luminance and the destination\'s hue and saturation.'**
  String get blendModeLuminosityDescription;

  /// No description provided for @blendModeLuminosityLabel.
  ///
  /// In en, this message translates to:
  /// **'Luminosity'**
  String get blendModeLuminosityLabel;

  /// No description provided for @blendModeMultiplyDescription.
  ///
  /// In en, this message translates to:
  /// **'Multiplies the source and destination colors, resulting in a darker output.'**
  String get blendModeMultiplyDescription;

  /// No description provided for @blendModeMultiplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Multiply'**
  String get blendModeMultiplyLabel;

  /// No description provided for @blendModeNormalDescription.
  ///
  /// In en, this message translates to:
  /// **'Places the source image over the destination without blending.'**
  String get blendModeNormalDescription;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get blendModeNormalLabel;

  /// No description provided for @blendModeOverlayDescription.
  ///
  /// In en, this message translates to:
  /// **'Combines multiply and screen modes: darkens dark areas, and lightens light areas.'**
  String get blendModeOverlayDescription;

  /// No description provided for @blendModeOverlayLabel.
  ///
  /// In en, this message translates to:
  /// **'Overlay'**
  String get blendModeOverlayLabel;

  /// No description provided for @blendModeSaturationDescription.
  ///
  /// In en, this message translates to:
  /// **'Uses the source\'s saturation and the destination\'s hue and luminance.'**
  String get blendModeSaturationDescription;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get blendModeSaturationLabel;

  /// No description provided for @blendModeScreenDescription.
  ///
  /// In en, this message translates to:
  /// **'Multiplies the inverses of the source and destination colors, resulting in a lighter output.'**
  String get blendModeScreenDescription;

  /// No description provided for @blendModeScreenLabel.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get blendModeScreenLabel;

  /// No description provided for @blendModeSoftLightDescription.
  ///
  /// In en, this message translates to:
  /// **'Softens the contrast by darkening or lightening the destination depending on the source.'**
  String get blendModeSoftLightDescription;

  /// No description provided for @blendModeSoftLightLabel.
  ///
  /// In en, this message translates to:
  /// **'Soft Light'**
  String get blendModeSoftLightLabel;

  /// No description provided for @bold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get bold;

  /// No description provided for @browseFiles.
  ///
  /// In en, this message translates to:
  /// **'Browse Files...'**
  String get browseFiles;

  /// No description provided for @brushCategoryInking.
  ///
  /// In en, this message translates to:
  /// **'Inking'**
  String get brushCategoryInking;

  /// No description provided for @brushCategoryLines.
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get brushCategoryLines;

  /// No description provided for @brushCategorySketching.
  ///
  /// In en, this message translates to:
  /// **'Sketching'**
  String get brushCategorySketching;

  /// No description provided for @brushColor.
  ///
  /// In en, this message translates to:
  /// **'Brush Color'**
  String get brushColor;

  /// No description provided for @brushLibrary.
  ///
  /// In en, this message translates to:
  /// **'Brush library'**
  String get brushLibrary;

  /// No description provided for @brushSize.
  ///
  /// In en, this message translates to:
  /// **'Brush Size'**
  String get brushSize;

  /// No description provided for @brushSizeSliderEdgeLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get brushSizeSliderEdgeLeft;

  /// No description provided for @brushSizeSliderEdgeRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get brushSizeSliderEdgeRight;

  /// No description provided for @brushSizeSliderEdgeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shown on the canvas while the side panel is collapsed or closed. Put it under your free hand.'**
  String get brushSizeSliderEdgeSubtitle;

  /// No description provided for @brushSizeSliderEdgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Brush size slider'**
  String get brushSizeSliderEdgeTitle;

  /// No description provided for @brushStyle.
  ///
  /// In en, this message translates to:
  /// **'Brush Style'**
  String get brushStyle;

  /// No description provided for @brushStyleCrossHatch.
  ///
  /// In en, this message translates to:
  /// **'Cross-hatch'**
  String get brushStyleCrossHatch;

  /// No description provided for @brushStyleDash.
  ///
  /// In en, this message translates to:
  /// **'Dash'**
  String get brushStyleDash;

  /// No description provided for @brushStyleDashDot.
  ///
  /// In en, this message translates to:
  /// **'Dash-Dot'**
  String get brushStyleDashDot;

  /// No description provided for @brushStyleDotted.
  ///
  /// In en, this message translates to:
  /// **'Dotted'**
  String get brushStyleDotted;

  /// No description provided for @brushStyleGrain.
  ///
  /// In en, this message translates to:
  /// **'Grain'**
  String get brushStyleGrain;

  /// No description provided for @brushStyleHatch.
  ///
  /// In en, this message translates to:
  /// **'Hatch'**
  String get brushStyleHatch;

  /// No description provided for @brushStyleHatchMarks.
  ///
  /// In en, this message translates to:
  /// **'Hatch marks'**
  String get brushStyleHatchMarks;

  /// No description provided for @brushStyleSlash.
  ///
  /// In en, this message translates to:
  /// **'Slash'**
  String get brushStyleSlash;

  /// No description provided for @brushStyleSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get brushStyleSoft;

  /// No description provided for @brushStyleSolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get brushStyleSolid;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @canvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas Size...'**
  String get canvas;

  /// No description provided for @canvasDimensionsMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Canvas dimensions must be positive.'**
  String get canvasDimensionsMustBePositive;

  /// No description provided for @canvasSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Canvas Size'**
  String get canvasSizeTitle;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get checkForUpdates;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @colorHue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get colorHue;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get colorLabel;

  /// No description provided for @colorLightness.
  ///
  /// In en, this message translates to:
  /// **'Lightness'**
  String get colorLightness;

  /// No description provided for @colorOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get colorOpacity;

  /// No description provided for @colorPickerModeSliders.
  ///
  /// In en, this message translates to:
  /// **'Sliders'**
  String get colorPickerModeSliders;

  /// No description provided for @colorPickerModeWheel.
  ///
  /// In en, this message translates to:
  /// **'Wheel'**
  String get colorPickerModeWheel;

  /// No description provided for @colorTolerance.
  ///
  /// In en, this message translates to:
  /// **'Color Tolerance'**
  String get colorTolerance;

  /// No description provided for @colorUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage {percentage}'**
  String colorUsage(Object percentage);

  /// No description provided for @contentAlignment.
  ///
  /// In en, this message translates to:
  /// **'Content Alignment'**
  String get contentAlignment;

  /// No description provided for @controlSizeAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get controlSizeAutomatic;

  /// No description provided for @controlSizeCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get controlSizeCompact;

  /// No description provided for @controlSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get controlSizeLarge;

  /// No description provided for @controlSizeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic follows your input: compact for a mouse or trackpad, larger for touch and pen.'**
  String get controlSizeSubtitle;

  /// No description provided for @controlSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Control size'**
  String get controlSizeTitle;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @copyToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy to clipboard'**
  String get copyToClipboard;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @cut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get cut;

  /// No description provided for @degreesValue.
  ///
  /// In en, this message translates to:
  /// **'{value}°'**
  String degreesValue(Object value);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @desktopSoftware.
  ///
  /// In en, this message translates to:
  /// **'Desktop Software.'**
  String get desktopSoftware;

  /// No description provided for @deviceScreenResolution.
  ///
  /// In en, this message translates to:
  /// **'Device Screen Resolution: {resolution}'**
  String deviceScreenResolution(Object resolution);

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'{width} × {height}'**
  String dimensionsValue(Object width, Object height);

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @discardAndOpen.
  ///
  /// In en, this message translates to:
  /// **'Discard and Open'**
  String get discardAndOpen;

  /// No description provided for @discardCurrentDocumentQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard current document?'**
  String get discardCurrentDocumentQuestion;

  /// No description provided for @downloadAsFile.
  ///
  /// In en, this message translates to:
  /// **'Download as {fileName}'**
  String downloadAsFile(Object fileName);

  /// No description provided for @dropFileAddLayer.
  ///
  /// In en, this message translates to:
  /// **'Add as New Layer'**
  String get dropFileAddLayer;

  /// No description provided for @dropFileOpen.
  ///
  /// In en, this message translates to:
  /// **'Open File'**
  String get dropFileOpen;

  /// No description provided for @dropFilePrompt.
  ///
  /// In en, this message translates to:
  /// **'Open the file, add it as a new layer, or keep it beside the canvas as a reference?'**
  String get dropFilePrompt;

  /// No description provided for @dropFileReference.
  ///
  /// In en, this message translates to:
  /// **'Use as Reference'**
  String get dropFileReference;

  /// No description provided for @dropFileTitle.
  ///
  /// In en, this message translates to:
  /// **'File Dropped'**
  String get dropFileTitle;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @duplicatedOnLayer.
  ///
  /// In en, this message translates to:
  /// **'Duplicated on {layerName}'**
  String duplicatedOnLayer(Object layerName);

  /// No description provided for @editText.
  ///
  /// In en, this message translates to:
  /// **'Edit Text'**
  String get editText;

  /// No description provided for @effectBlur.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get effectBlur;

  /// No description provided for @effectBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get effectBrightness;

  /// No description provided for @effectContrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get effectContrast;

  /// No description provided for @effectGrayscale.
  ///
  /// In en, this message translates to:
  /// **'Grayscale'**
  String get effectGrayscale;

  /// No description provided for @effectHueRotation.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get effectHueRotation;

  /// No description provided for @effectIntensity.
  ///
  /// In en, this message translates to:
  /// **'Intensity'**
  String get effectIntensity;

  /// No description provided for @effectNoise.
  ///
  /// In en, this message translates to:
  /// **'Noise'**
  String get effectNoise;

  /// No description provided for @effectPixelate.
  ///
  /// In en, this message translates to:
  /// **'Pixelate'**
  String get effectPixelate;

  /// No description provided for @effects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get effects;

  /// No description provided for @effectSaturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get effectSaturation;

  /// No description provided for @effectShadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get effectShadow;

  /// No description provided for @effectSharpness.
  ///
  /// In en, this message translates to:
  /// **'Sharpness'**
  String get effectSharpness;

  /// No description provided for @effectSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get effectSize;

  /// No description provided for @effectVignette.
  ///
  /// In en, this message translates to:
  /// **'Vignette'**
  String get effectVignette;

  /// No description provided for @enterYourTextHere.
  ///
  /// In en, this message translates to:
  /// **'Enter your text here...'**
  String get enterYourTextHere;

  /// No description provided for @errorProcessingFile.
  ///
  /// In en, this message translates to:
  /// **'Error processing file: {error}'**
  String errorProcessingFile(Object error);

  /// No description provided for @errorReadingFile.
  ///
  /// In en, this message translates to:
  /// **'Error reading file: {error}'**
  String errorReadingFile(Object error);

  /// No description provided for @exportedLabel.
  ///
  /// In en, this message translates to:
  /// **'Exported'**
  String get exportedLabel;

  /// No description provided for @exportingLabel.
  ///
  /// In en, this message translates to:
  /// **'Exporting...'**
  String get exportingLabel;

  /// No description provided for @exportLabel.
  ///
  /// In en, this message translates to:
  /// **'Export...'**
  String get exportLabel;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportTooltip.
  ///
  /// In en, this message translates to:
  /// **'Export...'**
  String get exportTooltip;

  /// No description provided for @failedToLoadImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image: {error}'**
  String failedToLoadImage(Object error);

  /// No description provided for @fileFormatNotSupported.
  ///
  /// In en, this message translates to:
  /// **'File format .{extension} is not supported'**
  String fileFormatNotSupported(Object extension);

  /// No description provided for @fileFormatNotSupportedOnPlatform.
  ///
  /// In en, this message translates to:
  /// **'File format .{extension} is not supported on this platform'**
  String fileFormatNotSupportedOnPlatform(Object extension);

  /// No description provided for @fileNotFound.
  ///
  /// In en, this message translates to:
  /// **'File not found'**
  String get fileNotFound;

  /// No description provided for @fillCloseGaps.
  ///
  /// In en, this message translates to:
  /// **'Close gaps'**
  String get fillCloseGaps;

  /// No description provided for @fillColor.
  ///
  /// In en, this message translates to:
  /// **'Fill Color'**
  String get fillColor;

  /// No description provided for @fillExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand under lines'**
  String get fillExpand;

  /// No description provided for @fingerTapGesturesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'On a touchscreen, tap with two fingers to undo and with three fingers to redo. Touch and hold opens the quick menu.'**
  String get fingerTapGesturesSubtitle;

  /// No description provided for @fingerTapGesturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Finger tap gestures'**
  String get fingerTapGesturesTitle;

  /// No description provided for @flipHorizontalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Flip Horizontal'**
  String get flipHorizontalTooltip;

  /// No description provided for @flipVerticalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Flip Vertical'**
  String get flipVerticalTooltip;

  /// No description provided for @flutterAttribution.
  ///
  /// In en, this message translates to:
  /// **'Attribution'**
  String get flutterAttribution;

  /// No description provided for @fontColor.
  ///
  /// In en, this message translates to:
  /// **'Font Color'**
  String get fontColor;

  /// No description provided for @fontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get fontSizeLabel;

  /// No description provided for @fpaintLoadImage.
  ///
  /// In en, this message translates to:
  /// **'fPaint Load Image'**
  String get fpaintLoadImage;

  /// No description provided for @fromClipboard.
  ///
  /// In en, this message translates to:
  /// **'From Clipboard'**
  String get fromClipboard;

  /// No description provided for @gestureRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get gestureRedo;

  /// No description provided for @gestureUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get gestureUndo;

  /// No description provided for @githubRepo.
  ///
  /// In en, this message translates to:
  /// **'GitHub Repo'**
  String get githubRepo;

  /// No description provided for @gradientColorAdd.
  ///
  /// In en, this message translates to:
  /// **'Add color stop'**
  String get gradientColorAdd;

  /// No description provided for @gradientColorRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove color stop'**
  String get gradientColorRemove;

  /// No description provided for @gradientColors.
  ///
  /// In en, this message translates to:
  /// **'Gradient Colors'**
  String get gradientColors;

  /// No description provided for @gradientPointColor.
  ///
  /// In en, this message translates to:
  /// **'Gradient Point Color'**
  String get gradientPointColor;

  /// No description provided for @gradientStopPosition.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get gradientStopPosition;

  /// No description provided for @hatchAngle.
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get hatchAngle;

  /// No description provided for @hatchCrossed.
  ///
  /// In en, this message translates to:
  /// **'Cross-hatch'**
  String get hatchCrossed;

  /// No description provided for @hatchCurve.
  ///
  /// In en, this message translates to:
  /// **'Curve'**
  String get hatchCurve;

  /// No description provided for @hatchLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get hatchLength;

  /// No description provided for @hatchLineWidth.
  ///
  /// In en, this message translates to:
  /// **'Line weight'**
  String get hatchLineWidth;

  /// No description provided for @hatchSpacing.
  ///
  /// In en, this message translates to:
  /// **'Spacing'**
  String get hatchSpacing;

  /// No description provided for @hatchTaper.
  ///
  /// In en, this message translates to:
  /// **'Taper'**
  String get hatchTaper;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @hexColor.
  ///
  /// In en, this message translates to:
  /// **'Hex Color'**
  String get hexColor;

  /// No description provided for @hexColorCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Hex Color copied to clipboard'**
  String get hexColorCopiedToClipboard;

  /// No description provided for @imageDimensionsMustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Image dimensions must be positive.'**
  String get imageDimensionsMustBePositive;

  /// No description provided for @imageSize.
  ///
  /// In en, this message translates to:
  /// **'Image Size...'**
  String get imageSize;

  /// No description provided for @imageSizeHint.
  ///
  /// In en, this message translates to:
  /// **'Scales every layer to the new size.'**
  String get imageSizeHint;

  /// No description provided for @imageSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Image Size'**
  String get imageSizeTitle;

  /// No description provided for @importLabel.
  ///
  /// In en, this message translates to:
  /// **'Open...'**
  String get importLabel;

  /// No description provided for @importTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open...'**
  String get importTooltip;

  /// No description provided for @invalidImageSizeDimensionsMustBeNumbers.
  ///
  /// In en, this message translates to:
  /// **'Invalid image size: Dimensions must be numbers.'**
  String get invalidImageSizeDimensionsMustBeNumbers;

  /// No description provided for @italic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get italic;

  /// No description provided for @keepProportions.
  ///
  /// In en, this message translates to:
  /// **'Keep proportions'**
  String get keepProportions;

  /// No description provided for @keepSaveBackupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Before overwriting a saved file, keep up to 3 timestamped backups of the previous version.'**
  String get keepSaveBackupsSubtitle;

  /// No description provided for @keepSaveBackupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep Save Backups'**
  String get keepSaveBackupsTitle;

  /// No description provided for @keyboardShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard Shortcuts'**
  String get keyboardShortcuts;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get languageFrench;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get languageSpanish;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose app language or follow system'**
  String get languageSubtitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @layerAdd.
  ///
  /// In en, this message translates to:
  /// **'Add Layer'**
  String get layerAdd;

  /// No description provided for @layerAddAbove.
  ///
  /// In en, this message translates to:
  /// **'Add a layer above'**
  String get layerAddAbove;

  /// No description provided for @layerBackgroundColor.
  ///
  /// In en, this message translates to:
  /// **'Background Color'**
  String get layerBackgroundColor;

  /// No description provided for @layerBlend.
  ///
  /// In en, this message translates to:
  /// **'Blend: '**
  String get layerBlend;

  /// No description provided for @layerBlendMode.
  ///
  /// In en, this message translates to:
  /// **'Blend Mode'**
  String get layerBlendMode;

  /// No description provided for @layerChangeBlendMode.
  ///
  /// In en, this message translates to:
  /// **'Change Blend Mode'**
  String get layerChangeBlendMode;

  /// No description provided for @layerClippedToBelow.
  ///
  /// In en, this message translates to:
  /// **'Clipped to the layer below'**
  String get layerClippedToBelow;

  /// No description provided for @layerClipToBelow.
  ///
  /// In en, this message translates to:
  /// **'Clip to the layer below'**
  String get layerClipToBelow;

  /// No description provided for @layerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this layer'**
  String get layerDelete;

  /// No description provided for @layerEditsLocked.
  ///
  /// In en, this message translates to:
  /// **'Edits locked'**
  String get layerEditsLocked;

  /// No description provided for @layerHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get layerHidden;

  /// No description provided for @layerHide.
  ///
  /// In en, this message translates to:
  /// **'Hide layer'**
  String get layerHide;

  /// No description provided for @layerHideAllOthers.
  ///
  /// In en, this message translates to:
  /// **'Hide all other layers'**
  String get layerHideAllOthers;

  /// No description provided for @layerLockedForEditing.
  ///
  /// In en, this message translates to:
  /// **'{layerName} is locked for editing.'**
  String layerLockedForEditing(Object layerName);

  /// No description provided for @layerLockEdits.
  ///
  /// In en, this message translates to:
  /// **'Lock layer edits'**
  String get layerLockEdits;

  /// No description provided for @layerLockTransparency.
  ///
  /// In en, this message translates to:
  /// **'Lock transparency'**
  String get layerLockTransparency;

  /// No description provided for @layerMergeBelow.
  ///
  /// In en, this message translates to:
  /// **'Merge to below layer'**
  String get layerMergeBelow;

  /// No description provided for @layerModify.
  ///
  /// In en, this message translates to:
  /// **'Modify'**
  String get layerModify;

  /// No description provided for @layerNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Layer Name'**
  String get layerNameTitle;

  /// No description provided for @layerOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity: '**
  String get layerOpacity;

  /// No description provided for @layerPickerNoLayerFound.
  ///
  /// In en, this message translates to:
  /// **'No visible layer has a pixel here.'**
  String get layerPickerNoLayerFound;

  /// No description provided for @layerPickerSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected {layerName}'**
  String layerPickerSelected(Object layerName);

  /// No description provided for @layerPickerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pick layer and color from canvas'**
  String get layerPickerTooltip;

  /// No description provided for @layerReleaseClip.
  ///
  /// In en, this message translates to:
  /// **'Stop clipping to the layer below'**
  String get layerReleaseClip;

  /// No description provided for @layerRename.
  ///
  /// In en, this message translates to:
  /// **'Rename layer'**
  String get layerRename;

  /// No description provided for @layerShow.
  ///
  /// In en, this message translates to:
  /// **'Show layer'**
  String get layerShow;

  /// No description provided for @layerShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all layers'**
  String get layerShowAll;

  /// No description provided for @layerToggleVisibility.
  ///
  /// In en, this message translates to:
  /// **'Hide/Show this layer'**
  String get layerToggleVisibility;

  /// No description provided for @layerTransparencyLocked.
  ///
  /// In en, this message translates to:
  /// **'Transparency locked'**
  String get layerTransparencyLocked;

  /// No description provided for @layerTransparencyLockedForErasing.
  ///
  /// In en, this message translates to:
  /// **'The transparency of {layerName} is locked. Unlock it to erase.'**
  String layerTransparencyLockedForErasing(Object layerName);

  /// No description provided for @layerUnlockEdits.
  ///
  /// In en, this message translates to:
  /// **'Unlock layer edits'**
  String get layerUnlockEdits;

  /// No description provided for @layerUnlockTransparency.
  ///
  /// In en, this message translates to:
  /// **'Unlock transparency'**
  String get layerUnlockTransparency;

  /// No description provided for @menuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menuTooltip;

  /// No description provided for @mobileApp.
  ///
  /// In en, this message translates to:
  /// **'Mobile app.'**
  String get mobileApp;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @newCanvasSize.
  ///
  /// In en, this message translates to:
  /// **'New Canvas Size'**
  String get newCanvasSize;

  /// No description provided for @newFromClipboard.
  ///
  /// In en, this message translates to:
  /// **'New from Clipboard'**
  String get newFromClipboard;

  /// REVIEWED
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @openTitle.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openTitle;

  /// No description provided for @paletteAddColor.
  ///
  /// In en, this message translates to:
  /// **'Add the current color'**
  String get paletteAddColor;

  /// No description provided for @paletteDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Palette {number}'**
  String paletteDefaultName(Object number);

  /// No description provided for @paletteDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this palette'**
  String get paletteDelete;

  /// No description provided for @paletteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Palette {name} deleted'**
  String paletteDeleted(Object name);

  /// No description provided for @paletteEmpty.
  ///
  /// In en, this message translates to:
  /// **'Keep the colors you use together here.'**
  String get paletteEmpty;

  /// No description provided for @paletteFromArtwork.
  ///
  /// In en, this message translates to:
  /// **'New from this artwork'**
  String get paletteFromArtwork;

  /// No description provided for @paletteFromPicture.
  ///
  /// In en, this message translates to:
  /// **'New from a picture'**
  String get paletteFromPicture;

  /// No description provided for @paletteName.
  ///
  /// In en, this message translates to:
  /// **'Palette name'**
  String get paletteName;

  /// No description provided for @paletteNoColors.
  ///
  /// In en, this message translates to:
  /// **'This picture has no colors to keep.'**
  String get paletteNoColors;

  /// No description provided for @paletteNoneYet.
  ///
  /// In en, this message translates to:
  /// **'New palette'**
  String get paletteNoneYet;

  /// No description provided for @paletteOptions.
  ///
  /// In en, this message translates to:
  /// **'Choose or make a palette'**
  String get paletteOptions;

  /// No description provided for @paletteRemoveColor.
  ///
  /// In en, this message translates to:
  /// **'Remove this color'**
  String get paletteRemoveColor;

  /// No description provided for @paletteRename.
  ///
  /// In en, this message translates to:
  /// **'Rename this palette'**
  String get paletteRename;

  /// No description provided for @palettes.
  ///
  /// In en, this message translates to:
  /// **'My palettes'**
  String get palettes;

  /// No description provided for @paletteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name} to My palettes'**
  String paletteSaved(Object name);

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @pencilSize.
  ///
  /// In en, this message translates to:
  /// **'Pencil Size'**
  String get pencilSize;

  /// No description provided for @penOnlyDrawingAutoEnabled.
  ///
  /// In en, this message translates to:
  /// **'Pen detected: only the pen draws now, and touch moves the view.'**
  String get penOnlyDrawingAutoEnabled;

  /// No description provided for @penOnlyDrawingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When enabled, drawing tools accept pen input only; touch remains available for canvas navigation.'**
  String get penOnlyDrawingSubtitle;

  /// No description provided for @penOnlyDrawingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pen-only drawing'**
  String get penOnlyDrawingTitle;

  /// No description provided for @percentageValue.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percentageValue(Object value);

  /// No description provided for @pickColorFromCanvas.
  ///
  /// In en, this message translates to:
  /// **'Pick color from canvas'**
  String get pickColorFromCanvas;

  /// No description provided for @pixelsValue.
  ///
  /// In en, this message translates to:
  /// **'{value} px'**
  String pixelsValue(Object value);

  /// No description provided for @platforms.
  ///
  /// In en, this message translates to:
  /// **'Available on...'**
  String get platforms;

  /// No description provided for @previewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get previewUnavailable;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @quickShapeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pause at the end of a stroke to turn it into a clean line, arc, ellipse, rectangle or polygon.'**
  String get quickShapeSubtitle;

  /// No description provided for @quickShapeTitle.
  ///
  /// In en, this message translates to:
  /// **'Snap shapes on hold'**
  String get quickShapeTitle;

  /// No description provided for @quitWithoutSaving.
  ///
  /// In en, this message translates to:
  /// **'Quit Without Saving'**
  String get quitWithoutSaving;

  /// No description provided for @recentFilesLabel.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentFilesLabel;

  /// No description provided for @referenceChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose another picture'**
  String get referenceChoose;

  /// No description provided for @referenceClose.
  ///
  /// In en, this message translates to:
  /// **'Close the reference picture'**
  String get referenceClose;

  /// No description provided for @referenceFit.
  ///
  /// In en, this message translates to:
  /// **'Show the whole picture'**
  String get referenceFit;

  /// No description provided for @referenceMakePalette.
  ///
  /// In en, this message translates to:
  /// **'Make a palette from this picture'**
  String get referenceMakePalette;

  /// No description provided for @referencePickHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to pick a color. Pinch or scroll to zoom.'**
  String get referencePickHint;

  /// No description provided for @referencePicture.
  ///
  /// In en, this message translates to:
  /// **'Reference picture'**
  String get referencePicture;

  /// No description provided for @referenceResize.
  ///
  /// In en, this message translates to:
  /// **'Resize the reference picture'**
  String get referenceResize;

  /// No description provided for @refreshTopColors.
  ///
  /// In en, this message translates to:
  /// **'Refresh colors'**
  String get refreshTopColors;

  /// No description provided for @resetViewRotation.
  ///
  /// In en, this message translates to:
  /// **'Reset Rotation'**
  String get resetViewRotation;

  /// No description provided for @resizeRotate.
  ///
  /// In en, this message translates to:
  /// **'Resize / Rotate'**
  String get resizeRotate;

  /// No description provided for @rotateCanvasTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rotate Canvas 90° CW'**
  String get rotateCanvasTooltip;

  /// No description provided for @ruler.
  ///
  /// In en, this message translates to:
  /// **'Ruler'**
  String get ruler;

  /// No description provided for @rulerAngle.
  ///
  /// In en, this message translates to:
  /// **'Ruler angle'**
  String get rulerAngle;

  /// No description provided for @rulerCenter.
  ///
  /// In en, this message translates to:
  /// **'Center the ruler'**
  String get rulerCenter;

  /// No description provided for @rulerMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to move the ruler. Double-tap to make it horizontal, then vertical.'**
  String get rulerMoveHint;

  /// No description provided for @rulerTurnHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to swing the ruler around its other end'**
  String get rulerTurnHint;

  /// No description provided for @runOnMostBrowsers.
  ///
  /// In en, this message translates to:
  /// **'Run on any OS with most browsers.'**
  String get runOnMostBrowsers;

  /// No description provided for @saveAsFile.
  ///
  /// In en, this message translates to:
  /// **'Save as {fileName}'**
  String saveAsFile(Object fileName);

  /// No description provided for @savedBrushDefaultName.
  ///
  /// In en, this message translates to:
  /// **'{style} {size} px'**
  String savedBrushDefaultName(Object style, Object size);

  /// No description provided for @savedBrushDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String savedBrushDeleted(Object name);

  /// No description provided for @savedBrushes.
  ///
  /// In en, this message translates to:
  /// **'My brushes'**
  String get savedBrushes;

  /// No description provided for @savedBrushName.
  ///
  /// In en, this message translates to:
  /// **'Brush name'**
  String get savedBrushName;

  /// No description provided for @savedBrushOptions.
  ///
  /// In en, this message translates to:
  /// **'Brush options'**
  String get savedBrushOptions;

  /// No description provided for @savedBrushRename.
  ///
  /// In en, this message translates to:
  /// **'Rename brush'**
  String get savedBrushRename;

  /// No description provided for @savedBrushSave.
  ///
  /// In en, this message translates to:
  /// **'Save this brush'**
  String get savedBrushSave;

  /// No description provided for @savedLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedLabel;

  /// No description provided for @saveLabel.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveLabel;

  /// No description provided for @savingLabel.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingLabel;

  /// No description provided for @scale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get scale;

  /// No description provided for @selectionAllLayers.
  ///
  /// In en, this message translates to:
  /// **'All layers'**
  String get selectionAllLayers;

  /// No description provided for @selectionIsHidden.
  ///
  /// In en, this message translates to:
  /// **'Selection is hidden.'**
  String get selectionIsHidden;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings...'**
  String get settings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @shapeArc.
  ///
  /// In en, this message translates to:
  /// **'Arc'**
  String get shapeArc;

  /// No description provided for @shapeEllipse.
  ///
  /// In en, this message translates to:
  /// **'Ellipse'**
  String get shapeEllipse;

  /// No description provided for @shapePolygon.
  ///
  /// In en, this message translates to:
  /// **'Polygon'**
  String get shapePolygon;

  /// No description provided for @shapePolyline.
  ///
  /// In en, this message translates to:
  /// **'Polyline'**
  String get shapePolyline;

  /// No description provided for @shortcutAddToSelection.
  ///
  /// In en, this message translates to:
  /// **'Add to Selection'**
  String get shortcutAddToSelection;

  /// No description provided for @shortcutAlternateSeparator.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get shortcutAlternateSeparator;

  /// No description provided for @shortcutCategoryEditing.
  ///
  /// In en, this message translates to:
  /// **'Editing'**
  String get shortcutCategoryEditing;

  /// No description provided for @shortcutCategoryFile.
  ///
  /// In en, this message translates to:
  /// **'File Operations'**
  String get shortcutCategoryFile;

  /// No description provided for @shortcutCategorySelection.
  ///
  /// In en, this message translates to:
  /// **'Selection'**
  String get shortcutCategorySelection;

  /// No description provided for @shortcutCategoryView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get shortcutCategoryView;

  /// No description provided for @shortcutClickCanvas.
  ///
  /// In en, this message translates to:
  /// **'Click'**
  String get shortcutClickCanvas;

  /// No description provided for @shortcutCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get shortcutCopy;

  /// No description provided for @shortcutDecreaseBrushSize.
  ///
  /// In en, this message translates to:
  /// **'Decrease Brush Size'**
  String get shortcutDecreaseBrushSize;

  /// No description provided for @shortcutDragOrScroll.
  ///
  /// In en, this message translates to:
  /// **'Drag or scroll'**
  String get shortcutDragOrScroll;

  /// No description provided for @shortcutDragSelection.
  ///
  /// In en, this message translates to:
  /// **'Drag Selection'**
  String get shortcutDragSelection;

  /// No description provided for @shortcutDuplicateNewLayer.
  ///
  /// In en, this message translates to:
  /// **'Duplicate on New Layer'**
  String get shortcutDuplicateNewLayer;

  /// No description provided for @shortcutDuplicateSameLayer.
  ///
  /// In en, this message translates to:
  /// **'Duplicate in Same Layer'**
  String get shortcutDuplicateSameLayer;

  /// No description provided for @shortcutEraseSelection.
  ///
  /// In en, this message translates to:
  /// **'Erase Selection'**
  String get shortcutEraseSelection;

  /// No description provided for @shortcutFitCanvasToView.
  ///
  /// In en, this message translates to:
  /// **'Fit Canvas to View'**
  String get shortcutFitCanvasToView;

  /// No description provided for @shortcutFloodFillSampleAllLayers.
  ///
  /// In en, this message translates to:
  /// **'Flood Fill: Sample All Layers'**
  String get shortcutFloodFillSampleAllLayers;

  /// No description provided for @shortcutIncreaseBrushSize.
  ///
  /// In en, this message translates to:
  /// **'Increase Brush Size'**
  String get shortcutIncreaseBrushSize;

  /// No description provided for @shortcutIntersectWithSelection.
  ///
  /// In en, this message translates to:
  /// **'Intersect with Selection'**
  String get shortcutIntersectWithSelection;

  /// No description provided for @shortcutNewLayer.
  ///
  /// In en, this message translates to:
  /// **'New Layer'**
  String get shortcutNewLayer;

  /// No description provided for @shortcutQuickMenu.
  ///
  /// In en, this message translates to:
  /// **'Quick Menu (tools, colors, size)'**
  String get shortcutQuickMenu;

  /// No description provided for @shortcutResizeBrushDrag.
  ///
  /// In en, this message translates to:
  /// **'Resize Brush'**
  String get shortcutResizeBrushDrag;

  /// No description provided for @shortcutRightClickOrHold.
  ///
  /// In en, this message translates to:
  /// **'Right-click or touch-and-hold'**
  String get shortcutRightClickOrHold;

  /// No description provided for @shortcutRightDragSelection.
  ///
  /// In en, this message translates to:
  /// **'Right-drag'**
  String get shortcutRightDragSelection;

  /// No description provided for @shortcutRotateViewClockwise.
  ///
  /// In en, this message translates to:
  /// **'Rotate View Clockwise'**
  String get shortcutRotateViewClockwise;

  /// No description provided for @shortcutRotateViewCounterClockwise.
  ///
  /// In en, this message translates to:
  /// **'Rotate View Counter-Clockwise'**
  String get shortcutRotateViewCounterClockwise;

  /// No description provided for @shortcutRotateViewDrag.
  ///
  /// In en, this message translates to:
  /// **'Rotate View (mouse)'**
  String get shortcutRotateViewDrag;

  /// No description provided for @shortcutRotateViewTwist.
  ///
  /// In en, this message translates to:
  /// **'Rotate View (trackpad or touch)'**
  String get shortcutRotateViewTwist;

  /// No description provided for @shortcutSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get shortcutSelectAll;

  /// No description provided for @shortcutSelectLayerAtPixel.
  ///
  /// In en, this message translates to:
  /// **'Select Layer at Tapped Pixel'**
  String get shortcutSelectLayerAtPixel;

  /// No description provided for @shortcutSubtractFromSelection.
  ///
  /// In en, this message translates to:
  /// **'Subtract from Selection'**
  String get shortcutSubtractFromSelection;

  /// No description provided for @shortcutToolName.
  ///
  /// In en, this message translates to:
  /// **'{tool} Tool'**
  String shortcutToolName(String tool);

  /// No description provided for @shortcutTwoFingerTwist.
  ///
  /// In en, this message translates to:
  /// **'Two-finger twist'**
  String get shortcutTwoFingerTwist;

  /// No description provided for @shortcutWandSampleAllLayers.
  ///
  /// In en, this message translates to:
  /// **'Edge Detection: Sample All Layers'**
  String get shortcutWandSampleAllLayers;

  /// No description provided for @shortcutZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom In'**
  String get shortcutZoomIn;

  /// No description provided for @shortcutZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom Out'**
  String get shortcutZoomOut;

  /// No description provided for @sidePanelLayersSection.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get sidePanelLayersSection;

  /// No description provided for @sidePanelToolsSection.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get sidePanelToolsSection;

  /// No description provided for @startOver.
  ///
  /// In en, this message translates to:
  /// **'New...'**
  String get startOver;

  /// No description provided for @startOverTooltip.
  ///
  /// In en, this message translates to:
  /// **'New...'**
  String get startOverTooltip;

  /// No description provided for @strokeStabilizer.
  ///
  /// In en, this message translates to:
  /// **'Stabilizer'**
  String get strokeStabilizer;

  /// No description provided for @symmetry.
  ///
  /// In en, this message translates to:
  /// **'Symmetry'**
  String get symmetry;

  /// No description provided for @symmetryBoth.
  ///
  /// In en, this message translates to:
  /// **'Mirror in four quadrants'**
  String get symmetryBoth;

  /// No description provided for @symmetryHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Mirror top and bottom'**
  String get symmetryHorizontal;

  /// No description provided for @symmetryMirrorSegments.
  ///
  /// In en, this message translates to:
  /// **'Mirror each segment'**
  String get symmetryMirrorSegments;

  /// No description provided for @symmetryMoveCenter.
  ///
  /// In en, this message translates to:
  /// **'Drag to move the symmetry center. Double-tap to recenter it.'**
  String get symmetryMoveCenter;

  /// No description provided for @symmetryRadial.
  ///
  /// In en, this message translates to:
  /// **'Repeat around the center'**
  String get symmetryRadial;

  /// No description provided for @symmetryResetAxis.
  ///
  /// In en, this message translates to:
  /// **'Center the axis'**
  String get symmetryResetAxis;

  /// No description provided for @symmetryRotateAxis.
  ///
  /// In en, this message translates to:
  /// **'Drag to rotate the symmetry axis'**
  String get symmetryRotateAxis;

  /// No description provided for @symmetrySegments.
  ///
  /// In en, this message translates to:
  /// **'Segments'**
  String get symmetrySegments;

  /// No description provided for @symmetryVertical.
  ///
  /// In en, this message translates to:
  /// **'Mirror left and right'**
  String get symmetryVertical;

  /// No description provided for @textAlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get textAlignCenter;

  /// No description provided for @textAlignLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get textAlignLeft;

  /// No description provided for @textAlignRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get textAlignRight;

  /// No description provided for @textColor.
  ///
  /// In en, this message translates to:
  /// **'Text Color'**
  String get textColor;

  /// No description provided for @textStyle.
  ///
  /// In en, this message translates to:
  /// **'Text Style'**
  String get textStyle;

  /// No description provided for @toggleShell.
  ///
  /// In en, this message translates to:
  /// **'Toggle Shell'**
  String get toggleShell;

  /// No description provided for @tolerance.
  ///
  /// In en, this message translates to:
  /// **'Tolerance'**
  String get tolerance;

  /// No description provided for @toolAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get toolAdd;

  /// No description provided for @toolBlurBrush.
  ///
  /// In en, this message translates to:
  /// **'Blur Brush'**
  String get toolBlurBrush;

  /// No description provided for @toolBrush.
  ///
  /// In en, this message translates to:
  /// **'Brush'**
  String get toolBrush;

  /// No description provided for @toolCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get toolCircle;

  /// No description provided for @toolCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get toolCrop;

  /// No description provided for @toolEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get toolEraser;

  /// No description provided for @toolFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get toolFill;

  /// No description provided for @toolHalftone.
  ///
  /// In en, this message translates to:
  /// **'Halftone'**
  String get toolHalftone;

  /// No description provided for @toolHatching.
  ///
  /// In en, this message translates to:
  /// **'Hatching'**
  String get toolHatching;

  /// No description provided for @toolHatchMarks.
  ///
  /// In en, this message translates to:
  /// **'Hatch marks'**
  String get toolHatchMarks;

  /// No description provided for @toolInvert.
  ///
  /// In en, this message translates to:
  /// **'Invert'**
  String get toolInvert;

  /// No description provided for @toolLasso.
  ///
  /// In en, this message translates to:
  /// **'Lasso'**
  String get toolLasso;

  /// No description provided for @toolLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get toolLine;

  /// No description provided for @toolLinearGradient.
  ///
  /// In en, this message translates to:
  /// **'Linear Gradient'**
  String get toolLinearGradient;

  /// No description provided for @toolMagic.
  ///
  /// In en, this message translates to:
  /// **'Edge Detection'**
  String get toolMagic;

  /// No description provided for @toolPaintBucket.
  ///
  /// In en, this message translates to:
  /// **'Paint Bucket'**
  String get toolPaintBucket;

  /// No description provided for @toolPencil.
  ///
  /// In en, this message translates to:
  /// **'Pencil'**
  String get toolPencil;

  /// No description provided for @toolRadialGradient.
  ///
  /// In en, this message translates to:
  /// **'Radial Gradient'**
  String get toolRadialGradient;

  /// No description provided for @toolRectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get toolRectangle;

  /// No description provided for @toolRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get toolRemove;

  /// No description provided for @toolSectionBrush.
  ///
  /// In en, this message translates to:
  /// **'Brush'**
  String get toolSectionBrush;

  /// No description provided for @toolSectionElements.
  ///
  /// In en, this message translates to:
  /// **'Elements'**
  String get toolSectionElements;

  /// No description provided for @toolSelectionBrush.
  ///
  /// In en, this message translates to:
  /// **'Selection Brush'**
  String get toolSelectionBrush;

  /// No description provided for @toolSelector.
  ///
  /// In en, this message translates to:
  /// **'Selector'**
  String get toolSelector;

  /// No description provided for @toolSmudge.
  ///
  /// In en, this message translates to:
  /// **'Smudge'**
  String get toolSmudge;

  /// No description provided for @toolSolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get toolSolid;

  /// No description provided for @toolText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get toolText;

  /// No description provided for @topColors.
  ///
  /// In en, this message translates to:
  /// **'Top {count} colors'**
  String topColors(Object count);

  /// No description provided for @trackpadPressureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Press harder on a Force Touch trackpad to paint wider Brush strokes. The Pencil keeps a constant width.'**
  String get trackpadPressureSubtitle;

  /// No description provided for @trackpadPressureTitle.
  ///
  /// In en, this message translates to:
  /// **'Trackpad pressure'**
  String get trackpadPressureTitle;

  /// No description provided for @transform.
  ///
  /// In en, this message translates to:
  /// **'Transform'**
  String get transform;

  /// No description provided for @translate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translate;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @unsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved Changes'**
  String get unsavedChanges;

  /// No description provided for @unsavedChangesDiscardAndOpenPrompt.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Do you want to discard them and open the new file?'**
  String get unsavedChangesDiscardAndOpenPrompt;

  /// No description provided for @unsavedChangesIndicatorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Document has unsaved changes'**
  String get unsavedChangesIndicatorTooltip;

  /// No description provided for @unsavedChangesQuitPrompt.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Do you want to quit anyway?'**
  String get unsavedChangesQuitPrompt;

  /// No description provided for @updateAndRestart.
  ///
  /// In en, this message translates to:
  /// **'Update and Restart'**
  String get updateAndRestart;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'fPaint {version} is available.'**
  String updateAvailable(Object version);

  /// No description provided for @updateAvailableTooltip.
  ///
  /// In en, this message translates to:
  /// **'Update to fPaint {version} and restart'**
  String updateAvailableTooltip(Object version);

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates. Check your connection and try again.'**
  String get updateCheckFailed;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get updateChecking;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get updateFailed;

  /// No description provided for @updateFailedInvalidBuild.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update is damaged. Try again later.'**
  String get updateFailedInvalidBuild;

  /// No description provided for @updateFailedNetwork.
  ///
  /// In en, this message translates to:
  /// **'The update could not be downloaded. Check your connection and try again.'**
  String get updateFailedNetwork;

  /// No description provided for @updateFailedNotWritable.
  ///
  /// In en, this message translates to:
  /// **'fPaint cannot write in {folder}. Move fPaint to a folder you can write in, then update again.'**
  String updateFailedNotWritable(Object folder);

  /// No description provided for @updateFailedUnpack.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update could not be unpacked.'**
  String get updateFailedUnpack;

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Downloading the update...'**
  String get updateInstalling;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'fPaint is up to date.'**
  String get updateUpToDate;

  /// No description provided for @webBrowser.
  ///
  /// In en, this message translates to:
  /// **'Web Browser'**
  String get webBrowser;

  /// No description provided for @welcomeInvitation.
  ///
  /// In en, this message translates to:
  /// **'Draw anywhere to begin'**
  String get welcomeInvitation;

  /// No description provided for @width.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get width;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'es', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
