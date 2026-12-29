import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:fpaint/models/reference_window_model.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/picture_file_picker.dart';

/// Shows or hides the reference window, asking for a picture the first time.
Future<void> toggleReferencePicture(BuildContext context, AppProvider app) async {
  final ReferenceWindowModel window = app.referenceWindow;
  if (window.isOpen) {
    window.close();
  } else if (window.picture != null) {
    window.open();
  } else {
    await chooseReferencePicture(context, app);
  }
}

/// Asks for a picture and shows it in the reference window. Changes nothing
/// when none is chosen.
Future<void> chooseReferencePicture(BuildContext context, AppProvider app) async {
  final ui.Image? picture = await choosePicture(context);
  if (picture != null) {
    await app.referenceWindow.show(picture);
  }
}
