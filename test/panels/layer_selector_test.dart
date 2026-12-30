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
    bool isSelected = true,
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
                  isSelected: isSelected,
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
        (Widget widget) => widget is AppButtonIcon && widget.icon == AppIcon.blendMode,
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
    await undo.undo();
    expect(layers.list.first.blendMode, BlendMode.srcOver);
    await drainThumbnailTimer(tester);
  });

  /// Opens the long-press menu on the thumbnail and picks [action].
  Future<void> pickFromMenu(WidgetTester tester, LayerAction action) async {
    await tester.longPress(find.byType(LayerThumbnail));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action.label(AppLocalizationsEn(), layers.list.first)).last);
    await tester.pumpAndSettle();
  }

  Finder badge(AppIcon icon) => find.byWidgetPredicate((Widget widget) => widget is AppSvgIcon && widget.icon == icon);

  void addTopLayer(LayersProvider layers) => layers.addTop(name: _topLayerName);

  testWidgets('long-pressing the name renames the layer; an empty name is refused', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    Future<void> rename(String typed) async {
      // The row is built once here, so it keeps showing the original name.
      await tester.longPress(find.text(_topLayerName));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(Keys.nameDialogTextField), typed);
      await tester.tap(find.byKey(Keys.nameDialogApplyButton));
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

  testWidgets('the menu of a layer that is not selected acts on that layer', (WidgetTester tester) async {
    await pumpSelector(
      tester,
      isSelected: false,
      arrange: (LayersProvider layers) {
        layers
          ..addTop(name: _groupName)
          ..addTop(name: _topLayerName)
          ..selectedLayerIndex = 1;
      },
    );
    final LayerProvider top = layers.get(0);
    final LayerProvider selected = layers.get(1);
    final LayerProvider bottom = layers.get(2);

    await pickFromMenu(tester, LayerAction.addAbove);
    expect(layers.length, 4);
    expect(layers.list.skip(1), <LayerProvider>[top, selected, bottom]);
    await undo.undo();

    await pickFromMenu(tester, LayerAction.mergeBelow);
    expect(layers.list, <LayerProvider>[selected, bottom]);
    expect(layers.selectedLayer, same(selected));
    await undo.undo();
    expect(layers.list, <LayerProvider>[top, selected, bottom]);
    await drainThumbnailTimer(tester);
  });

  testWidgets('the thumbnail menu deletes the layer', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    await pickFromMenu(tester, LayerAction.delete);

    expect(layers.list.map((LayerProvider layer) => layer.name), isNot(contains(_topLayerName)));
    await drainThumbnailTimer(tester);
  });

  testWidgets('the row buttons lock the transparency and clip to the layer below', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    await tester.tap(find.byKey(Keys.layerAlphaLockButton));
    await tester.pumpAndSettle();
    expect(layers.list.first.preserveAlpha, isTrue);

    await tester.tap(find.byKey(Keys.layerClipToBelowButton));
    await tester.pumpAndSettle();
    expect(layers.list.first.isClippedToBelow, isTrue);
    expect(layers.hasChanged, isTrue);

    await tester.tap(find.byKey(Keys.layerAlphaLockButton));
    await tester.tap(find.byKey(Keys.layerClipToBelowButton));
    await tester.pumpAndSettle();
    expect(layers.list.first.preserveAlpha, isFalse);
    expect(layers.list.first.isClippedToBelow, isFalse);
    await drainThumbnailTimer(tester);
  });

  testWidgets('the thumbnail menu locks the transparency and clips the layer', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: addTopLayer);

    await pickFromMenu(tester, LayerAction.alphaLock);
    expect(layers.list.first.preserveAlpha, isTrue);

    await pickFromMenu(tester, LayerAction.clipToBelow);
    expect(layers.list.first.isClippedToBelow, isTrue);
    await drainThumbnailTimer(tester);
  });

  testWidgets('the bottom layer is not offered a clip', (WidgetTester tester) async {
    await pumpSelector(tester);

    expect(find.byKey(Keys.layerAlphaLockButton), findsOneWidget);
    expect(find.byKey(Keys.layerClipToBelowButton), findsNothing);
    await drainThumbnailTimer(tester);
  });

  testWidgets('a clipped layer that became the bottom one can be released', (WidgetTester tester) async {
    await pumpSelector(tester, arrange: (LayersProvider layers) => layers.list.first.isClippedToBelow = true);

    await tester.tap(find.byKey(Keys.layerClipToBelowButton));
    await tester.pumpAndSettle();

    expect(layers.list.first.isClippedToBelow, isFalse);
    await drainThumbnailTimer(tester);
  });

  for (final bool minimal in <bool>[false, true]) {
    testWidgets('a layer that is not selected shows its transparency lock and clip (minimal: $minimal)', (
      WidgetTester tester,
    ) async {
      await pumpSelector(
        tester,
        minimal: minimal,
        isSelected: false,
        arrange: (LayersProvider layers) => layers.addTop(name: _topLayerName)
          ..preserveAlpha = true
          ..isClippedToBelow = true,
      );

      expect(badge(AppIcon.alphaLock), findsOneWidget);
      expect(badge(AppIcon.clipToBelow), findsOneWidget);
      await drainThumbnailTimer(tester);
    });
  }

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

    expect(badge(AppIcon.lock), findsOneWidget);
    expect(badge(AppIcon.visibilityOff), findsOneWidget);
    await drainThumbnailTimer(tester);
  });
}
