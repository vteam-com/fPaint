import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/models/ruler_model.dart';
import 'package:fpaint/widgets/app_slider.dart';
import 'package:fpaint/widgets/ruler_tool_option.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/painting_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

void main() {
  late RulerModel model;

  setUp(() => model = RulerModel());
  tearDown(() => model.dispose());

  Future<void> pumpRow(WidgetTester tester, {bool compact = false}) async {
    await tester.pumpWidget(
      buildLocalizedScaffoldTestApp(
        bodyBuilder: (BuildContext _) => Center(
          child: SizedBox(
            width: AppLayout.sidePanelExpandedMin,
            child: RulerToolOption(model: model, compact: compact),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the row toggles the ruler and reveals its angle', (WidgetTester tester) async {
    await pumpRow(tester);
    expect(find.byKey(Keys.rulerAngleSlider), findsNothing);

    await tapByKey(tester, Keys.toolRulerToggle);
    expect(model.enabled, isTrue);
    expect(find.byKey(Keys.rulerAngleSlider), findsOneWidget);
    expect(find.text('0°'), findsOneWidget);

    tester.widget<AppSlider>(find.byKey(Keys.rulerAngleSlider)).onChanged!(30);
    await tester.pump();
    expect(model.protractorWholeDegrees, 30);
    expect(find.text('30°'), findsOneWidget);

    await tapByKey(tester, Keys.toolRulerToggle);
    expect(model.enabled, isFalse);
  });

  testWidgets('the picker sheet holds the switch and the recentre button', (WidgetTester tester) async {
    await pumpRow(tester, compact: true);
    expect(find.byKey(Keys.rulerAngleSlider), findsNothing, reason: 'a compact row shows only its button');

    await tapByKey(tester, Keys.toolRulerButton);
    expect(find.byKey(Keys.rulerEnabledSwitch), findsOneWidget);
    expect(find.byKey(Keys.rulerAngleSlider), findsOneWidget);

    await tapByKey(tester, Keys.rulerEnabledSwitch);
    expect(model.enabled, isTrue);
    model.resolvePlacement(viewSize: const Size(400, 400), viewport: ViewportTransform.identity());
    model.moveCenter(Offset.zero);

    await tapByKey(tester, Keys.rulerCenterButton);
    expect(model.isPlacementPending, isTrue, reason: 'the guide lays it back in the middle of the view');
  });
}
