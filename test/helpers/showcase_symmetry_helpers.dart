// ---------------------------------------------------------------------------
// Real-UI symmetry helpers for the showcase scenario: pick a mode in the
// active tool's Symmetry row, drag the on-canvas guide, and turn it off again.
// ---------------------------------------------------------------------------

library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/symmetry_mode.dart';
import 'package:fpaint/models/symmetry_model.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_slider.dart';
import 'package:fpaint/widgets/symmetry_controls.dart';

import 'painting_test_helpers.dart';
import 'showcase_painting_helpers.dart';

/// Largest distance, in canvas pixels, between where the guide centre was
/// dragged and where it landed.
const double _symmetryCenterTolerance = 0.5;

/// Turns symmetry on with the active tool's Symmetry row, picks [mode], and
/// sets the radial [segments] on its slider when given.
///
/// A full panel reveals the row's controls inline once it is on; compact
/// panels show only the row's button, so there they are reached through its
/// sheet.
Future<void> enableSymmetryViaUi(WidgetTester tester, SymmetryMode mode, {int? segments}) async {
  final SymmetryModel model = appProviderFromTester(tester).symmetryModel;
  if (!model.enabled) {
    await tapByKey(tester, Keys.toolSymmetryToggle);
  }
  final Key modeKey = symmetryModeKey(mode);
  final bool showsInline = find.byKey(modeKey).evaluate().isNotEmpty;
  if (!showsInline) {
    await tapByKey(tester, Keys.toolSymmetryButton);
    await pumpForDialogTransition(tester);
  }
  await tapByKey(tester, modeKey);
  expect(model.enabled, isTrue, reason: 'Picking a symmetry mode should turn symmetry on');
  expect(model.mode, mode);

  if (segments != null) {
    final Finder slider = find.byKey(Keys.symmetrySegmentsSlider);
    expect(slider, findsOneWidget, reason: 'Radial symmetry should show its segment slider');
    await captureShowcaseFrame(tester);
    InteractionTracker.recordTap(tester.getCenter(slider));
    tester.widget<AppSlider>(slider).onChanged?.call(segments.toDouble());
    await tester.pump();
    await captureShowcaseFrame(tester);
    expect(model.radialSegments, segments);
  }

  if (!showsInline) {
    Navigator.of(tester.element(find.byKey(modeKey))).pop();
    await pumpForDialogTransition(tester);
  }
}

/// Drags the on-canvas symmetry guide's centre handle onto [canvasPoint].
Future<void> moveSymmetryCenterViaUi(WidgetTester tester, Offset canvasPoint) async {
  final Finder handle = find.byKey(Keys.symmetryCenterHandle);
  expect(handle, findsOneWidget, reason: 'The symmetry guide should be on the canvas');
  await captureShowcaseFrame(tester);
  await dragLikeHuman(tester, tester.getCenter(handle), canvasToScreen(tester, canvasPoint));
  await captureShowcaseFrame(tester);

  final AppProvider appProvider = appProviderFromTester(tester);
  final Offset center = appProvider.symmetryModel.centerOn(appProvider.layers.size);
  expect(
    (center - canvasPoint).distance,
    lessThan(_symmetryCenterTolerance),
    reason: 'The guide centre should land where it was dragged',
  );
}

/// Turns symmetry off with the Symmetry row's toggle.
Future<void> disableSymmetryViaUi(WidgetTester tester) async {
  await tapByKey(tester, Keys.toolSymmetryToggle);
  expect(
    appProviderFromTester(tester).symmetryModel.enabled,
    isFalse,
    reason: 'The Symmetry toggle should turn symmetry off',
  );
}
