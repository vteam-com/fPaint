// ignore_for_file: use_build_context_synchronously

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/models/reference_window_model.dart';
import 'package:fpaint/providers/app_provider.dart';

import 'file_flow_harness.dart';
import 'layer_pixel_test_helpers.dart';
import 'painting_test_helpers.dart';
import 'showcase_painting_helpers.dart';

// Real-UI helpers for the reference picture and the artist's palettes, which
// the showcase scenario paints with.

const String _referenceFolderPrefix = 'fpaint_reference_';
const String _referenceFileName = 'sunset_study.png';

/// Where the title bar is held to move the window, from its top left corner.
const Offset _titleBarGrip = Offset(60, 14);

/// Opens the picture [draw] paints in the reference window, through the main
/// menu and the file dialog.
Future<void> openReferencePictureViaUi(
  WidgetTester tester, {
  required Size size,
  required void Function(ui.Canvas canvas) draw,
}) async {
  final Directory folder = Directory.systemTemp.createTempSync(_referenceFolderPrefix);
  addTearDown(() => folder.deleteSync(recursive: true));
  final File file = File('${folder.path}${Platform.pathSeparator}$_referenceFileName');
  await tester.runAsync(() async {
    final ui.Image picture = await renderCanvasImage(
      width: size.width.round(),
      height: size.height.round(),
      draw: draw,
    );
    final ByteData? png = await picture.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    file.writeAsBytesSync(png!.buffer.asUint8List());
  });
  installFilePicker(FakeFilePicker(pickedPath: file.path));

  final ReferenceWindowModel window = appProviderFromTester(tester).referenceWindow;
  await openMainMenu(tester);
  await tapByKey(tester, Keys.mainMenuReferencePicture);
  expect(await pumpUntilIdle(tester, () => window.isOpen), isTrue, reason: 'The reference picture should open');
  await captureShowcaseFrame(tester);
}

/// Drags the reference window by its title bar until its top left corner is at
/// [canvasPoint].
Future<void> moveReferenceWindowViaUi(WidgetTester tester, {required Offset canvasPoint}) async {
  final Offset from = tester.getTopLeft(find.byKey(Keys.referenceWindowTitleBar)) + _titleBarGrip;
  await captureShowcaseFrame(tester);
  await dragLikeHuman(tester, from, canvasToScreen(tester, canvasPoint) + _titleBarGrip);
  await captureShowcaseFrame(tester);
}

/// Taps the reference picture at [fraction] of its size to take the color
/// there, which should be [expected].
Future<void> pickReferenceColorViaUi(WidgetTester tester, Offset fraction, {required Color expected}) async {
  final Rect picture = tester.getRect(find.byKey(Keys.referenceWindowPicture));
  await captureShowcaseFrame(tester);
  await tapLikeHumanWithoutSettling(
    tester,
    picture.topLeft + Offset(picture.width * fraction.dx, picture.height * fraction.dy),
  );
  expect(appProviderFromTester(tester).brushColor, isColorNear(expected));
}

/// Saves the colors of the reference picture as the palette [name].
Future<void> makePaletteFromReferenceViaUi(WidgetTester tester, String name) async {
  final AppProvider appProvider = appProviderFromTester(tester);
  final Finder nameField = find.byKey(Keys.nameDialogTextField);
  await tapByKey(tester, Keys.referenceWindowPaletteButton);
  await pumpUntilIdle(tester, () => nameField.evaluate().isNotEmpty);
  await pumpForDialogTransition(tester);
  await tester.enterText(nameField, name);
  await tapByKey(tester, Keys.nameDialogApplyButton);
  await pumpForDialogTransition(tester);
  expect(appProvider.selectedPalette?.name, name);
}

/// Closes the reference window.
Future<void> closeReferencePictureViaUi(WidgetTester tester) async {
  await tapByKey(tester, Keys.referenceWindowCloseButton);
  expect(appProviderFromTester(tester).referenceWindow.isOpen, isFalse);
}

/// Taps the swatch of [color] in the palette in use, opening My palettes in the
/// tools panel first when it is closed.
Future<void> pickPaletteColorViaUi(WidgetTester tester, Color color) async {
  final AppProvider appProvider = appProviderFromTester(tester);
  final ColorPalette palette = appProvider.selectedPalette!;
  final int index = palette.colors.indexWhere((Color other) => isColorNear(color).matches(other, <Object?, Object?>{}));
  expect(index, isNonNegative, reason: 'The palette should hold $color');
  final Key swatch = ValueKey<String>('${Keys.paletteSwatchKeyPrefixText}$index');
  if (find.byKey(swatch).evaluate().isEmpty) {
    await tapByKey(tester, Keys.toolPanelPalettesToggle);
  }
  await tapByKey(tester, swatch);
  expect(appProvider.brushColor, palette.colors[index]);
}
