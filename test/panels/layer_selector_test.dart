import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations_en.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/providers/undo_provider.dart';
import 'package:fpaint/widgets/app_buttons.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/layer_actions.dart';
import 'package:fpaint/widgets/layer_selector.dart';
import 'package:fpaint/widgets/layer_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_test_harness.dart';

const String _topLayerName = 'Top';
const String _renamedLayerName = 'Renamed';
const String _groupName = 'Group';
const Offset _opacityScrub = Offset(-60, 0);
const Size _rowSize = Size(400, 200);

void main() {
  late UndoProvider undo;
  late LayersProvider layers;
  late AppProvider app;

  /// Pumps the row of the top layer. [arrange] prepares the document first.
  Future<void> pumpSelector(
    WidgetTester tester, {
    bool minimal = false,
    void Function(LayersProvider layers)? arrange,
  }) async {
    undo = UndoProvider();
    layers = LayersProvider(undoProvider: undo)..size = const Size(800, 800);
    app = AppProvider(
      preferences: AppPreferences(),
      layersProvider: layers,
    );
    arrange?.call(layers);
    addTearDown(() {
      app.dispose();
      layers.dispose();
      undo.dispose();
    });

    await tester.pumpWidget(
      provideEditorControllerScopes(
        shell: ShellProvider(),
        preferences: app.preferences,
        app: app,
        layers: layers,
        child: buildLocalizedTestApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: SizedBox.fromSize(
                size: _rowSize,
                child: LayerSelector(
                  context: context,
                  layers: layers,
                  layer: layers.list.first,
                  minimal: minimal,
                  isSelected: true,
                  allowRemoveLayer: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openBlendMenu(WidgetTester tester) async {
    await tester.tap(
      find.byWidgetPredicate(
        (Widget widget) => widget is AppButtonIcon && widget.icon == AppIcon.blender,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Multiply'), findsWidgets);
  }

  Future<void> drainThumbnailTimer(WidgetTester tester) async {
    await tester.pump(AppDefaults.thumbnailDebounceDuration);
    await tester.pumpAndSettle();
  }

  // Regression: dismissing the menu used to reset the layer to Normal (srcOver).
  testWidgets('cancelling the blend menu keeps the current blend mode', (
    WidgetTester tester,
  ) async {
    await pumpSelector(tester);
    layers.list.first.blendMode = BlendMode.multiply;
    await tester.pumpAndSettle();

    await openBlendMenu(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(layers.list.first.blendMode, BlendMode.multiply);
    await drainThumbnailTimer(tester);
  });

  testWidgets('choosing a blend mode applies it to the layer', (
    WidgetTester tester,
  ) async {
    await pumpSelector(tester);

    await openBlendMenu(tester);
    await tester.tap(find.text('Screen').last);
    await tester.pumpAndSettle();

    expect(layers.list.first.blendMode, BlendMode.screen);
    await drainThumbnailTimer(tester);
  });

  /// Opens the long-press menu on the thumbnail and picks [action].
  Future<void> pickFromMenu(WidgetTester tester, LayerAction action) async {
    await tester.longPress(find.byType(LayerThumbnail));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action.label(AppLocalizationsEn(), layers.list.first)).last);
    await tester.pumpAndSettle();
  }

  void addTopLayer(LayersProvider layers) => layers.addTop(name: _topLayerName);

  testWidgets('long-pressing the name renames the layer; an empty name is refused', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    Future<void> rename(String typed) async {
      // The row is built once here, so it keeps showing the original name.
      await tester.longPress(find.text(_topLayerName));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(Keys.layerRenameTextField), typed);
      await tester.tap(find.byKey(Keys.layerRenameApplyButton));
      await tester.pumpAndSettle();
    }

    await rename(_renamedLayerName);
    expect(layers.list.first.name, _renamedLayerName);

    await rename('');
    expect(layers.list.first.name, _renamedLayerName);
    await drainThumbnailTimer(tester);
  });

  testWidgets('the thumbnail menu hides the other layers and shows them again', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    await pickFromMenu(tester, LayerAction.hideOthers);
    expect(layers.list.map((LayerProvider layer) => layer.isVisible), <bool>[true, false]);

    await pickFromMenu(tester, LayerAction.showAll);
    expect(layers.list.map((LayerProvider layer) => layer.isVisible), <bool>[true, true]);
    await drainThumbnailTimer(tester);
  });

  testWidgets('the thumbnail menu deletes the layer', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    await pickFromMenu(tester, LayerAction.delete);

    expect(layers.list.map((LayerProvider layer) => layer.name), isNot(contains(_topLayerName)));
    await drainThumbnailTimer(tester);
  });

  testWidgets('scrubbing the thumbnail changes the opacity', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    await tester.drag(find.byType(LayerThumbnail), _opacityScrub);
    await tester.pump();

    expect(layers.list.first.opacity, lessThan(AppVisual.full));
    await drainThumbnailTimer(tester);
  });

  testWidgets('a grouped layer shows its group name', (WidgetTester tester) async {
    await pumpSelector(
      tester,
      arrange: (LayersProvider layers) => layers.list.first.parentGroupName = _groupName,
    );

    expect(find.text('$_groupName.'), findsOneWidget);
  });

  testWidgets('a background color shows as a swatch that opens the color picker', (WidgetTester tester) async {
    await pumpSelector(
      tester,
      arrange: (LayersProvider layers) => layers.list.first.backgroundColor = Colors.green,
    );

    await tester.tap(find.byType(ColorPreview));
    await tester.pumpAndSettle();
    final Finder picker = find.byType(ColorPickerDialog);
    expect(picker, findsOneWidget);

    tester.widget<ColorPickerDialog>(picker).onColorChanged(Colors.blue);
    await tester.pump();
    expect(layers.list.first.backgroundColor, Colors.blue);
    await drainThumbnailTimer(tester);
  });

  testWidgets('the compact row badges a locked and hidden layer', (WidgetTester tester) async {
    await pumpSelector(
      tester,
      minimal: true,
      arrange: (LayersProvider layers) => layers.list.first
        ..isLocked = true
        ..isVisible = false,
    );

    Finder badge(AppIcon icon) =>
        find.byWidgetPredicate((Widget widget) => widget is AppSvgIcon && widget.icon == icon);
    expect(badge(AppIcon.lock), findsOneWidget);
    expect(badge(AppIcon.visibilityOff), findsOneWidget);
    await drainThumbnailTimer(tester);
  });
}
