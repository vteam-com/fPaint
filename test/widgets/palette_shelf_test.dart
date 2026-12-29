import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/palette_maker.dart';
import 'package:fpaint/widgets/palette_shelf.dart';
import 'package:fpaint/widgets/palette_swatches.dart';
import 'package:fpaint/widgets/reference_picture_actions.dart';

import '../helpers/file_flow_harness.dart';
import '../helpers/layer_pixel_test_helpers.dart';
import '../helpers/picture_test_helpers.dart';

const String _name = 'Dusk';
const Color _red = Color(0xFFD02020);
const Color _blue = Color(0xFF2040C0);
const ColorPalette _dusk = ColorPalette(name: _name, colors: <Color>[_red, _blue]);
const ColorPalette _dawn = ColorPalette(name: 'Dawn', colors: <Color>[_blue]);
const double _shelfWidth = 280;
const double _railWidth = 60;
const Size _artworkSize = Size(400, 200);

Key _swatch(int index) => ValueKey<String>('${Keys.paletteSwatchKeyPrefixText}$index');

void main() {
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));

  Future<FileFlowHost> pumpShelf(WidgetTester tester, {bool compact = false}) => pumpFileFlowHost(
    tester,
    canvasSize: _artworkSize,
    bodyBuilder: (BuildContext context) => Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: compact ? _railWidth : _shelfWidth,
        child: PaletteShelf(appProvider: AppProvider.of(context), compact: compact),
      ),
    ),
  );

  List<ColorPalette> palettes(FileFlowHost host) => host.preferences.colorPalettes;

  Future<void> chooseFromMenu(WidgetTester tester, String item) async {
    await tester.tap(find.byKey(Keys.paletteMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  /// Lets the real image work behind [item] of the menu run until [finder]
  /// shows.
  Future<void> chooseAndWaitFor(WidgetTester tester, String item, Finder finder) async {
    await chooseFromMenu(tester, item);
    for (int attempt = 0; attempt < 50 && finder.evaluate().isEmpty; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
    expect(finder, findsOneWidget);
  }

  Future<void> giveName(WidgetTester tester, String name) async {
    await tester.enterText(find.byKey(Keys.nameDialogTextField), name);
    await tester.tap(find.byKey(Keys.nameDialogApplyButton));
    await tester.pumpAndSettle();
  }

  testWidgets('the add button starts a palette, then adds to it', (WidgetTester tester) async {
    final FileFlowHost host = await pumpShelf(tester);
    expect(find.text(l10n.paletteEmpty), findsOneWidget);
    expect(find.text(l10n.paletteNoneYet), findsOneWidget);

    host.app.brushColor = _red;
    await tester.tap(find.byKey(Keys.paletteAddColorButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.paletteDefaultName(1)), findsOneWidget);
    expect(find.text(l10n.paletteEmpty), findsNothing);

    host.app.brushColor = _blue;
    await tester.tap(find.byKey(Keys.paletteAddColorButton));
    await tester.pumpAndSettle();
    expect(palettes(host).single.colors, <Color>[_red, _blue]);
    expect(find.byKey(_swatch(1)), findsOneWidget);
  });

  for (final bool compact in <bool>[false, true]) {
    testWidgets('a swatch sets the color (compact: $compact)', (WidgetTester tester) async {
      final FileFlowHost host = await pumpShelf(tester, compact: compact);
      host.app.addPalette(_dusk);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_swatch(1)));
      await tester.pumpAndSettle();
      expect(host.app.brushColor, _blue);
      expect(tester.widget<PaletteSwatches>(find.byType(PaletteSwatches)).selected, _blue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('holding or right-clicking a swatch offers to remove it', (WidgetTester tester) async {
    final FileFlowHost host = await pumpShelf(tester);
    host.app.addPalette(_dusk);
    await tester.pumpAndSettle();

    await tester.longPress(find.byKey(_swatch(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.paletteRemoveColor));
    await tester.pumpAndSettle();
    expect(palettes(host).single.colors, <Color>[_blue]);

    await tester.tap(find.byKey(_swatch(0)), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(500, 500));
    await tester.pumpAndSettle();
    expect(palettes(host).single.colors, <Color>[_blue], reason: 'leaving the menu keeps the color');
  });

  testWidgets('the menu switches, renames, and deletes with an undo', (WidgetTester tester) async {
    final FileFlowHost host = await pumpShelf(tester);
    host.app
      ..addPalette(_dusk)
      ..addPalette(_dawn);
    await tester.pumpAndSettle();

    await chooseFromMenu(tester, _name);
    expect(host.app.selectedPalette?.name, _name);
    expect(find.byKey(_swatch(1)), findsOneWidget);

    await chooseFromMenu(tester, l10n.paletteRename);
    await giveName(tester, 'Evening');
    expect(palettes(host).first.name, 'Evening');

    await chooseFromMenu(tester, l10n.paletteDelete);
    expect(palettes(host).single.name, 'Dawn');
    expect(find.text(l10n.paletteDeleted('Evening')), findsOneWidget);
    await tester.tap(find.byKey(Keys.notificationAction));
    await tester.pumpAndSettle();
    expect(palettes(host).first.name, 'Evening');
    expect(host.app.selectedPaletteIndex, 0);
  });

  testWidgets('makes a palette from the artwork', (WidgetTester tester) async {
    final FileFlowHost host = await pumpShelf(tester);
    fillLayerRect(host.layers.selectedLayer, Offset.zero & _artworkSize, _red);
    fillLayerRect(host.layers.selectedLayer, const Rect.fromLTWH(0, 0, 200, 200), _blue);

    await chooseAndWaitFor(tester, l10n.paletteFromArtwork, find.byKey(Keys.nameDialogTextField));
    expect(find.text(l10n.paletteDefaultName(1)), findsOneWidget, reason: 'the suggested name');
    await giveName(tester, _name);

    expect(palettes(host).single.name, _name);
    expect(palettes(host).single.colors, <Matcher>[isColorNear(_blue), isColorNear(_red)]);
    expect(find.text(l10n.paletteSaved(_name)), findsOneWidget);
    await drainFileFlowTimers(tester);
  });

  testWidgets('says so when the artwork has no colors', (WidgetTester tester) async {
    final FileFlowHost host = await pumpShelf(tester);
    host.layers.selectedLayer.isVisible = false;

    await chooseAndWaitFor(tester, l10n.paletteFromArtwork, find.text(l10n.paletteNoColors));
    expect(palettes(host), isEmpty);
    await drainFileFlowTimers(tester);
  });

  group('from a chosen picture', () {
    late String path;

    /// Installs a file dialog that answers with a file called [name] holding
    /// [bytes].
    Future<FakeFilePicker> offerFile(WidgetTester tester, String name, {List<int>? bytes}) async {
      await tester.runAsync(() async {
        final Directory folder = await Directory.systemTemp.createTemp('fpaint_palette_');
        addTearDown(() => folder.deleteSync(recursive: true));
        path = '${folder.path}${Platform.pathSeparator}$name';
        await File(path).writeAsBytes(bytes ?? await encodeSolidPng(width: 4, height: 4));
      });
      final FakeFilePicker picker = FakeFilePicker(pickedPath: path);
      installFilePicker(picker);
      return picker;
    }

    testWidgets('makes a palette of its colors', (WidgetTester tester) async {
      await offerFile(tester, 'photo.png');
      final FileFlowHost host = await pumpShelf(tester);

      await chooseAndWaitFor(tester, l10n.paletteFromPicture, find.byKey(Keys.nameDialogTextField));
      await giveName(tester, _name);
      expect(palettes(host).single.colors.single, isColorNear(fileFlowFixtureColor));
      expect(host.layers.hasChanged, isFalse);
      await drainFileFlowTimers(tester);
    });

    testWidgets('changes nothing when the name is cancelled', (WidgetTester tester) async {
      final FileFlowHost host = await pumpShelf(tester);
      await tester.runAsync(() async {
        final ui.Image picture = await createQuartersPicture(_artworkSize);
        final Future<void> making = createPaletteFromPicture(host.context, host.app, picture);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();
        Navigator.of(host.context).pop();
        await making;
        picture.dispose();
      });
      await tester.pumpAndSettle();
      expect(palettes(host), isEmpty);
    });

    testWidgets('changes nothing when no file is chosen', (WidgetTester tester) async {
      installFilePicker(FakeFilePicker());
      final FileFlowHost host = await pumpShelf(tester);
      await chooseFromMenu(tester, l10n.paletteFromPicture);
      await runReal(tester, () => toggleReferencePicture(host.context, host.app));
      expect(palettes(host), isEmpty);
      expect(host.app.referenceWindow.isOpen, isFalse);
    });

    testWidgets('reports a file it cannot read', (WidgetTester tester) async {
      final FileFlowHost host = await pumpShelf(tester);

      await offerFile(tester, 'notes.txt');
      await runReal(tester, () => chooseReferencePicture(host.context, host.app));
      expect(find.text(l10n.fileFormatNotSupported('txt')), findsOneWidget);
      await drainFileFlowTimers(tester);

      await offerFile(tester, 'broken.png', bytes: <int>[1, 2, 3]);
      await runReal(tester, () => chooseReferencePicture(host.context, host.app));
      expect(find.textContaining(l10n.failedToLoadImage('')), findsOneWidget);
      await drainFileFlowTimers(tester);

      installFilePicker(FakeFilePicker(error: StateError('no dialog')));
      await runReal(tester, () => chooseReferencePicture(host.context, host.app));
      expect(find.textContaining('no dialog'), findsOneWidget);
      await drainFileFlowTimers(tester);

      expect(host.app.referenceWindow.isOpen, isFalse);
    });

    testWidgets('the reference picture asks for a file once, then only shows and hides', (WidgetTester tester) async {
      final FakeFilePicker picker = await offerFile(tester, 'photo.png');
      final FileFlowHost host = await pumpShelf(tester);
      Future<void> toggle() => runReal(tester, () => toggleReferencePicture(host.context, host.app));

      await toggle();
      expect(host.app.referenceWindow.isOpen, isTrue);
      await toggle();
      expect(host.app.referenceWindow.isOpen, isFalse);
      await toggle();
      expect(host.app.referenceWindow.isOpen, isTrue);
      expect(picker.pickCount, 1);
    });
  });
}
