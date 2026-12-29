import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/platform_modifiers.dart';
import 'package:fpaint/helpers/shortcut_tooltip.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/models/fill_region_options.dart';
import 'package:fpaint/models/selector_model.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/widget_test_harness.dart';

const ui.Rect _selectionRect = ui.Rect.fromLTWH(1, 1, 3, 3);

void main() {
  group('CanvasModifierChords.brushSizeDrag', () {
    test('requires Cmd+Option on Apple platforms', () {
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.macOS,
          isAltPressed: true,
          isControlPressed: false,
          isMetaPressed: true,
        ).brushSizeDrag,
        isTrue,
      );
    });

    test('requires Ctrl+Alt elsewhere', () {
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.windows,
          isAltPressed: true,
          isControlPressed: true,
          isMetaPressed: false,
        ).brushSizeDrag,
        isTrue,
      );
    });

    test('rejects a single modifier, which other canvas shortcuts claim', () {
      // Option alone is the eyedropper; Cmd/Ctrl alone is sample-all-layers.
      for (final TargetPlatform platform in <TargetPlatform>[TargetPlatform.macOS, TargetPlatform.windows]) {
        expect(
          CanvasModifierChords(
            platform: platform,
            isAltPressed: true,
            isControlPressed: false,
            isMetaPressed: false,
          ).brushSizeDrag,
          isFalse,
          reason: 'Alt alone must not arm the resize on $platform',
        );
        expect(
          CanvasModifierChords(
            platform: platform,
            isAltPressed: false,
            isControlPressed: true,
            isMetaPressed: true,
          ).brushSizeDrag,
          isFalse,
          reason: 'Ctrl/Cmd alone must not arm the resize on $platform',
        );
      }
    });

    test('does not accept the Windows chord on macOS', () {
      // Ctrl+Alt on a Mac must stay inert: Ctrl+click is the secondary click.
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.macOS,
          isAltPressed: true,
          isControlPressed: true,
          isMetaPressed: false,
        ).brushSizeDrag,
        isFalse,
      );
    });
  });

  group('brushSizeForDrag', () {
    test('grows dragging right and shrinks dragging left', () {
      const double start = 20;
      final double grown = brushSizeForDrag(startSize: start, screenDx: 40, minSize: 1, maxSize: 100);
      final double shrunk = brushSizeForDrag(startSize: start, screenDx: -40, minSize: 1, maxSize: 100);

      expect(grown, start + 40 / AppInteraction.brushSizeDragPixelsPerUnit);
      expect(shrunk, start - 40 / AppInteraction.brushSizeDragPixelsPerUnit);
      expect(grown, greaterThan(shrunk));
    });

    test('holds the start size when the pointer has not moved', () {
      expect(brushSizeForDrag(startSize: 12, screenDx: 0, minSize: 1, maxSize: 100), 12);
    });

    test('clamps to the tool range instead of running away', () {
      expect(brushSizeForDrag(startSize: 90, screenDx: 100000, minSize: 1, maxSize: 100), 100);
      expect(brushSizeForDrag(startSize: 10, screenDx: -100000, minSize: 1, maxSize: 100), 1);
    });

    test('a full pixel-brush sweep stays within one screen drag', () {
      // The whole 1..500 range should be reachable without re-gripping.
      final double sweep = AppLimits.pixelBrushSizeMax * AppInteraction.brushSizeDragPixelsPerUnit;
      expect(sweep, lessThanOrEqualTo(2500));
      expect(
        brushSizeForDrag(startSize: 1, screenDx: sweep, minSize: 1, maxSize: AppLimits.pixelBrushSizeMax.toDouble()),
        AppLimits.pixelBrushSizeMax.toDouble(),
      );
    });
  });
  group('brushSizeForWheelScroll', () {
    test('grows scrolling up and shrinks scrolling down', () {
      const double start = 20;
      // Negative scrollDelta.dy = scrolling up = grow.
      final double grown = brushSizeForWheelScroll(startSize: start, scrollDy: -120, minSize: 1, maxSize: 100);
      // Positive scrollDelta.dy = scrolling down = shrink.
      final double shrunk = brushSizeForWheelScroll(startSize: start, scrollDy: 120, minSize: 1, maxSize: 100);

      expect(grown, start + 120 / AppInteraction.brushSizeWheelScrollPixelsPerUnit);
      expect(shrunk, start - 120 / AppInteraction.brushSizeWheelScrollPixelsPerUnit);
      expect(grown, greaterThan(shrunk));
    });

    test('holds the start size when the wheel has not moved', () {
      expect(brushSizeForWheelScroll(startSize: 12, scrollDy: 0, minSize: 1, maxSize: 100), 12);
    });

    test('clamps to the tool range instead of running away', () {
      expect(brushSizeForWheelScroll(startSize: 90, scrollDy: -100000, minSize: 1, maxSize: 100), 100);
      expect(brushSizeForWheelScroll(startSize: 10, scrollDy: 100000, minSize: 1, maxSize: 100), 1);
    });
  });

  group('brushSizeForKeyStep', () {
    test('] grows and [ shrinks by the step ratio on large brushes', () {
      final double grown = brushSizeForKeyStep(startSize: 50, increase: true, minSize: 1, maxSize: 500);
      final double shrunk = brushSizeForKeyStep(startSize: 50, increase: false, minSize: 1, maxSize: 500);

      expect(grown, closeTo(50 * AppInteraction.brushSizeKeyStepRatio, 1e-9));
      expect(shrunk, closeTo(50 / AppInteraction.brushSizeKeyStepRatio, 1e-9));
    });

    test('moves at least the minimum step on tiny brushes', () {
      expect(
        brushSizeForKeyStep(startSize: 2, increase: true, minSize: 1, maxSize: 100),
        2 + AppInteraction.brushSizeKeyMinStep,
      );
      expect(
        brushSizeForKeyStep(startSize: 3, increase: false, minSize: 0.1, maxSize: 100),
        3 - AppInteraction.brushSizeKeyMinStep,
      );
    });

    test('clamps to the tool range', () {
      expect(brushSizeForKeyStep(startSize: 99, increase: true, minSize: 1, maxSize: 100), 100);
      expect(brushSizeForKeyStep(startSize: 1.5, increase: false, minSize: 1, maxSize: 100), 1);
    });
  });

  group('brush size slider fraction', () {
    test('maps the range ends to 0 and 1', () {
      expect(brushSizeToSliderFraction(size: 1, minSize: 1, maxSize: 100), 0);
      expect(brushSizeToSliderFraction(size: 100, minSize: 1, maxSize: 100), closeTo(1, 1e-9));
    });

    test('is logarithmic: the geometric middle sits at the half-way point', () {
      expect(brushSizeToSliderFraction(size: 10, minSize: 1, maxSize: 100), closeTo(0.5, 1e-9));
      expect(brushSizeFromSliderFraction(fraction: 0.5, minSize: 1, maxSize: 100), closeTo(10, 1e-9));
    });

    test('round-trips a size through the slider position', () {
      final double fraction = brushSizeToSliderFraction(size: 37, minSize: 0.1, maxSize: 500);
      expect(brushSizeFromSliderFraction(fraction: fraction, minSize: 0.1, maxSize: 500), closeTo(37, 1e-9));
    });

    test('clamps out-of-range inputs', () {
      expect(brushSizeToSliderFraction(size: 1000, minSize: 1, maxSize: 100), closeTo(1, 1e-9));
      expect(brushSizeFromSliderFraction(fraction: -1, minSize: 1, maxSize: 100), 1);
      expect(brushSizeFromSliderFraction(fraction: 2, minSize: 1, maxSize: 100), closeTo(100, 1e-9));
    });
  });

  group('stepBrushSize', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
    });

    test('adjusts the brush for a sized paint tool', () {
      appProvider.selectedTool = ToolKind.brush;
      appProvider.brushSize = 20;

      final double? grown = appProvider.stepBrushSize(increase: true);

      expect(grown, closeTo(20 * AppInteraction.brushSizeKeyStepRatio, 1e-9));
      expect(appProvider.brushSize, grown);
    });

    test('is a no-op for tools without a brush size', () {
      appProvider.selectedTool = ToolKind.fill;
      final double before = appProvider.brushSize;

      expect(appProvider.canAdjustBrushSize, isFalse);
      expect(appProvider.stepBrushSize(increase: true), isNull);
      expect(appProvider.brushSize, before);
    });

    test('leaves the text tool alone, which sizes its font separately', () {
      appProvider.selectedTool = ToolKind.text;
      expect(appProvider.canAdjustBrushSize, isFalse);
      expect(appProvider.stepBrushSize(increase: false), isNull);
    });

    test('the slider fraction writes through within the tool range', () {
      appProvider.selectedTool = ToolKind.smudge;

      expect(appProvider.applyBrushSizeSliderFraction(1), closeTo(AppLimits.pixelBrushSizeMax.toDouble(), 1e-9));
      expect(appProvider.brushSizeSliderFraction, closeTo(1, 1e-9));
      expect(appProvider.applyBrushSizeSliderFraction(0), appProvider.activeBrushSizeMin);
    });
  });

  group('applyBrushSizeDrag', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
    });

    test('writes the dragged size through to the brush', () {
      appProvider.selectedTool = ToolKind.brush;
      final double applied = appProvider.applyBrushSizeDrag(startSize: 20, screenDx: 40);

      expect(applied, 20 + 40 / AppInteraction.brushSizeDragPixelsPerUnit);
      expect(appProvider.brushSize, applied);
    });

    test('offers the wider pixel-brush range for smudge', () {
      appProvider.selectedTool = ToolKind.smudge;
      expect(appProvider.activeBrushSizeMax, AppLimits.pixelBrushSizeMax.toDouble());

      final double applied = appProvider.applyBrushSizeDrag(startSize: 100, screenDx: 100000);
      expect(applied, AppLimits.pixelBrushSizeMax.toDouble());
    });

    test('holds paint tools to the narrower slider range', () {
      appProvider.selectedTool = ToolKind.brush;
      expect(appProvider.activeBrushSizeMax, AppLimits.percentMax.toDouble());

      final double applied = appProvider.applyBrushSizeDrag(startSize: 50, screenDx: 100000);
      expect(applied, AppLimits.percentMax.toDouble());
    });

    test('never drags the size to zero or negative', () {
      appProvider.selectedTool = ToolKind.brush;
      final double applied = appProvider.applyBrushSizeDrag(startSize: 5, screenDx: -100000);

      expect(applied, greaterThan(0));
      expect(applied, appProvider.activeBrushSizeMin);
    });

    test('is absolute from the anchor, so a drag out and back restores the size', () {
      appProvider.selectedTool = ToolKind.brush;
      const double start = 30;

      appProvider.applyBrushSizeDrag(startSize: start, screenDx: 120);
      appProvider.applyBrushSizeDrag(startSize: start, screenDx: 60);
      final double back = appProvider.applyBrushSizeDrag(startSize: start, screenDx: 0);

      expect(back, start);
      expect(appProvider.brushSize, start);
    });
  });

  group('applyBrushSizeWheelScroll', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
    });

    test('writes the wheel size through to the brush', () {
      appProvider.selectedTool = ToolKind.brush;
      // Scrolling up grows the brush.
      final double applied = appProvider.applyBrushSizeWheelScroll(startSize: 20, scrollDy: -120);

      expect(applied, 20 + 120 / AppInteraction.brushSizeWheelScrollPixelsPerUnit);
      expect(appProvider.brushSize, applied);
    });

    test('offers the wider pixel-brush range for smudge', () {
      appProvider.selectedTool = ToolKind.smudge;
      expect(appProvider.activeBrushSizeMax, AppLimits.pixelBrushSizeMax.toDouble());

      final double applied = appProvider.applyBrushSizeWheelScroll(startSize: 100, scrollDy: -100000);
      expect(applied, AppLimits.pixelBrushSizeMax.toDouble());
    });

    test('never scrolls the size to zero or negative', () {
      appProvider.selectedTool = ToolKind.brush;
      final double applied = appProvider.applyBrushSizeWheelScroll(startSize: 5, scrollDy: 100000);

      expect(applied, greaterThan(0));
      expect(applied, appProvider.activeBrushSizeMin);
    });
  });
  group('CanvasModifierChords.primaryAlt', () {
    test('uses Option on Apple platforms', () {
      final bool result = const CanvasModifierChords(
        platform: TargetPlatform.macOS,
        isAltPressed: true,
        isControlPressed: false,
      ).primaryAlt;

      expect(result, isTrue);
    });

    test('ignores Control on Apple platforms', () {
      final bool result = const CanvasModifierChords(
        platform: TargetPlatform.iOS,
        isAltPressed: false,
        isControlPressed: true,
      ).primaryAlt;

      expect(result, isFalse);
    });

    test('uses Control on non-Apple platforms', () {
      final bool result = const CanvasModifierChords(
        platform: TargetPlatform.windows,
        isAltPressed: false,
        isControlPressed: true,
      ).primaryAlt;

      expect(result, isTrue);
    });

    test('ignores Option on non-Apple platforms', () {
      final bool result = const CanvasModifierChords(
        platform: TargetPlatform.linux,
        isAltPressed: true,
        isControlPressed: false,
      ).primaryAlt;

      expect(result, isFalse);
    });
  });

  group('CanvasModifierChords.eyedropper and sampleAllLayers', () {
    test('Alt alone is the eyedropper; adding Ctrl/Cmd escalates past it', () {
      for (final TargetPlatform platform in <TargetPlatform>[TargetPlatform.macOS, TargetPlatform.windows]) {
        expect(CanvasModifierChords(platform: platform, isAltPressed: true).eyedropper, isTrue);
        expect(
          CanvasModifierChords(platform: platform, isAltPressed: true, isMetaPressed: true).eyedropper,
          isFalse,
        );
        expect(
          CanvasModifierChords(platform: platform, isAltPressed: true, isControlPressed: true).eyedropper,
          isFalse,
        );
      }
    });

    test('either Ctrl or Cmd samples all layers on every platform', () {
      for (final TargetPlatform platform in <TargetPlatform>[TargetPlatform.macOS, TargetPlatform.linux]) {
        expect(CanvasModifierChords(platform: platform, isControlPressed: true).sampleAllLayers, isTrue);
        expect(CanvasModifierChords(platform: platform, isMetaPressed: true).sampleAllLayers, isTrue);
        expect(CanvasModifierChords(platform: platform, isAltPressed: true).sampleAllLayers, isFalse);
      }
    });
  });

  group('CanvasModifierChords.layerPicker', () {
    test('requires both Shift and Alt', () {
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.macOS,
          isShiftPressed: true,
          isAltPressed: true,
        ).layerPicker,
        isTrue,
      );
    });

    test('rejects Shift alone, which selection math already claims', () {
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.macOS,
          isShiftPressed: true,
          isAltPressed: false,
        ).layerPicker,
        isFalse,
      );
    });

    test('rejects Alt alone, which the eyedropper shortcut already claims', () {
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.macOS,
          isShiftPressed: false,
          isAltPressed: true,
        ).layerPicker,
        isFalse,
      );
    });

    test('rejects no modifiers', () {
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.macOS,
          isShiftPressed: false,
          isAltPressed: false,
        ).layerPicker,
        isFalse,
      );
    });

    test('the tooltip advertises the chord that actually arms the pick', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final String shortcut = shortcutCombination(<String>[
        shiftModifierShortcutLabel(),
        secondaryModifierShortcutLabel(),
        lookupAppLocalizations(const ui.Locale('en')).shortcutClickCanvas,
      ]);

      // Both modifiers named in the tooltip, and the click that commits it:
      // the keys alone pick nothing.
      expect(shortcut, '\u21E7 + \u2325 + Click');
      expect(
        const CanvasModifierChords(
          platform: TargetPlatform.macOS,
          isShiftPressed: true,
          isAltPressed: true,
        ).layerPicker,
        isTrue,
      );
      expect(tooltipWithShortcut('Pick layer', shortcut), 'Pick layer ($shortcut)');
    });
  });

  group('layer picker arming', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('arming drops the puck at the requested position', () {
      final AppProvider appProvider = AppProvider(preferences: AppPreferences());
      addTearDown(appProvider.dispose);

      appProvider.armLayerPicker(position: const ui.Offset(12, 34));

      expect(appProvider.layerPickerPosition, const ui.Offset(12, 34));
      expect(appProvider.isLayerPickerActive, isTrue);
    });

    test('arming falls back to the canvas center when no position is known', () {
      final AppProvider appProvider = AppProvider(preferences: AppPreferences());
      addTearDown(appProvider.dispose);

      appProvider.armLayerPicker();

      expect(appProvider.layerPickerPosition, appProvider.canvasCenter);
    });

    test('arming disarms the eyedropper so only one pick gesture is live', () {
      final AppProvider appProvider = AppProvider(preferences: AppPreferences());
      addTearDown(appProvider.dispose);
      appProvider.eyeDropPositionForBrush = const ui.Offset(5, 5);

      appProvider.armLayerPicker(position: const ui.Offset(12, 34));

      expect(appProvider.eyeDropPositionForBrush, isNull);
      expect(appProvider.eyeDropPositionForFill, isNull);
      expect(appProvider.isEyeDropShortcutActive, isFalse);
    });

    test('disarming removes the puck', () {
      final AppProvider appProvider = AppProvider(preferences: AppPreferences());
      addTearDown(appProvider.dispose);
      appProvider.armLayerPicker(position: const ui.Offset(12, 34));

      appProvider.disarmLayerPicker();

      expect(appProvider.layerPickerPosition, isNull);
      expect(appProvider.isLayerPickerActive, isFalse);
    });

    test('switching tools disarms the puck', () {
      final AppProvider appProvider = AppProvider(preferences: AppPreferences());
      addTearDown(appProvider.dispose);
      appProvider.selectedTool = ToolKind.brush;
      appProvider.armLayerPicker(position: const ui.Offset(12, 34));

      appProvider.selectedTool = ToolKind.fill;

      expect(appProvider.layerPickerPosition, isNull);
    });
  });

  group('shouldUseSelectionRegionFloodFill', () {
    test('uses the selection region when a selection is active and modifier is not pressed', () {
      final ui.Path selectionPath = ui.Path()..addRect(_selectionRect);

      final bool result = shouldUseSelectionRegionFloodFill(
        isSelectionVisible: true,
        selectionPath: selectionPath,
        isOriginFloodFillModifierPressed: false,
      );

      expect(result, isTrue);
    });

    test('does not use the selection region when no selection is active', () {
      final ui.Path selectionPath = ui.Path()..addRect(_selectionRect);

      final bool result = shouldUseSelectionRegionFloodFill(
        isSelectionVisible: false,
        selectionPath: selectionPath,
        isOriginFloodFillModifierPressed: false,
      );

      expect(result, isFalse);
    });

    test('does not use the selection region when the selection path is missing', () {
      final bool result = shouldUseSelectionRegionFloodFill(
        isSelectionVisible: true,
        selectionPath: null,
        isOriginFloodFillModifierPressed: false,
      );

      expect(result, isFalse);
    });

    test('does not use the selection region when the origin modifier is pressed', () {
      final ui.Path selectionPath = ui.Path()..addRect(_selectionRect);

      final bool result = shouldUseSelectionRegionFloodFill(
        isSelectionVisible: true,
        selectionPath: selectionPath,
        isOriginFloodFillModifierPressed: true,
      );

      expect(result, isFalse);
    });
  });

  group('shouldCreateSelectionFromFloodFillTap', () {
    test('returns true for selector wand when no selection is active', () {
      final bool result = shouldCreateSelectionFromFloodFillTap(
        selectedTool: ToolKind.selector,
        selectorMode: SelectorMode.wand,
        isSelectionVisible: false,
        selectionPath: null,
      );

      expect(result, isTrue);
    });

    test('returns true for selector wand when selection visibility is stale but path is missing', () {
      final bool result = shouldCreateSelectionFromFloodFillTap(
        selectedTool: ToolKind.selector,
        selectorMode: SelectorMode.wand,
        isSelectionVisible: true,
        selectionPath: null,
      );

      expect(result, isTrue);
    });

    test('returns false when a selector wand selection is already active', () {
      final ui.Path selectionPath = ui.Path()..addRect(_selectionRect);

      final bool result = shouldCreateSelectionFromFloodFillTap(
        selectedTool: ToolKind.selector,
        selectorMode: SelectorMode.wand,
        isSelectionVisible: true,
        selectionPath: selectionPath,
      );

      expect(result, isFalse);
    });

    test('returns false for the fill tool when no selection is active', () {
      final bool result = shouldCreateSelectionFromFloodFillTap(
        selectedTool: ToolKind.fill,
        selectorMode: SelectorMode.wand,
        isSelectionVisible: false,
        selectionPath: null,
      );

      expect(result, isFalse);
    });
  });

  group('prepareFloodFillSelection', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
      appProvider.undoProvider.clear();
    });

    test('does nothing when the fill tool has no active selection', () async {
      appProvider.selectedTool = ToolKind.fill;
      final int originalActionCount = appProvider.layers.selectedLayer.actionStack.length;

      final bool result = await appProvider.prepareFloodFillSelection(const ui.Offset(10, 10));

      expect(result, isFalse);
      expect(appProvider.selectorModel.isVisible, isFalse);
      expect(appProvider.selectorModel.path1, isNull);
      expect(appProvider.layers.selectedLayer.actionStack.length, originalActionCount);
    });

    test('does nothing when a selection is already active', () async {
      appProvider.selectAll();
      final ui.Rect originalBounds = appProvider.selectorModel.path1!.getBounds();

      final bool result = await appProvider.prepareFloodFillSelection(const ui.Offset(10, 10));

      expect(result, isFalse);
      expect(appProvider.selectorModel.path1!.getBounds(), originalBounds);
    });

    test('creates a selection for the selector wand when none is active', () async {
      appProvider.selectedTool = ToolKind.selector;
      appProvider.selectorModel.mode = SelectorMode.wand;

      final bool result = await appProvider.prepareFloodFillSelection(const ui.Offset(10, 10));

      expect(result, isTrue);
      expect(appProvider.selectorModel.isVisible, isTrue);
      expect(appProvider.selectorModel.path1, isNotNull);
      expect(
        appProvider.selectorModel.path1!.getBounds(),
        ui.Rect.fromPoints(
          ui.Offset.zero,
          ui.Offset(appProvider.layers.width, appProvider.layers.height),
        ),
      );
    });

    test('does nothing for the fill tool while linear fill mode is active', () async {
      appProvider.selectedTool = ToolKind.fill;
      appProvider.fillModel.mode = FillMode.linear;

      final bool result = await appProvider.prepareFloodFillSelection(const ui.Offset(10, 10));

      expect(result, isFalse);
      expect(appProvider.fillModel.gradientPoints, isEmpty);
      expect(appProvider.fillModel.isVisible, isFalse);
      expect(appProvider.selectorModel.path1, isNull);
    });

    test('does nothing for the fill tool while radial fill mode is active', () async {
      appProvider.selectedTool = ToolKind.fill;
      appProvider.fillModel.mode = FillMode.radial;

      final bool result = await appProvider.prepareFloodFillSelection(const ui.Offset(10, 10));

      expect(result, isFalse);
      expect(appProvider.fillModel.gradientPoints, isEmpty);
      expect(appProvider.fillModel.isVisible, isFalse);
      expect(appProvider.selectorModel.path1, isNull);
    });
  });

  group('Edge Detection wand drag-to-adjust', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
      appProvider.undoProvider.clear();
      appProvider.selectedTool = ToolKind.selector;
      appProvider.selectorModel.mode = SelectorMode.wand;
    });

    test('wandToleranceForDrag loosens dragging right and tightens dragging left', () {
      const int start = 6;
      const double perUnit = AppInteraction.wandToleranceDragPixelsPerUnit;

      // No movement keeps the starting tolerance.
      expect(appProvider.wandToleranceForDrag(start, 0), start);
      // Dragging right by 4 units raises tolerance by 4.
      expect(appProvider.wandToleranceForDrag(start, perUnit * 4), start + 4);
      // Dragging far left clamps to the minimum.
      expect(appProvider.wandToleranceForDrag(start, -perUnit * 100), 1);
      // Dragging far right clamps to the maximum.
      expect(appProvider.wandToleranceForDrag(start, perUnit * 1000), AppLimits.percentMax);
    });

    test('wandSelectionResampleAt applies the tolerance and re-runs the selection', () async {
      appProvider.wandSelectionResampleAt(const ui.Offset(10, 10), tolerance: 25, sampleAllLayers: false);

      expect(appProvider.tolerance, 25);
      expect(appProvider.selectorModel.isDrawing, isTrue);

      // Let the queued async wand request settle; a selection should result.
      int guard = 0;
      while ((appProvider.wandSelection.isInProgress || appProvider.wandSelection.hasPendingRequest) && guard < 500) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
        guard++;
      }
      expect(appProvider.selectorModel.path1, isNotNull);
    });

    test('wandSelectionResampleAt is a no-op outside wand mode', () {
      appProvider.selectorModel.mode = SelectorMode.rectangle;
      final int before = appProvider.tolerance;

      appProvider.wandSelectionResampleAt(const ui.Offset(10, 10), tolerance: 99, sampleAllLayers: false);

      expect(appProvider.tolerance, before);
    });

    test('wand tolerance HUD show/hide toggles visibility, value and position', () {
      expect(appProvider.isWandToleranceHudVisible, isFalse);

      appProvider.showWandToleranceHud(tolerance: 20, position: const ui.Offset(30, 40));
      expect(appProvider.isWandToleranceHudVisible, isTrue);
      expect(appProvider.wandToleranceHudTolerance, 20);
      expect(appProvider.wandToleranceHudPosition, const ui.Offset(30, 40));

      appProvider.hideWandToleranceHud();
      expect(appProvider.isWandToleranceHudVisible, isFalse);
      expect(appProvider.wandToleranceHudTolerance, isNull);
      expect(appProvider.wandToleranceHudPosition, isNull);
    });

    test('prewarmWandSourceCache is a no-op outside wand mode', () {
      appProvider.selectorModel.mode = SelectorMode.rectangle;

      appProvider.prewarmWandSourceCache();

      expect(appProvider.wandSelection.isInProgress, isFalse);
    });

    test('prewarmWandSourceCache warms the source so a later sample still selects', () async {
      appProvider.prewarmWandSourceCache();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      appProvider.wandSelectionResampleAt(const ui.Offset(10, 10), tolerance: 20, sampleAllLayers: false);
      int guard = 0;
      while ((appProvider.wandSelection.isInProgress || appProvider.wandSelection.hasPendingRequest) && guard < 500) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
        guard++;
      }

      expect(appProvider.selectorModel.path1, isNotNull);
    });
  });

  group('gradient fill preview session', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
      appProvider.undoProvider.clear();
    });

    // Seeds a linear gradient session as the first canvas tap would.
    void startLinearSession() {
      appProvider.selectedTool = ToolKind.fill;
      appProvider.fillModel.mode = FillMode.linear;
      appProvider.fillModel.addPoint(
        GradientPoint(offset: const ui.Offset(10, 10), color: const ui.Color(0xFFFF0000)),
      );
      appProvider.fillModel.addPoint(
        GradientPoint(offset: const ui.Offset(40, 40), color: const ui.Color(0xFF0000FF)),
      );
      appProvider.fillModel.isVisible = true;
    }

    // Waits for the debounced async preview render to append its transient.
    Future<void> settlePreview() async {
      int guard = 0;
      while (appProvider.fillPreviewAction == null && guard < 1000) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
        guard++;
      }
    }

    test('live preview never records an undo entry until applied', () async {
      startLinearSession();

      appProvider.updateGradientPreview();
      await settlePreview();
      // A second edit rebuilds the transient (remove-before-build), still no undo.
      appProvider.updateGradientPreview();
      await settlePreview();

      expect(appProvider.fillPreviewAction, isNotNull);
      expect(appProvider.isGradientPreviewActive, isTrue);
      expect(appProvider.undoProvider.canUndo, isFalse);
    });

    test('applying commits exactly one undo entry and ends the session', () async {
      startLinearSession();
      appProvider.updateGradientPreview();
      await settlePreview();
      expect(appProvider.fillPreviewAction, isNotNull);

      appProvider.applyGradientPreview();

      expect(appProvider.fillModel.isVisible, isFalse);
      expect(appProvider.fillPreviewAction, isNull);
      expect(appProvider.undoProvider.canUndo, isTrue);

      // Exactly one entry: a single undo empties the stack.
      appProvider.undoAction();
      expect(appProvider.undoProvider.canUndo, isFalse);
    });

    test('leaving the fill tool implicitly applies the session once', () async {
      startLinearSession();
      appProvider.updateGradientPreview();
      await settlePreview();

      // Switching tools routes through applyGradientPreview (implicit Apply).
      appProvider.selectedTool = ToolKind.brush;

      expect(appProvider.fillModel.isVisible, isFalse);
      expect(appProvider.fillPreviewAction, isNull);
      expect(appProvider.undoProvider.canUndo, isTrue);
      appProvider.undoAction();
      expect(appProvider.undoProvider.canUndo, isFalse);
    });

    test('every fill-option setter re-previews an open gradient session', () async {
      final List<void Function()> settingChanges = <void Function()>[
        () => appProvider.tolerance = appProvider.tolerance + 1,
        () => appProvider.setFillMode(FillMode.radial),
        () => appProvider.setFillHalftoneEnabled(true),
        () => appProvider.setFillHalftoneMaxDotSizePercent(appProvider.fillModel.halftoneMaxDotSizePercent + 1),
        () => appProvider.setFillHatchEnabled(true),
        () => appProvider.setFillHatchCrossed(true),
        () => appProvider.fillRegionOptions = const FillRegionOptions(closeGap: 4, expand: 2),
      ];
      startLinearSession();

      for (final void Function() changeSetting in settingChanges) {
        appProvider.clearFillPreview();
        expect(appProvider.fillPreviewAction, isNull);

        // The side-panel controls call only the setter: the refresh must not
        // depend on each control remembering to ask for it.
        changeSetting();
        await settlePreview();

        expect(appProvider.fillPreviewAction, isNotNull);
      }
    });

    test('switching to solid ends the gradient session without re-previewing', () async {
      startLinearSession();

      appProvider.setFillMode(FillMode.solid);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Solid mode clears the gradient handles; no gradient preview is built.
      expect(appProvider.fillModel.isVisible, isFalse);
      expect(appProvider.fillPreviewAction, isNull);
    });

    test('the preview is held, never appended to the layer', () async {
      final int baseline = appProvider.layers.selectedLayer.actionStack.length;
      startLinearSession();
      appProvider.updateGradientPreview();
      await settlePreview();

      expect(appProvider.fillPreviewAction, isNotNull);
      // The live preview is drawn by the overlay, not baked onto the layer.
      expect(appProvider.layers.selectedLayer.actionStack.length, baseline);
    });

    test('cancelling discards the preview with no undo entry', () async {
      final int baseline = appProvider.layers.selectedLayer.actionStack.length;
      startLinearSession();
      appProvider.updateGradientPreview();
      await settlePreview();
      expect(appProvider.fillPreviewAction, isNotNull);

      appProvider.cancelGradientPreview();

      expect(appProvider.fillModel.isVisible, isFalse);
      expect(appProvider.fillPreviewAction, isNull);
      expect(appProvider.undoProvider.canUndo, isFalse);
      // Nothing was ever added to the layer (held preview, overlay only).
      expect(appProvider.layers.selectedLayer.actionStack.length, baseline);
    });

    test('a render whose session ends before it completes does not apply', () async {
      startLinearSession();
      appProvider.updateGradientPreview(); // async region resolve in flight

      // Session ends out from under the in-flight resolve.
      appProvider.fillModel.isVisible = false;

      // Let the async resolve settle; the version/visibility guard must drop it.
      await Future<void>.delayed(const Duration(milliseconds: 400));

      expect(appProvider.fillPreviewAction, isNull);
      expect(appProvider.undoProvider.canUndo, isFalse);
    });
  });

  group('solid fill preview (tolerance drag)', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
      appProvider.undoProvider.clear();
      appProvider.selectedTool = ToolKind.fill; // solid is the default mode
    });

    Future<void> settlePreview() async {
      int guard = 0;
      while (appProvider.fillPreviewAction == null && guard < 1000) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
        guard++;
      }
    }

    test('preview is not on the undo stack; committing records exactly one entry', () async {
      appProvider.updateSolidFillPreview(const ui.Offset(10, 10), sampleAllLayers: false);
      await settlePreview();

      expect(appProvider.fillPreviewAction, isNotNull);
      expect(appProvider.undoProvider.canUndo, isFalse);

      appProvider.commitFillPreview();

      expect(appProvider.fillPreviewAction, isNull);
      expect(appProvider.undoProvider.canUndo, isTrue);
      appProvider.undoAction();
      expect(appProvider.undoProvider.canUndo, isFalse);
    });

    test('a preview overtaken while it waits its turn is never resolved', () async {
      final FillPreviewSession session = FillPreviewSession();
      final List<String> resolved = <String>[];
      final Completer<void> slow = Completer<void>();
      Future<bool> request(String name, [Completer<void>? gate]) => session.holdLatest(() async {
        resolved.add(name);
        await gate?.future;
        return NonRenderingAction(action: ActionType.fill);
      });

      final Future<bool> first = request('first', slow);
      final Future<bool> second = request('second');
      final Future<bool> third = request('third');
      slow.complete();

      expect(await Future.wait(<Future<bool>>[first, second, third]), <bool>[false, false, true]);
      expect(resolved, <String>['first', 'third']);
      expect(session.heldAction, isNotNull);
    });

    test('a preview that fails does not hold up the next one', () async {
      final FillPreviewSession session = FillPreviewSession();
      await expectLater(session.holdLatest(() async => throw StateError('no pixels')), throwsStateError);
      expect(await session.holdLatest(() async => NonRenderingAction(action: ActionType.fill)), isTrue);
    });

    test('the line-art options stay within their bounds and are kept in the preferences', () async {
      appProvider.fillRegionOptions = const FillRegionOptions(closeGap: 9999, expand: 3);
      const FillRegionOptions expected = FillRegionOptions(closeGap: AppFloodFill.closeGapMax, expand: 3);
      expect(appProvider.fillRegionOptions, expected);

      final AppPreferences reloaded = AppPreferences();
      await reloaded.getPref();
      expect(reloaded.fillRegionOptions, expected);
    });

    test('committing with no rendered preview records nothing', () {
      expect(appProvider.fillPreviewAction, isNull);
      appProvider.commitFillPreview();
      expect(appProvider.undoProvider.canUndo, isFalse);
    });
  });

  group('appendLineFromLastUserAction', () {
    late AppProvider appProvider;

    setUp(() async {
      final AppPreferences preferences = await createTestPreferences();
      appProvider = AppProvider(preferences: preferences);
      appProvider.undoProvider.clear();
    });

    test('extends a pencil stroke without creating another undo action', () {
      appProvider.selectedTool = ToolKind.pencil;
      appProvider.recordExecuteDrawingActionToSelectedLayer(
        action: StrokeAction(
          action: ActionType.pencil,
          positions: <ui.Offset>[
            const ui.Offset(0, 0),
            const ui.Offset(5, 5),
          ],
          brush: MyBrush(color: const ui.Color(0xFF000000), size: 2),
        ),
      );

      appProvider.appendLineFromLastUserAction(const ui.Offset(10, 10));

      expect(appProvider.layers.selectedLayer.actionStack, hasLength(1));
      expect(
        appProvider.layers.selectedLayer.lastUserAction!.positions,
        <ui.Offset>[
          const ui.Offset(0, 0),
          const ui.Offset(5, 5),
          const ui.Offset(10, 10),
        ],
      );

      appProvider.undoAction();

      expect(appProvider.layers.selectedLayer.actionStack, isEmpty);
    });

    test('extends an eraser stroke without creating another undo action', () {
      appProvider.selectedTool = ToolKind.eraser;
      appProvider.recordExecuteDrawingActionToSelectedLayer(
        action: StrokeAction(
          action: ActionType.eraser,
          positions: <ui.Offset>[
            const ui.Offset(0, 0),
            const ui.Offset(5, 5),
          ],
          brush: MyBrush(color: const ui.Color(0xFF000000), size: 4),
        ),
      );

      appProvider.appendLineFromLastUserAction(const ui.Offset(10, 10));

      expect(appProvider.layers.selectedLayer.actionStack, hasLength(1));
      expect(
        appProvider.layers.selectedLayer.lastUserAction!.positions,
        <ui.Offset>[
          const ui.Offset(0, 0),
          const ui.Offset(5, 5),
          const ui.Offset(10, 10),
        ],
      );

      appProvider.undoAction();

      expect(appProvider.layers.selectedLayer.actionStack, isEmpty);
    });
  });
}
