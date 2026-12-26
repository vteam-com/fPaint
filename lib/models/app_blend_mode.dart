import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

// ORA `composite-op` identifiers (SVG compositing names).
const String _oraSourceOver = 'svg:source-over';
const String _oraDarken = 'svg:darken';
const String _oraMultiply = 'svg:multiply';
const String _oraColorBurn = 'svg:color-burn';
const String _oraLighten = 'svg:lighten';
const String _oraScreen = 'svg:screen';
const String _oraColorDodge = 'svg:color-dodge';
const String _oraPlus = 'svg:plus';
const String _oraOverlay = 'svg:overlay';
const String _oraSoftLight = 'svg:soft-light';
const String _oraHardLight = 'svg:hard-light';
const String _oraDifference = 'svg:difference';
const String _oraExclusion = 'svg:exclusion';
const String _oraHue = 'svg:hue';
const String _oraSaturation = 'svg:saturation';
const String _oraColor = 'svg:color';
const String _oraLuminosity = 'svg:luminosity';

// SketchBook LayerModel blend ordinals, in SketchBook's own layer-mode menu
// order. Linear Dodge has no SketchBook equivalent.
const int _sketchBookNormal = 0;
const int _sketchBookMultiply = 1;
const int _sketchBookScreen = 2;
const int _sketchBookOverlay = 3;
const int _sketchBookDarken = 4;
const int _sketchBookLighten = 5;
const int _sketchBookColorDodge = 6;
const int _sketchBookColorBurn = 7;
const int _sketchBookHardLight = 8;
const int _sketchBookSoftLight = 9;
const int _sketchBookDifference = 10;
const int _sketchBookExclusion = 11;
const int _sketchBookHue = 12;
const int _sketchBookSaturation = 13;
const int _sketchBookColor = 14;
const int _sketchBookLuminosity = 15;

/// Every layer blend mode fPaint supports, in blend-mode menu order.
///
/// This is the single source of truth for the blend-mode menu and for every
/// codec's blend-mode identifier, so a mode added here is offered in the UI and
/// read and written by each format at once. Modes a format cannot express carry
/// a null identifier for it and fall back to [normal] there.
enum AppBlendMode {
  /// Places the layer over the ones below without blending.
  normal(
    ui.BlendMode.srcOver,
    oraCompositeOp: _oraSourceOver,
    psdKey: img.PsdBlendMode.normal,
    sketchBookOrdinal: _sketchBookNormal,
  ),

  /// Keeps the darker of the two colours.
  darken(
    ui.BlendMode.darken,
    oraCompositeOp: _oraDarken,
    psdKey: img.PsdBlendMode.darken,
    sketchBookOrdinal: _sketchBookDarken,
  ),

  /// Multiplies the colours, darkening the result.
  multiply(
    ui.BlendMode.multiply,
    oraCompositeOp: _oraMultiply,
    psdKey: img.PsdBlendMode.multiply,
    sketchBookOrdinal: _sketchBookMultiply,
  ),

  /// Darkens by increasing contrast.
  colorBurn(
    ui.BlendMode.colorBurn,
    oraCompositeOp: _oraColorBurn,
    psdKey: img.PsdBlendMode.colorBurn,
    sketchBookOrdinal: _sketchBookColorBurn,
  ),

  /// Keeps the lighter of the two colours.
  lighten(
    ui.BlendMode.lighten,
    oraCompositeOp: _oraLighten,
    psdKey: img.PsdBlendMode.lighten,
    sketchBookOrdinal: _sketchBookLighten,
  ),

  /// Multiplies the inverses, lightening the result.
  screen(
    ui.BlendMode.screen,
    oraCompositeOp: _oraScreen,
    psdKey: img.PsdBlendMode.screen,
    sketchBookOrdinal: _sketchBookScreen,
  ),

  /// Brightens by reducing contrast.
  colorDodge(
    ui.BlendMode.colorDodge,
    oraCompositeOp: _oraColorDodge,
    psdKey: img.PsdBlendMode.colorDodge,
    sketchBookOrdinal: _sketchBookColorDodge,
  ),

  /// Adds the colours, clamping at white.
  linearDodge(
    ui.BlendMode.plus,
    oraCompositeOp: _oraPlus,
    psdKey: img.PsdBlendMode.linearDodge,
  ),

  /// Multiplies dark areas and screens light ones.
  overlay(
    ui.BlendMode.overlay,
    oraCompositeOp: _oraOverlay,
    psdKey: img.PsdBlendMode.overlay,
    sketchBookOrdinal: _sketchBookOverlay,
  ),

  /// Gently darkens or lightens depending on the layer colour.
  softLight(
    ui.BlendMode.softLight,
    oraCompositeOp: _oraSoftLight,
    psdKey: img.PsdBlendMode.softLight,
    sketchBookOrdinal: _sketchBookSoftLight,
  ),

  /// Strongly multiplies or screens depending on the layer colour.
  hardLight(
    ui.BlendMode.hardLight,
    oraCompositeOp: _oraHardLight,
    psdKey: img.PsdBlendMode.hardLight,
    sketchBookOrdinal: _sketchBookHardLight,
  ),

  /// Subtracts the darker colour from the lighter one.
  difference(
    ui.BlendMode.difference,
    oraCompositeOp: _oraDifference,
    psdKey: img.PsdBlendMode.difference,
    sketchBookOrdinal: _sketchBookDifference,
  ),

  /// Like [difference], with lower contrast.
  exclusion(
    ui.BlendMode.exclusion,
    oraCompositeOp: _oraExclusion,
    psdKey: img.PsdBlendMode.exclusion,
    sketchBookOrdinal: _sketchBookExclusion,
  ),

  /// Takes the layer's hue.
  hue(
    ui.BlendMode.hue,
    oraCompositeOp: _oraHue,
    psdKey: img.PsdBlendMode.hue,
    sketchBookOrdinal: _sketchBookHue,
  ),

  /// Takes the layer's saturation.
  saturation(
    ui.BlendMode.saturation,
    oraCompositeOp: _oraSaturation,
    psdKey: img.PsdBlendMode.saturation,
    sketchBookOrdinal: _sketchBookSaturation,
  ),

  /// Takes the layer's hue and saturation.
  color(
    ui.BlendMode.color,
    oraCompositeOp: _oraColor,
    psdKey: img.PsdBlendMode.color,
    sketchBookOrdinal: _sketchBookColor,
  ),

  /// Takes the layer's luminance.
  luminosity(
    ui.BlendMode.luminosity,
    oraCompositeOp: _oraLuminosity,
    psdKey: img.PsdBlendMode.luminosity,
    sketchBookOrdinal: _sketchBookLuminosity,
  );

  const AppBlendMode(
    this.blendMode, {
    required this.oraCompositeOp,
    required this.psdKey,
    this.sketchBookOrdinal,
  });

  /// The Flutter compositor mode a layer with this blend mode paints with.
  final ui.BlendMode blendMode;

  /// The ORA `composite-op` attribute value.
  final String oraCompositeOp;

  /// The PSD blend-mode key (four-character code packed into an int).
  final int psdKey;

  /// The SketchBook TIFF LayerModel blend ordinal, or null when SketchBook has
  /// no equivalent.
  final int? sketchBookOrdinal;

  /// Returns the supported mode that paints with [blendMode], or null when
  /// fPaint does not offer it.
  static AppBlendMode? fromBlendMode(ui.BlendMode blendMode) =>
      values.where((AppBlendMode mode) => mode.blendMode == blendMode).firstOrNull;

  /// Returns the mode written as [compositeOp] in an ORA stack, or null.
  static AppBlendMode? fromOraCompositeOp(String compositeOp) =>
      values.where((AppBlendMode mode) => mode.oraCompositeOp == compositeOp).firstOrNull;

  /// Returns the mode stored as [psdKey] in a PSD layer record, or null.
  static AppBlendMode? fromPsdKey(int psdKey) => values.where((AppBlendMode mode) => mode.psdKey == psdKey).firstOrNull;

  /// Returns the mode stored as [ordinal] in a SketchBook LayerModel, or null.
  static AppBlendMode? fromSketchBookOrdinal(int ordinal) =>
      values.where((AppBlendMode mode) => mode.sketchBookOrdinal == ordinal).firstOrNull;
}
