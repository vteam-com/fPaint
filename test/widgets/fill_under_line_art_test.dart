import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/main.dart';
import 'package:fpaint/models/fill_region_options.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/painting_test_helpers.dart';
import '../helpers/showcase_painting_helpers.dart';

const String _languageCode = 'en';
const Color _fillColor = Color(0xFFE08030);
const Color _inkColor = Color(0xFF000000);
const double _lineWidth = 6;
const int _gap = 10;
const int _expand = 3;

/// A box drawn in ink, with a gap in the middle of its right side.
const Rect _box = Rect.fromLTRB(300, 200, 500, 400);

void _inkBox(LayerProvider layer) {
  final double gapTop = _box.center.dy - _gap / 2;
  for (final Rect side in <Rect>[
    Rect.fromLTRB(_box.left, _box.top, _box.right, _box.top + _lineWidth),
    Rect.fromLTRB(_box.left, _box.bottom - _lineWidth, _box.right, _box.bottom),
    Rect.fromLTRB(_box.left, _box.top, _box.left + _lineWidth, _box.bottom),
    Rect.fromLTRB(_box.right - _lineWidth, _box.top, _box.right, gapTop),
    Rect.fromLTRB(_box.right - _lineWidth, gapTop + _gap, _box.right, _box.bottom),
  ]) {
    fillLayerRect(layer, side, _inkColor);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{AppPreferences.keyLanguageCode: _languageCode});
  });

  testWidgets('with All layers on, a tap colors a shape inked on another layer, gap and all', (
    WidgetTester tester,
  ) async {
    configureTestViewport(tester);
    await tester.pumpWidget(MyApp());
    await pumpForUnitTestUiSettle(tester);

    final AppProvider appProvider = appProviderFromTester(tester);
    final LayersProvider layers = appProvider.layers;
    _inkBox(layers.addTop(name: 'Ink'));
    final LayerProvider colorLayer = layers.insertAt(1, 'Color');
    layers.selectedLayerIndex = layers.getLayerIndex(colorLayer);
    appProvider.fillRegionOptions = const FillRegionOptions(closeGap: _gap, expand: _expand);
    await tester.pump();

    await tapByKey(tester, Keys.layersAllLayersToggleButton);
    expect(appProvider.selectorModel.allLayers, isTrue);
    await solidFillViaUi(tester, canvasPoint: _box.center, color: _fillColor);

    final UserActionDrawing fill = colorLayer.actionStack.last;
    expect(fill.fillColor, _fillColor);
    final Path region = fill.path!;
    expect(region.getBounds().top, _box.top + _lineWidth - _expand, reason: 'It should reach under the line');
    expect(region.contains(_box.center), isTrue);
    expect(region.contains(_box.topLeft + const Offset(_lineWidth + 1, _lineWidth + 1)), isTrue);
    expect(region.contains(_box.centerRight + const Offset(_lineWidth, 0)), isFalse, reason: 'It should not leak');

    await tester.pump(AppDefaults.thumbnailDebounceDuration);
  });
}
