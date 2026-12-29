import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/widget_test_harness.dart';

const Color _red = Color(0xFFD02020);
const Color _blue = Color(0xFF2040C0);
const ColorPalette _dusk = ColorPalette(name: 'Dusk', colors: <Color>[_red]);
const ColorPalette _dawn = ColorPalette(name: 'Dawn', colors: <Color>[_blue]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppPreferences preferences;
  late AppProvider appProvider;

  setUp(() async {
    preferences = await createTestPreferences();
    appProvider = AppProvider(preferences: preferences);
  });

  List<String> names() => <String>[for (final ColorPalette palette in preferences.colorPalettes) palette.name];

  test('there is no palette until one is made', () {
    expect(appProvider.selectedPaletteIndex, isNull);
    expect(appProvider.selectedPalette, isNull);
  });

  test('a new palette is shown, and another can be chosen', () {
    appProvider.addPalette(_dusk);
    appProvider.addPalette(_dawn);
    expect(appProvider.selectedPalette?.name, 'Dawn');

    appProvider.selectPalette(0);
    expect(appProvider.selectedPalette?.name, 'Dusk');
  });

  test('colors are added and taken out', () {
    appProvider.addPalette(_dusk);
    appProvider.addPaletteColor(0, _blue);
    expect(appProvider.selectedPalette?.colors, <Color>[_red, _blue]);

    appProvider.removePaletteColor(0, 0);
    expect(appProvider.selectedPalette?.colors, <Color>[_blue]);
  });

  test('deleting shows a neighbor, and undoing puts the palette back in its place', () {
    appProvider.addPalette(_dusk);
    appProvider.addPalette(_dawn);

    appProvider.deletePalette(1);
    expect(appProvider.selectedPalette?.name, 'Dusk');
    appProvider.insertPalette(1, _dawn);

    appProvider.deletePalette(0);
    expect(appProvider.selectedPalette?.name, 'Dawn');
    appProvider.insertPalette(0, _dusk);
    expect(names(), <String>['Dusk', 'Dawn']);
    expect(appProvider.selectedPaletteIndex, 0);

    appProvider.deletePalette(0);
    appProvider.deletePalette(0);
    expect(appProvider.selectedPalette, isNull);
    // Both are gone by now, so the end is the only place left.
    appProvider.insertPalette(1, _dawn);
    expect(names(), <String>['Dawn']);
  });

  test('the palettes and the one in use survive a restart', () async {
    appProvider.addPalette(_dusk);
    appProvider.addPalette(_dawn);
    appProvider.renamePalette(0, 'Evening');
    await pumpEventQueue();

    final AppPreferences reloaded = AppPreferences();
    await reloaded.getPref();
    expect(
      <String>[for (final ColorPalette palette in reloaded.colorPalettes) palette.name],
      <String>[
        'Evening',
        'Dawn',
      ],
    );
    expect(reloaded.colorPalettes.first.colors, <Color>[_red]);
    expect(AppProvider(preferences: reloaded).selectedPalette?.name, 'Evening');
  });

  test('a palette made before the stored ones have loaded joins them', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppPreferences.keyColorPalettes: <String>[_dusk.encode(), 'damaged'],
    });
    final AppPreferences loading = AppPreferences();
    final AppProvider early = AppProvider(preferences: loading);
    early.addPalette(_dawn);
    await loading.getPref();
    await pumpEventQueue();

    expect(<String>[for (final ColorPalette palette in loading.colorPalettes) palette.name], <String>['Dusk', 'Dawn']);
  });
}
