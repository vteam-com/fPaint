import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/models/hatch_pattern.dart';
import 'package:fpaint/models/quick_menu_slot.dart';
import 'package:fpaint/models/saved_brush.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/tool_descriptor.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/widget_test_harness.dart';

const double _inkSize = 4;
const double _eraserSize = 60;
const double _blurSize = 200;
const double _legacySize = 12;
const HatchPattern _hatch = HatchPattern(angleDegrees: 30, spacing: 12, lineWidth: 3);
const HatchMarks _marks = HatchMarks(length: 40);
const ToolDescriptor _brushTool = ToolDescriptor.gesture(ToolKind.brush);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppPreferences preferences;
  late AppProvider appProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
  });

  /// Preferences loaded afresh from what the current ones stored.
  Future<AppPreferences> reload() async {
    await pumpEventQueue();
    final AppPreferences reloaded = AppPreferences();
    await reloaded.getPref();
    return reloaded;
  }

  group('each tool keeps its own size', () {
    test('resizing the eraser or an effect leaves the brush alone', () async {
      appProvider.selectedTool = ToolKind.brush;
      appProvider.brushSize = _inkSize;
      appProvider.selectedTool = ToolKind.eraser;
      appProvider.brushSize = _eraserSize;
      appProvider.armEffectBrush(SelectionEffect.blur);
      appProvider.brushSize = _blurSize;

      appProvider.selectedTool = ToolKind.brush;
      expect(appProvider.brushSize, _inkSize);
      expect(appProvider.currentBrush.size, _inkSize);
      expect(appProvider.eraserBrush.size, _eraserSize, reason: 'the pen eraser uses the eraser size');
      appProvider.selectedTool = ToolKind.eraser;
      expect(appProvider.brushSize, _eraserSize);
      appProvider.armEffectBrush(SelectionEffect.blur);
      expect(appProvider.brushSize, _blurSize);

      final AppPreferences reloaded = await reload();
      expect(reloaded.brushSizeFor(_brushTool), _inkSize);
      expect(reloaded.brushSizeFor(const ToolDescriptor.adjust(SelectionEffect.blur)), _blurSize);
    });

    test('a tool never resized uses the size stored before tools had their own', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{AppPreferences.keyBrushSize: _legacySize});
      final AppPreferences upgraded = AppPreferences();
      await upgraded.getPref();
      expect(upgraded.brushSizeFor(_brushTool), _legacySize);

      await upgraded.setBrushSizeFor(_brushTool, _inkSize);
      expect(upgraded.brushSizeFor(_brushTool), _inkSize);
      expect(upgraded.brushSizeFor(const ToolDescriptor.gesture(ToolKind.eraser)), _legacySize);
    });

    test('setBrushSize sets every tool', () async {
      await preferences.setBrushSizeFor(_brushTool, _inkSize);
      await preferences.setBrushSize(_legacySize);
      expect(preferences.brushSizeFor(_brushTool), _legacySize);
      expect((await reload()).brushSizeFor(_brushTool), _legacySize);
    });
  });

  test('the brush style and hatch settings survive a restart', () async {
    appProvider.brushStyle = BrushStyle.hatchMarks;
    appProvider.hatchPattern = _hatch;
    appProvider.hatchMarks = _marks;

    final AppProvider restarted = AppProvider(preferences: await reload());
    expect(restarted.brushStyle, BrushStyle.hatchMarks);
    expect(restarted.hatchPattern, _hatch);
    expect(restarted.hatchMarks, _marks);
  });

  test('a stored style this version does not have reads as solid', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{AppPreferences.keyBrushStyle: 'fromTheFuture'});
    final AppPreferences reloaded = AppPreferences();
    await reloaded.getPref();
    expect(reloaded.brushStyle, BrushStyle.solid);
  });

  group('saved brushes', () {
    test('a saved brush brings back its settings', () async {
      appProvider.selectedTool = ToolKind.brush;
      appProvider.brushStyle = BrushStyle.hatch;
      appProvider.hatchPattern = _hatch;
      appProvider.brushSize = _inkSize;
      await preferences.setStreamLine(AppDrawingAssist.streamLineMax);
      appProvider.saveCurrentBrush('Inker');
      final SavedBrush inker = preferences.savedBrushes.single;
      expect(appProvider.isSavedBrushActive(inker), isTrue);

      appProvider.brushStyle = BrushStyle.soft;
      appProvider.hatchPattern = const HatchPattern();
      appProvider.brushSize = _eraserSize;
      await preferences.setStreamLine(AppDrawingAssist.streamLineMin);
      expect(appProvider.isSavedBrushActive(inker), isFalse);

      appProvider.applySavedBrush(inker);
      expect(appProvider.brushStyle, BrushStyle.hatch);
      expect(appProvider.hatchPattern, _hatch);
      expect(appProvider.brushSize, _inkSize);
      expect(preferences.streamLine, AppDrawingAssist.streamLineMax);
      expect(appProvider.isSavedBrushActive(inker), isTrue);
    });

    test('taking one up switches to the brush only from a tool without a style', () {
      const SavedBrush feathering = SavedBrush(name: 'Feather', size: 8, style: BrushStyle.hatchMarks, marks: _marks);

      appProvider.selectedTool = ToolKind.line;
      appProvider.applySavedBrush(feathering);
      expect(appProvider.activeTool, const ToolDescriptor.gesture(ToolKind.line));
      expect(appProvider.hatchMarks, _marks);

      appProvider.selectedTool = ToolKind.eraser;
      appProvider.applySavedBrush(feathering);
      expect(appProvider.activeTool, _brushTool);

      appProvider.armEffectBrush(SelectionEffect.blur);
      expect(appProvider.isSavedBrushActive(feathering), isFalse);
      appProvider.applySavedBrush(feathering);
      expect(appProvider.activeTool, _brushTool);
    });

    test('renaming, deleting and putting back are stored', () async {
      for (final String name in <String>['a', 'b', 'c']) {
        appProvider.saveCurrentBrush(name);
      }
      appProvider.renameSavedBrush(1, 'renamed');
      final SavedBrush first = preferences.savedBrushes.first;
      appProvider.deleteSavedBrush(0);
      expect(_names(await reload()), <String>['renamed', 'c']);

      appProvider.insertSavedBrush(0, first);
      expect(_names(await reload()), <String>['a', 'renamed', 'c']);
    });

    test('one saved before the stored ones have loaded joins them; a damaged one is dropped', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppPreferences.keySavedBrushes: <String>[const SavedBrush(name: 'stored', size: 3).encode(), 'damaged'],
      });
      final AppPreferences early = AppPreferences();
      expect(early.isLoaded, isFalse);
      await early.editSavedBrushes((List<SavedBrush> brushes) => brushes.add(const SavedBrush(name: 'new', size: 5)));
      expect(_names(early), <String>['stored', 'new']);
    });

    test('the quick menu offers the latest ones, once there is one', () {
      bool hasSlot() =>
          appProvider.quickMenuSlots.any((QuickMenuSlot slot) => slot.command == QuickMenuCommand.savedBrushes);
      expect(hasSlot(), isFalse);

      for (int index = 0; index <= AppLimits.quickMenuSavedBrushCount; index++) {
        appProvider.saveCurrentBrush('$index');
      }
      expect(hasSlot(), isTrue);
      final List<QuickMenuSlot> ring = appProvider.quickMenuSubmenuSlots(QuickMenuSubmenu.savedBrushes);
      expect(ring, hasLength(AppLimits.quickMenuSavedBrushCount));
      expect(ring.first.savedBrush?.name, '1');
      expect(ring.last.savedBrush?.name, '${AppLimits.quickMenuSavedBrushCount}');
    });
  });
}

List<String> _names(AppPreferences preferences) => <String>[
  for (final SavedBrush brush in preferences.savedBrushes) brush.name,
];
