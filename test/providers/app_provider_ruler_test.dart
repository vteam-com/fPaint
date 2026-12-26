import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';

import '../helpers/recovery_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppProvider appProvider;

  setUp(() async {
    final AppPreferences preferences = await createRecoveryTestPreferences();
    appProvider = AppProvider(preferences: preferences);
  });

  /// Turns the ruler on, laid level across a view the size of the canvas.
  void placeRuler() {
    appProvider.rulerModel
      ..setEnabled(true)
      ..resolvePlacement(viewSize: appProvider.layers.size, viewport: ViewportTransform.identity());
  }

  test('nothing follows the ruler while it is off', () {
    appProvider.selectedTool = ToolKind.pencil;
    expect(appProvider.toolHonorsRuler, isTrue);
    expect(appProvider.isRulerActive, isFalse);
    expect(appProvider.rulerStrokeLockAt(Offset.zero), isNull);
  });

  test('freehand tools and the line follow it; shapes and tap tools do not', () {
    placeRuler();
    final Offset beside = appProvider.rulerModel.center! + const Offset(0, AppDrawingAssist.rulerThicknessScreen);
    for (final ToolKind tool in <ToolKind>[
      ToolKind.pencil,
      ToolKind.brush,
      ToolKind.eraser,
      ToolKind.smudge,
      ToolKind.blurBrush,
      ToolKind.line,
    ]) {
      appProvider.selectedTool = tool;
      expect(appProvider.rulerStrokeLockAt(beside), isNotNull, reason: '$tool');
    }
    for (final ToolKind tool in <ToolKind>[
      ToolKind.rectangle,
      ToolKind.circle,
      ToolKind.fill,
      ToolKind.text,
      ToolKind.selector,
    ]) {
      appProvider.selectedTool = tool;
      expect(appProvider.isRulerActive, isFalse, reason: '$tool');
      expect(appProvider.rulerStrokeLockAt(beside), isNull, reason: '$tool');
    }
  });

  test('an armed effect brush follows it whatever tool sits under it', () {
    placeRuler();
    appProvider.selectedTool = ToolKind.selector;
    appProvider.effectBrushModel.arm(SelectionEffect.blur);
    expect(appProvider.toolHonorsRuler, isTrue);
    expect(appProvider.isRulerActive, isTrue);
  });
}
