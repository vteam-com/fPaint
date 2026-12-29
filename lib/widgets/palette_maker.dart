import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/palette_extraction.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/name_dialog.dart';
import 'package:fpaint/widgets/picture_file_picker.dart';

/// The name offered for the next palette of [app].
String suggestedPaletteName(AppLocalizations l10n, AppProvider app) =>
    l10n.paletteDefaultName(app.preferences.colorPalettes.length + AppMath.one);

/// Makes a palette of the colors of [app]'s artwork, all visible layers
/// together.
Future<void> createPaletteFromArtwork(BuildContext context, AppProvider app) async {
  final Size size = app.layers.size;
  final ({int width, int height, double scale}) target = fitLongestSide(
    size.width.round(),
    size.height.round(),
    AppPalette.sampleMaxSide,
  );
  final ui.Image artwork = await renderCanvasImage(
    width: target.width,
    height: target.height,
    draw: (ui.Canvas canvas) {
      canvas.scale(target.scale);
      app.layers.renderVisibleLayers(canvas);
    },
  );
  if (context.mounted) {
    await createPaletteFromPicture(context, app, artwork);
  }
  artwork.dispose();
}

/// Makes a palette of the colors of a picture the artist chooses.
Future<void> createPaletteFromFile(BuildContext context, AppProvider app) async {
  final ui.Image? picture = await choosePicture(context);
  if (picture == null) {
    return;
  }
  if (context.mounted) {
    await createPaletteFromPicture(context, app, picture);
  }
  picture.dispose();
}

/// Makes a palette of the colors of [picture], under a name the artist gives.
/// Keeps nothing when the naming is cancelled. [picture] stays the caller's to
/// dispose.
Future<void> createPaletteFromPicture(BuildContext context, AppProvider app, ui.Image picture) async {
  final AppLocalizations l10n = context.l10n;
  final List<ui.Color> colors = await extractPaletteFromImage(picture);
  if (!context.mounted) {
    return;
  }
  if (colors.isEmpty) {
    context.showSnackBarMessage(l10n.paletteNoColors);
    return;
  }
  final String? name = await showNameDialog(
    context: context,
    title: l10n.paletteName,
    initialName: suggestedPaletteName(l10n, app),
  );
  if (name == null) {
    return;
  }
  app.addPalette(ColorPalette(name: name, colors: colors));
  if (context.mounted) {
    context.showSnackBarMessage(l10n.paletteSaved(name));
  }
}
