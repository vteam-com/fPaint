// ignore: avoid_web_libraries_in_flutter
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:fpaint/providers/app_preferences.dart';
import 'package:web/web.dart' as web;

const String _htmlAnchorTag = 'a';

/// A web save has no dialog to title.
const String _noDialogTitle = '';

/// Writes the file straight to the browser's downloads.
///
/// The web build has no save dialog, so the dialog arguments are ignored; the
/// signature matches the desktop build so callers stay platform-agnostic.
/// Format-agnostic on purpose — see the non-web counterpart.
Future<void> exportToDestination({
  required String dialogTitle,
  required String suggestedFileName,
  required Future<void> Function(String) write,
  AppPreferences? preferences,
  String Function(String)? resolveRecentFilePath,
}) async {
  // The browser picks the destination itself, so the dialog title has
  // nowhere to go, and there is no recent-file list to record. Only the
  // resolved name reaches the download.
  _ignoreDesktopOnlyArguments(dialogTitle, preferences);
  final String downloadName = resolveRecentFilePath?.call(suggestedFileName) ?? suggestedFileName;
  await write(downloadName);
}

/// The web build's `saveToPathWithFileAccess`: a browser can't write a file
/// in place, so saving is an export, delivered as a download named [filePath].
Future<void> saveToPathWithFileAccess({
  required String filePath,
  required AppPreferences? preferences,
  required Future<void> Function(String) saveAction,
}) {
  return exportToDestination(
    dialogTitle: _noDialogTitle,
    suggestedFileName: filePath,
    write: saveAction,
    preferences: preferences,
  );
}

/// Consumes the arguments the desktop save dialog needs and the web build has
/// no use for, keeping one shared [exportToDestination] signature.
void _ignoreDesktopOnlyArguments(
  String dialogTitle,
  AppPreferences? preferences,
) {
  if (dialogTitle.isEmpty || preferences == null) {
    return;
  }
}

/// Delivers already-encoded export [bytes] as a browser download named
/// [filePath].
Future<void> writeExportBytes(
  String filePath,
  Uint8List bytes,
) async {
  downloadBlob(bytes, filePath);
}

/// Downloads a file represented by the given image bytes and file name.
///
/// This function creates a Blob from the provided image bytes, generates an
/// object URL for the Blob, creates an anchor element for downloading the file,
/// triggers the download, and then revokes the object URL.
///
/// [image] The image bytes to be downloaded.
/// [fileName] The name of the file to be downloaded.
void downloadBlob(Uint8List image, String fileName) {
  // Hand the Blob the bytes view itself, not its backing buffer: encoders
  // return a view into a larger, over-allocated buffer, and `image.buffer`
  // would append that buffer's unused tail to the downloaded file.
  final JSUint8Array jsBytes = image.toJS;

  // Create a Blob from exactly those bytes
  final web.Blob blob = web.Blob(
    <JSUint8Array>[jsBytes].toJS,
    web.BlobPropertyBag(type: 'application/octet-stream'),
  );

  // Generate an object URL for the Blob
  final String url = web.URL.createObjectURL(blob);

  // Create an anchor element for downloading the file
  final web.HTMLAnchorElement anchor = web.document.createElement(_htmlAnchorTag) as web.HTMLAnchorElement;
  anchor.href = url;
  anchor.target = '_blank';
  anchor.download = fileName;

  // Trigger the download
  anchor.click();

  // Revoke the object URL after the download
  web.URL.revokeObjectURL(url);
}
