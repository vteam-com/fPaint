import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/app_command.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/selection_command.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/selector_mode_display.dart';
import 'package:fpaint/models/selector_model.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/widgets/layer_actions.dart';

/// Where the icons are on disk; [AppIcon.assetPath] is below it.
const String _assetRoot = 'lib';

/// How every icon starts: the same grid, line weight and round line ends.
const String _style =
    '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" '
    'stroke="#000" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">';

/// The grid the icons are drawn on, and how many pixels a point of it takes in
/// the pictures checked here.
const int _grid = 24;
const int _scale = 4;
const int _side = _grid * _scale;

void main() {
  test('every drawing belongs to an icon and has the style of the set', () {
    final Set<String> drawings = Directory(
      '$_assetRoot/assets/icons',
    ).listSync().map((FileSystemEntity file) => file.path).toSet();
    expect(drawings, AppIcon.values.map((AppIcon icon) => '$_assetRoot/${icon.assetPath}').toSet());

    for (final String path in drawings) {
      expect(File(path).readAsStringSync(), startsWith(_style), reason: path);
    }
  });

  test('an icon means one thing', () {
    final LayerProvider layer = LayerProvider(
      name: 'Layer',
      size: const ui.Size(1, 1),
      onThumbnailChanged: () {},
    );
    final Map<AppIcon, Set<String>> meanings = <AppIcon, Set<String>>{};
    void add(AppIcon icon, String meaning) => meanings.putIfAbsent(icon, () => <String>{}).add(meaning);

    for (final AppCommand command in AppCommand.values) {
      add(command.icon, command.name);
    }
    for (final SelectionCommand command in SelectionCommand.values) {
      add(command.icon, command.name);
    }
    for (final ToolKind tool in ToolKind.values) {
      add(tool.icon, tool.name);
    }
    for (final SelectorMode mode in SelectorMode.values) {
      add(mode.icon, 'select by ${mode.name}');
    }
    for (final SelectionEffect effect in SelectionEffect.values) {
      add(effect.icon, 'effect ${effect.name}');
    }
    for (final LayerAction action in LayerAction.values) {
      final String meaning = switch (action) {
        // The eye shows and hides, one layer or the others.
        LayerAction.visibility || LayerAction.showAll => 'show',
        LayerAction.hideOthers => 'hide',
        _ => 'layer ${action.name}',
      };
      add(action.icon(layer), meaning);
    }
    // What the panels and the toolbar add to those.
    add(AppIcon.layers, 'the Layers panel');
    add(AppIcon.allLayers, 'work on every layer');
    add(AppIcon.pickLayer, 'pick a layer on the canvas');
    add(AppIcon.eyedropper, 'pick a color on the canvas');
    add(AppIcon.artwork, 'the artwork');
    add(AppIcon.rotateCanvas, 'turn the artwork');
    add(AppIcon.rotate, 'drag to turn');
    add(AppIcon.resetRotation, 'turn the view back');
    add(AppIcon.settings, "the app's settings");
    add(AppIcon.options, 'the options of a tool');
    add(AppIcon.effects, 'the effects');

    final Iterable<MapEntry<AppIcon, Set<String>>> shared = meanings.entries.where(
      (MapEntry<AppIcon, Set<String>> entry) => entry.value.length > 1,
    );
    expect(shared, isEmpty);
  });

  testWidgets('every icon draws, inside its grid', (WidgetTester tester) async {
    await tester.runAsync(() async {
      for (final AppIcon icon in AppIcon.values) {
        final Uint8List alpha = await _drawnAlpha(icon);
        int drawn = 0;
        int cut = 0;
        for (int y = 0; y < _side; y++) {
          for (int x = 0; x < _side; x++) {
            if (alpha[y * _side + x] == 0) {
              continue;
            }
            drawn++;
            if (x == 0 || y == 0 || x == _side - 1 || y == _side - 1) {
              cut++;
            }
          }
        }
        expect(drawn, greaterThan(_side), reason: '${icon.name} draws something');
        expect(cut, 0, reason: '${icon.name} reaches past the edge');
      }
    });
  });
}

/// The opacity of each pixel of [icon], [_side] pixels wide and high.
Future<Uint8List> _drawnAlpha(AppIcon icon) async {
  final PictureInfo info = await vg.loadPicture(
    SvgStringLoader(File('$_assetRoot/${icon.assetPath}').readAsStringSync()),
    null,
  );
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..scale(_scale.toDouble())
    ..drawPicture(info.picture);
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(_side, _side);
  final ByteData bytes = (await image.toByteData())!;
  picture.dispose();
  info.picture.dispose();
  image.dispose();
  return Uint8List.fromList(<int>[
    for (int pixel = 0; pixel < _side * _side; pixel++) bytes.getUint8((pixel + 1) * AppMath.bytesPerPixel - 1),
  ]);
}
