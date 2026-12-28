import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/fill_widget.dart';
import 'package:material_ui/material_ui.dart';

Widget _buildTestApp({
  required FillModel fillModel,
  required void Function(GradientPoint) onUpdate,
  VoidCallback? onApply,
  VoidCallback? onCancel,
  Rect? controlsArea,
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: SizedBox.expand(
      child: FillWidget(
        fillModel: fillModel,
        controlsArea: controlsArea,
        onUpdate: onUpdate,
        onApply: onApply ?? () {},
        onCancel: onCancel ?? () {},
      ),
    ),
  );
}

FillModel _createLinearFillModel() {
  final FillModel model = FillModel();
  model.mode = FillMode.linear;
  model.addPoint(GradientPoint(offset: const Offset(150, 150), color: Colors.red));
  model.addPoint(GradientPoint(offset: const Offset(300, 300), color: Colors.blue));
  model.isVisible = true;
  return model;
}

FillModel _createRadialFillModel() {
  final FillModel model = FillModel();
  model.mode = FillMode.radial;
  model.addPoint(GradientPoint(offset: const Offset(200, 200), color: Colors.green));
  model.addPoint(GradientPoint(offset: const Offset(300, 200), color: Colors.yellow));
  model.isVisible = true;
  return model;
}

const Duration _dialogTransition = Duration(milliseconds: 500);

void main() {
  group('FillWidget', () {
    testWidgets('keeps Apply and Cancel inside the controls area', (WidgetTester tester) async {
      // The gradient's center, (225, 225), lies below and right of the area.
      const Rect area = Rect.fromLTRB(20, 20, 200, 200);
      await tester.pumpWidget(
        _buildTestApp(
          fillModel: _createLinearFillModel(),
          onUpdate: (GradientPoint _) {},
          controlsArea: area,
        ),
      );
      await tester.pump();

      for (final Key key in <Key>[Keys.fillApply, Keys.fillCancel]) {
        expect(area.expandToInclude(tester.getRect(find.byKey(key))), area);
      }
    });

    testWidgets('renders linear gradient with marching ants and handles', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();
      final List<GradientPoint> updatedPoints = <GradientPoint>[];

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: updatedPoints.add,
        ),
      );
      await tester.pump();

      // Should have two gradient handles
      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}0')), findsOneWidget);
      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}1')), findsOneWidget);
    });

    testWidgets('renders all gradient stop handles when there are inner colors', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();
      model.gradientStopColors = <Color>[
        Colors.red,
        Colors.green,
        Colors.blue,
      ];

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: (GradientPoint _) {},
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}0')), findsOneWidget);
      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}1')), findsOneWidget);
      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}2')), findsOneWidget);
    });

    testWidgets('renders radial gradient with handles', (WidgetTester tester) async {
      final FillModel model = _createRadialFillModel();

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: (GradientPoint _) {},
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}0')), findsOneWidget);
      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}1')), findsOneWidget);
    });

    testWidgets('dragging handle calls onUpdate', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();
      final List<GradientPoint> updatedPoints = <GradientPoint>[];

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: updatedPoints.add,
        ),
      );
      await tester.pump();

      final Finder handle = find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}0'));
      final Offset center = tester.getCenter(handle);
      final TestGesture gesture = await tester.startGesture(center);
      await tester.pump();
      // Move past kPanSlop to trigger onPanUpdate
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
      await gesture.moveBy(const Offset(5, 5));
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(updatedPoints, isNotEmpty);
    });

    testWidgets('tap down shows details, tap up hides', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: (GradientPoint _) {},
        ),
      );
      await tester.pump();

      final Finder handle = find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}0'));

      // Tap to trigger tapDown/tapUp via manual gesture
      final Offset tapCenter = tester.getCenter(handle);
      final TestGesture tapGesture = await tester.startGesture(tapCenter);
      await tester.pump();
      await tapGesture.up();
      await tester.pump();
    });

    testWidgets('inner handle movement is clamped by neighbor stops', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();
      model.gradientStopColors = <Color>[Colors.red, Colors.green, Colors.yellow, Colors.blue];
      model.gradientStopPositions = <double>[0.0, 0.25, 0.75, 1.0];

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: (GradientPoint _) {},
        ),
      );
      await tester.pump();

      final Finder innerHandle = find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}2'));
      final TestGesture gesture = await tester.startGesture(tester.getCenter(innerHandle));
      await tester.pump();
      await gesture.moveBy(const Offset(-20, -20));
      await tester.pump();
      await gesture.moveBy(const Offset(-500, -500));
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(model.gradientStopPositions[2], greaterThanOrEqualTo(model.gradientStopPositions[1]));
      expect(model.gradientStopPositions[2], lessThanOrEqualTo(1.0));
    });

    testWidgets('inner handle movement tolerates out-of-order neighbor positions', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();
      model.gradientStopColors = <Color>[Colors.red, Colors.green, Colors.yellow, Colors.orange, Colors.blue];
      model.gradientStopPositions = <double>[0.0, 0.5, 0.75, 0.25, 1.0];

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: (GradientPoint _) {},
        ),
      );
      await tester.pump();

      final Finder innerHandle = find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}2'));
      await tester.drag(innerHandle, const Offset(-500, -500));
      expect(tester.takeException(), isNull);
      expect(model.gradientStopPositions[2], greaterThanOrEqualTo(model.gradientStopPositions[3]));
      expect(model.gradientStopPositions[2], lessThanOrEqualTo(model.gradientStopPositions[1]));
    });

    testWidgets('Apply and Cancel controls invoke their callbacks', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();
      int applyCount = 0;
      int cancelCount = 0;

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: (GradientPoint _) {},
          onApply: () => applyCount++,
          onCancel: () => cancelCount++,
        ),
      );
      await tester.pump();

      expect(find.byKey(Keys.fillApply), findsOneWidget);
      expect(find.byKey(Keys.fillCancel), findsOneWidget);

      await tester.tap(find.byKey(Keys.fillApply));
      await tester.pump();
      expect(applyCount, 1);
      expect(cancelCount, 0);

      await tester.tap(find.byKey(Keys.fillCancel));
      await tester.pump();
      expect(applyCount, 1);
      expect(cancelCount, 1);
    });

    testWidgets('radial mode builds marching-ants path and handles', (WidgetTester tester) async {
      final FillModel model = _createRadialFillModel();

      await tester.pumpWidget(
        _buildTestApp(
          fillModel: model,
          onUpdate: (GradientPoint _) {},
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}0')), findsOneWidget);
      expect(find.byKey(const Key('${Keys.gradientHandleKeyPrefixText}1')), findsOneWidget);
    });

    testWidgets('long-pressing a handle recolors its stop', (WidgetTester tester) async {
      final FillModel model = _createLinearFillModel();
      final AppProvider appProvider = AppProvider(preferences: AppPreferences());
      final List<GradientPoint> updatedPoints = <GradientPoint>[];
      await tester.pumpWidget(
        provideEditorControllerScopes(
          app: appProvider,
          layers: appProvider.layers,
          child: _buildTestApp(fillModel: model, onUpdate: updatedPoints.add),
        ),
      );

      await tester.longPressAt(model.gradientPoints.first.offset);
      // The marching ants never settle, so pump the dialog in by time.
      await tester.pump();
      await tester.pump(_dialogTransition);
      tester.widget<ColorPickerDialog>(find.byType(ColorPickerDialog)).onColorChanged(Colors.green);

      expect(model.gradientStopColors.first, Colors.green);
      expect(model.gradientPoints.first.color, Colors.green);
      expect(updatedPoints, isNotEmpty);
    });
  });
}
