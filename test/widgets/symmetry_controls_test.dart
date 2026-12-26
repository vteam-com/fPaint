import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/widgets/app_slider.dart';
import 'package:fpaint/widgets/symmetry_controls.dart';
import 'package:fpaint/widgets/symmetry_tool_option.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/painting_test_helpers.dart';
import '../helpers/widget_test_harness.dart';

void main() {
  late SymmetryModel model;

  setUp(() => model = SymmetryModel());
  tearDown(() => model.dispose());

  Future<void> pumpRow(WidgetTester tester, {bool compact = false}) async {
    await tester.pumpWidget(
      buildLocalizedScaffoldTestApp(
        bodyBuilder: (BuildContext _) => Center(
          child: SizedBox(
            width: AppLayout.sidePanelExpandedMin,
            child: SymmetryToolOption(model: model, compact: compact),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the row toggles symmetry and reveals the mode buttons', (WidgetTester tester) async {
    await pumpRow(tester);
    expect(find.byKey(Keys.symmetryModeVertical), findsNothing);

    await tapByKey(tester, Keys.toolSymmetryToggle);
    expect(model.enabled, isTrue);
    expect(find.byKey(Keys.symmetryModeVertical), findsOneWidget);

    await tapByKey(tester, Keys.symmetryModeBoth);
    expect(model.mode, SymmetryMode.both);
    expect(find.byKey(Keys.symmetrySegmentsSlider), findsNothing);
  });

  testWidgets('radial shows its segment count and mirror switch', (WidgetTester tester) async {
    model.setEnabled(true);
    await pumpRow(tester);

    await tapByKey(tester, Keys.symmetryModeRadial);
    expect(model.mode, SymmetryMode.radial);
    expect(find.byKey(Keys.symmetrySegmentsSlider), findsOneWidget);

    tester.widget<AppSlider>(find.byKey(Keys.symmetrySegmentsSlider)).onChanged!(8);
    expect(model.radialSegments, 8);

    await tapByKey(tester, Keys.symmetryMirrorSwitch);
    expect(model.radialMirror, isFalse);
  });

  testWidgets('the picker sheet holds the switch and the axis reset', (WidgetTester tester) async {
    await pumpRow(tester, compact: true);
    model.moveCenter(Offset.zero, const Size(100, 100));

    await tapByKey(tester, Keys.toolSymmetryButton);
    expect(find.byKey(Keys.symmetryEnabledSwitch), findsOneWidget);

    await tapByKey(tester, Keys.symmetryEnabledSwitch);
    expect(model.enabled, isTrue);

    await tapByKey(tester, Keys.symmetryResetAxisButton);
    expect(model.centerOn(const Size(100, 100)), const Offset(50, 50));
  });

  testWidgets('every mode has its own icon, label and key', (WidgetTester tester) async {
    await pumpRow(tester);
    final AppLocalizations l10n = AppLocalizations.of(tester.element(find.byType(SymmetryToolOption)))!;
    expect(SymmetryMode.values.map(symmetryModeIcon).toSet(), hasLength(SymmetryMode.values.length));
    expect(symmetryModeIcon(SymmetryMode.radial), AppIcon.symmetryRadial);
    expect(
      SymmetryMode.values.map((SymmetryMode mode) => symmetryModeLabel(l10n, mode)).toSet(),
      hasLength(SymmetryMode.values.length),
    );
    expect(SymmetryMode.values.map(symmetryModeKey).toSet(), hasLength(SymmetryMode.values.length));
  });
}
