import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/files/export_file_name.dart';
import 'package:fpaint/files/file_operation_exception.dart';
import 'package:fpaint/files/import_file_format.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/undo_provider.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger(logNameImportFiles);

/// Asks for a picture file and decodes it, whatever its format, into one
/// picture that is the caller's to dispose. Completes with null when none was
/// chosen, or when it cannot be read, which it reports.
Future<ui.Image?> choosePicture(BuildContext context) async {
  final AppLocalizations l10n = context.l10n;
  // Through the context where there is one: only the standalone app has the
  // global overlay that [showImportError] uses.
  void report(String message) => context.mounted
      ? context.showSnackBarMessage(message, duration: AppDefaults.fileImportFeedbackDuration, copyable: true)
      : showImportError(message);

  try {
    final PlatformFile? file = await FilePicker.pickFile(
      dialogTitle: l10n.fpaintLoadImage,
      windowsOptions: const WindowsOptions(lockParentWindow: true),
      linuxOptions: const LinuxOptions(lockParentWindow: true),
    );
    if (file == null) {
      return null;
    }
    return await decodeFlattenedPicture(
      bytes: await file.readAsBytes(),
      fileName: file.name,
      l10n: l10n,
      onError: report,
    );
  } catch (e) {
    _log.severe('Error choosing a picture', e);
    report(l10n.failedToLoadImage(e.toString()));
    return null;
  }
}

/// Decodes [bytes], a file called [fileName], into one picture that is the
/// caller's to dispose, or tells [onError] why it cannot and completes with
/// null.
///
/// Layered formats (ORA, PSD, TIFF) are decoded into a scratch document and
/// composited with their own blend modes and opacities, so the picture looks
/// exactly like the file would when opened.
Future<ui.Image?> decodeFlattenedPicture({
  required Uint8List bytes,
  required String fileName,
  required AppLocalizations l10n,
  ValueChanged<String> onError = showImportError,
}) async {
  final ImportFileFormat? format = ImportFileFormat.fromFileName(fileName);
  if (format == null) {
    onError(l10n.fileFormatNotSupported(fileExtensionOf(fileName)));
    return null;
  }
  final LayersProvider scratch = LayersProvider(undoProvider: UndoProvider());
  try {
    final bool loaded = await readDocument(
      layers: scratch,
      bytes: bytes,
      format: format,
      fileName: fileName,
      l10n: l10n,
      onError: onError,
    );
    if (!loaded) {
      return null;
    }
    final ui.Image flattened = await scratch.capturePainterToImage();
    // Hand the composite over to the caller; the scratch document must not
    // dispose it.
    scratch.cachedImage = null;
    return flattened;
  } finally {
    scratch.dispose();
  }
}

/// Decodes [bytes] as [format] into [layers] (replacing the document) and
/// tells [onError] about any failure. Completes with whether it loaded.
Future<bool> readDocument({
  required LayersProvider layers,
  required Uint8List bytes,
  required ImportFileFormat format,
  required String fileName,
  required AppLocalizations l10n,
  ValueChanged<String> onError = showImportError,
}) async {
  try {
    await format.read(layers, bytes, fileName);
    return true;
  } catch (e) {
    onError(_importErrorMessage(l10n, format, fileName, e));
    return false;
  }
}

/// Shows an import error via the global overlay (so it survives async gaps and
/// does not depend on a possibly-unmounted [BuildContext]), with a copy button
/// so the user can copy the (often exception-bearing) message.
void showImportError(String message) {
  showGlobalSnackBarMessage(
    message,
    duration: AppDefaults.fileImportFeedbackDuration,
    copyable: true,
  );
}

/// The user-facing message for a failed decode of [fileName] as [format].
String _importErrorMessage(
  AppLocalizations l10n,
  ImportFileFormat format,
  String fileName,
  Object error,
) {
  if (error is HeicConversionException) {
    return l10n.fileFormatNotSupportedOnPlatform(fileExtensionOf(fileName));
  }
  return format.supportsLayers ? l10n.errorProcessingFile(error.toString()) : l10n.failedToLoadImage(error.toString());
}
