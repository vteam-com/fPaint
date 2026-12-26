import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/files/file_ora.dart';
import 'package:fpaint/files/psd_constants.dart';
import 'package:fpaint/models/app_blend_mode.dart';
import 'package:image/image.dart' as img;

void main() {
  group('AppBlendMode', () {
    test('every mode paints with a distinct Flutter blend mode', () {
      final Set<ui.BlendMode> blendModes = AppBlendMode.values.map((AppBlendMode mode) => mode.blendMode).toSet();
      expect(blendModes, hasLength(AppBlendMode.values.length));
    });

    test('every format identifier is unique', () {
      final Iterable<String> oraOps = AppBlendMode.values.map((AppBlendMode mode) => mode.oraCompositeOp);
      final Iterable<int> psdKeys = AppBlendMode.values.map((AppBlendMode mode) => mode.psdKey);
      final Iterable<int> sketchBookOrdinals = AppBlendMode.values
          .map((AppBlendMode mode) => mode.sketchBookOrdinal)
          .whereType<int>();
      expect(oraOps.toSet(), hasLength(oraOps.length));
      expect(psdKeys.toSet(), hasLength(psdKeys.length));
      expect(sketchBookOrdinals.toSet(), hasLength(sketchBookOrdinals.length));
    });

    test('lookups round-trip every mode through each identifier', () {
      for (final AppBlendMode mode in AppBlendMode.values) {
        expect(AppBlendMode.fromBlendMode(mode.blendMode), mode);
        expect(AppBlendMode.fromOraCompositeOp(mode.oraCompositeOp), mode);
        expect(AppBlendMode.fromPsdKey(mode.psdKey), mode);
        final int? ordinal = mode.sketchBookOrdinal;
        if (ordinal != null) {
          expect(AppBlendMode.fromSketchBookOrdinal(ordinal), mode);
        }
      }
    });

    test('lookups return null for identifiers fPaint does not support', () {
      expect(AppBlendMode.fromBlendMode(ui.BlendMode.xor), isNull);
      expect(AppBlendMode.fromOraCompositeOp('svg:dst-in'), isNull);
      expect(AppBlendMode.fromPsdKey(img.PsdBlendMode.dissolve), isNull);
      expect(AppBlendMode.fromSketchBookOrdinal(99), isNull);
    });

    test('Linear Dodge has no SketchBook ordinal', () {
      expect(AppBlendMode.linearDodge.sketchBookOrdinal, isNull);
    });
  });

  group('codec blend-mode readers', () {
    test('PSD Linear Dodge imports as plus', () {
      expect(blendModeFromPsdBlendMode(img.PsdBlendMode.linearDodge), ui.BlendMode.plus);
    });

    test('PSD Pass Through, null and unsupported keys import as Normal', () {
      expect(blendModeFromPsdBlendMode(img.PsdBlendMode.passThrough), ui.BlendMode.srcOver);
      expect(blendModeFromPsdBlendMode(null), ui.BlendMode.srcOver);
      expect(blendModeFromPsdBlendMode(img.PsdBlendMode.dissolve), ui.BlendMode.srcOver);
    });

    test('ORA reads the legacy src-over spelling and unknown ops as Normal', () {
      expect(getBlendModeFromOraCompositOp('svg:src-over'), ui.BlendMode.srcOver);
      expect(getBlendModeFromOraCompositOp('svg:unknown'), ui.BlendMode.srcOver);
      expect(getBlendModeFromOraCompositOp('svg:difference'), ui.BlendMode.difference);
    });
  });
}
