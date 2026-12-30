import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/files/export_file_name.dart';
import 'package:fpaint/files/flat_image_reader.dart';
import 'package:fpaint/files/import_file_format.dart';
import 'package:fpaint/files/local_file.dart';
import 'package:fpaint/helpers/image_helper.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/security_scoped_file_service.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/confirm_discard_dialog.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/new_canvas_dialog.dart';
import 'package:fpaint/widgets/picture_file_picker.dart';
import 'package:logging/logging.dart';

const String _defaultCanvasDimension = '800';

final Logger _log = Logger(logNameImportFiles);

/// Replaces the current document with the clipboard image and fits it to the
/// view.
///
/// Performs no discard confirmation — use [newDocumentFromClipboardGuarded]
/// unless the caller has already confirmed discarding unsaved work.
/// Completes with `true` when a new document was created.
Future<bool> createDocumentFromClipboard(
  AppProvider appProvider,
  ShellProvider shellProvider,
) async {
  final bool created = await appProvider.newDocumentFromClipboardImage();
  if (created) {
    _forgetLoadedFile(shellProvider);
    shellProvider.requestCanvasFit();
  }
  return created;
}

/// Detaches a new document from the file the previous one was loaded from, so
/// Save asks where to put it instead of overwriting that file.
void _forgetLoadedFile(ShellProvider shellProvider) {
  shellProvider.loadedFileName = '';
}

/// The single "New from clipboard" entry point for menus, shortcuts and
/// dialogs.
///
/// Does nothing when the clipboard holds no image. Otherwise asks the user to
/// confirm discarding unsaved changes (if any), then creates the document via
/// [createDocumentFromClipboard] and fits the canvas to the view.
///
/// [appProvider] and [shellProvider] default to the instances found in
/// [context]; pass them explicitly when [context] sits above the editor scope.
/// Completes with `true` when a new document was created.
Future<bool> newDocumentFromClipboardGuarded(
  BuildContext context, {
  AppProvider? appProvider,
  ShellProvider? shellProvider,
}) async {
  final AppProvider app = appProvider ?? AppProvider.of(context);
  final ShellProvider shell = shellProvider ?? ShellProvider.of(context);

  if (!await clipboardHasImage() || !context.mounted) {
    return false;
  }
  if (!await confirmDiscardIfChanged(context, app.layers)) {
    return false;
  }
  return createDocumentFromClipboard(app, shell);
}

/// Handles the creation of a new file within the application.
///
/// This asynchronous function is triggered when the user opts to create a
/// new file. It performs necessary operations to initialize the new file
/// and integrates it into the application's context.
///
/// [context] The BuildContext of the widget that invokes this function.
Future<void> onFileNew(BuildContext context) async {
  final AppProvider appProvider = AppProvider.of(context);
  final ShellProvider shellProvider = ShellProvider.of(context);

  if (!await confirmDiscardIfChanged(context, appProvider.layers)) {
    return;
  }

  // Dialog to get desired canvas size
  final bool offNewDocFromClipboard = await clipboardHasImage();

  if (context.mounted) {
    await showAppDialog<void>(
      context: context,
      builder: (BuildContext _) => NewCanvasDialog(
        initialDimension: _defaultCanvasDimension,
        onCreate: (Size size) {
          appProvider.canvasClear(size);
          _forgetLoadedFile(shellProvider);
          shellProvider.requestCanvasFit();
        },
        // Discard was already confirmed at the top of onFileNew.
        onNewFromClipboard: offNewDocFromClipboard
            ? () => createDocumentFromClipboard(appProvider, shellProvider)
            : null,
      ),
    );
  }
}

/// Opens a file and performs necessary operations.
///
/// This function is triggered when a file is opened in the application.
/// It performs asynchronous operations to handle the file appropriately.
///
/// Parameters:
/// - `context`: The `BuildContext` of the current widget tree.
///
/// Returns:
/// - A `Future<void>` indicating the completion of the file open operation.
Future<void> onFileOpen(BuildContext context) async {
  final ShellProvider shellProvider = ShellProvider.of(context);
  final LayersProvider layers = LayersProvider.of(context);
  final AppLocalizations l10n = context.l10n;
  // Resolve the preferences provider before any await so recent-file tracking
  // never reaches back into a possibly-defunct BuildContext.
  final AppPreferences preferences = AppPreferences.of(context);

  if (!await confirmDiscardIfChanged(context, layers)) {
    return;
  }

  if (!context.mounted) {
    return;
  }

  if (SecurityScopedFileService.supportsInPlaceDocuments) {
    await _openInPlaceDocument(
      context: context,
      shellProvider: shellProvider,
      layers: layers,
      preferences: preferences,
    );
    return;
  }

  try {
    final PlatformFile? result = await FilePicker.pickFile(
      dialogTitle: l10n.fpaintLoadImage,
      // type: FileType.custom,
      // allowedExtensions: supportedImageFileExtensions,
      windowsOptions: const WindowsOptions(lockParentWindow: true),
      linuxOptions: const LinuxOptions(lockParentWindow: true),
    );

    if (result == null) {
      return;
    }

    if (kIsWeb) {
      final Uint8List bytes = await result.readAsBytes();
      final String fileName = result.name; // Get filename for naming the layer
      final String extension = fileExtensionOf(fileName);
      final ImportFileFormat? format = ImportFileFormat.fromExtension(extension);
      if (format == null) {
        showImportError(l10n.fileFormatNotSupported(extension));
        return;
      }
      final bool loaded = await readDocument(
        layers: layers,
        bytes: bytes,
        format: format,
        fileName: fileName,
        l10n: l10n,
      );
      if (loaded) {
        // Web has no file paths, so there is no recent-files entry to add and
        // [openDocument] does not apply.
        layers.clearHasChanged();
        shellProvider.requestCanvasFit();
      }
    } else {
      final String path = result.path!;
      if (!context.mounted) {
        return;
      }
      await openDocument(
        context: context,
        shellProvider: shellProvider,
        layers: layers,
        preferences: preferences,
        path: path,
      );
    }
  } catch (e) {
    // Handle any errors that occur during file picking/loading
    _log.severe('Error opening file', e);
  }
}

/// Picks a document in place (iOS) and opens it.
///
/// The `file_picker` plugin imports a private copy of the picked file, so
/// saving would never reach the original in iCloud Drive, Synology Drive or
/// any other File Provider. Opening in place keeps the original path, and its
/// bookmark lets Save write back to it.
Future<void> _openInPlaceDocument({
  required BuildContext context,
  required ShellProvider shellProvider,
  required LayersProvider layers,
  required AppPreferences preferences,
}) async {
  try {
    final InPlaceDocument? document = await SecurityScopedFileService.pickDocumentInPlace();
    if (document == null || !context.mounted) {
      return;
    }
    await openDocument(
      context: context,
      shellProvider: shellProvider,
      layers: layers,
      preferences: preferences,
      path: document.path,
      bookmark: document.bookmark,
    );
  } catch (e) {
    _log.severe('Error opening file in place', e);
  }
}

/// Opens the document at [path], replacing the current one, and finishes the
/// open only when it actually loaded. Completes with whether it did.
///
/// The one path-based open every flow shares (picker, in-place, drop, recent
/// files, the operating system). Finishing a failed open would point the
/// untouched old document at [path] and mark it clean, so the next Save would
/// overwrite that file with it.
///
/// A security-scoped [bookmark] grants access to the file while it is read and
/// is kept with the recent-files entry, so Save can write back. Performs no
/// discard confirmation: callers ask first.
Future<bool> openDocument({
  required BuildContext context,
  required ShellProvider shellProvider,
  required LayersProvider layers,
  required AppPreferences preferences,
  required String path,
  String? bookmark,
}) async {
  final bool loaded = await SecurityScopedFileService.withResolvedBookmark<bool>(
    bookmarkBase64: bookmark,
    fallbackPath: path,
    action: (String resolvedPath) => openFileFromPath(
      context: context,
      layers: layers,
      path: resolvedPath,
      preferences: preferences,
    ),
  );
  if (loaded) {
    await finishDocumentOpen(
      shellProvider: shellProvider,
      layers: layers,
      preferences: preferences,
      path: path,
      bookmark: bookmark,
    );
  }
  return loaded;
}

/// Completes opening the document at [path]: records it as the loaded file,
/// marks the canvas clean, fits it to the view and adds it to the recent files
/// (keeping [bookmark] when the document was opened through one).
///
/// Call it only after the document loaded; [openDocument] does both.
Future<void> finishDocumentOpen({
  required ShellProvider shellProvider,
  required LayersProvider layers,
  required AppPreferences preferences,
  required String path,
  String? bookmark,
}) async {
  shellProvider.loadedFileName = path;
  layers.clearHasChanged();
  shellProvider.requestCanvasFit();
  await preferences.addRecentFile(path, bookmark: bookmark);
}

/// Opens a file from the specified file path.
///
/// This function takes a file path as input and performs the necessary
/// operations to open the file. It provides feedback when unsupported file types
/// are encountered.
///
/// Parameters:
/// - `layers`: The LayersProvider to load the file into
/// - `path`: A string representing the path to the file to be opened.
///
/// Returns:
/// - A `Future<bool>` that completes with true if the file was successfully opened,
///   or false if the file type is not supported.
Future<bool> openFileFromPath({
  required BuildContext context,
  required LayersProvider layers,
  required String path,
  AppPreferences? preferences,
}) async {
  if (!context.mounted) {
    return false;
  }

  // Capture localization up front so the rest of the flow never touches the
  // BuildContext across the await points below.
  final AppLocalizations l10n = context.l10n;
  final String extension = fileExtensionOf(path);

  final ImportFileFormat? format = ImportFileFormat.fromExtension(extension);
  if (format == null) {
    // Show unsupported format message
    showImportError(l10n.fileFormatNotSupported(extension));
    return false;
  }

  final Uint8List? bytes = await _readFileBytes(path, l10n);
  if (bytes == null) {
    return false;
  }
  final bool loaded = await readDocument(
    layers: layers,
    bytes: bytes,
    format: format,
    fileName: fileNameOf(path),
    l10n: l10n,
  );
  // Layered formats embed (or lack) their own selection; flat formats fall
  // back to the per-path preference.
  if (!format.supportsLayers) {
    _restoreFlatLayerSelection(preferences, layers, path, loaded: loaded);
  }
  return loaded;
}

/// Reads [path]'s bytes, reporting a read failure and returning null.
Future<Uint8List?> _readFileBytes(String path, AppLocalizations l10n) async {
  try {
    return await localFileSystem.readBytes(path);
  } catch (e) {
    showImportError(l10n.errorReadingFile(e.toString()));
    return null;
  }
}

/// Restores the remembered selection for a flat (non-layered) file.
///
/// Flat formats cannot embed the selected layer, so it is looked up from
/// [preferences] by path. The index is applied only when it is still within the
/// current layer range (flat files typically reload as a single base layer).
/// No-op when the load failed or no preference is available.
void _restoreFlatLayerSelection(
  AppPreferences? preferences,
  LayersProvider layers,
  String path, {
  required bool loaded,
}) {
  if (!loaded || preferences == null) {
    return;
  }
  final int? index = preferences.lastSelectedLayerFor(path);
  if (index != null && layers.isIndexInRange(index)) {
    layers.selectedLayerIndex = index;
  }
}

/// Every file extension the app can open.
final List<String> supportedImageFileExtensions = ImportFileFormat.allExtensions;

/// Checks if the given file extension is supported.
///
/// This function takes a file extension as input and determines whether
/// it is supported by the application.
///
/// [extension] The file extension to check (e.g., "jpg", "png").
///
/// Returns `true` if the file extension is supported, otherwise `false`.
bool isFileExtensionSupported(String extension) {
  return supportedImageFileExtensions.contains(extension.toLowerCase());
}

/// The result chosen by the user when dropping a file onto a canvas that
/// already contains content.
enum DropFileAction {
  /// Open the file, replacing the current content.
  open,

  /// Add the file as a new layer on top of the existing content.
  addLayer,

  /// Show the file in the reference window, leaving the document alone.
  reference,
}

/// Handles a file dropped onto the canvas from the desktop.
///
/// When the canvas has no meaningful content the file is opened directly.
/// Otherwise a dialog asks the user whether to open the file (replacing the
/// current content) or to add it as a new layer.
Future<void> onFileDropped({
  required BuildContext context,
  required String path,
}) async {
  final LayersProvider layers = LayersProvider.of(context);
  final ShellProvider shellProvider = ShellProvider.of(context);
  final AppPreferences preferences = AppPreferences.of(context);

  final String extension = fileExtensionOf(path);
  if (!isFileExtensionSupported(extension)) {
    showImportError(context.l10n.fileFormatNotSupported(extension));
    return;
  }

  final bool canvasHasContent = layers.list.any(
    (LayerProvider layer) => layer.actionStack.isNotEmpty,
  );

  if (canvasHasContent) {
    final DropFileAction? action = await showAppDialog<DropFileAction>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppLocalizations l10n = dialogContext.l10n;
        return AppDialog(
          title: l10n.dropFileTitle,
          content: AppText(l10n.dropFilePrompt),
          actions: <Widget>[
            AppRowSecondaryButton(
              onPressed: () => Navigator.pop(dialogContext),
              text: l10n.cancel,
            ),
            AppRowSecondaryButton(
              onPressed: () => Navigator.pop(dialogContext, DropFileAction.addLayer),
              text: l10n.dropFileAddLayer,
            ),
            AppRowSecondaryButton(
              onPressed: () => Navigator.pop(dialogContext, DropFileAction.reference),
              text: l10n.dropFileReference,
            ),
            AppRowPrimaryButton(
              onPressed: () => Navigator.pop(dialogContext, DropFileAction.open),
              text: l10n.dropFileOpen,
            ),
          ],
        );
      },
    );

    if (action == null || !context.mounted) {
      return;
    }

    if (action == DropFileAction.addLayer) {
      await addFileAsLayer(
        context: context,
        layers: layers,
        path: path,
      );
      return;
    }

    if (action == DropFileAction.reference) {
      final AppProvider app = AppProvider.of(context);
      final ui.Image? picture = await _flattenedFile(path: path, l10n: context.l10n);
      if (picture != null) {
        await app.referenceWindow.show(picture);
      }
      return;
    }
  }

  // Open the file, replacing the current content.
  if (context.mounted) {
    await openDocument(
      context: context,
      shellProvider: shellProvider,
      layers: layers,
      preferences: preferences,
      path: path,
    );
  }
}

/// Decodes the file at [path] in any openable format and adds it, flattened,
/// as a new layer on top of the current layer stack.
Future<void> addFileAsLayer({
  required BuildContext context,
  required LayersProvider layers,
  required String path,
}) async {
  final ui.Image? flattened = await _flattenedFile(path: path, l10n: context.l10n);
  if (flattened != null) {
    addImageAsTopLayer(layers, flattened, fileNameOf(path));
    layers.update();
  }
}

/// The file at [path] as one picture; see [decodeFlattenedPicture].
Future<ui.Image?> _flattenedFile({required String path, required AppLocalizations l10n}) async {
  final Uint8List? bytes = await _readFileBytes(path, l10n);
  return bytes == null ? null : decodeFlattenedPicture(bytes: bytes, fileName: fileNameOf(path), l10n: l10n);
}
