/// The fPaint raster editor, as a library for Flutter apps.
///
/// fPaint ships two ways from one codebase: as this `fpaint` package on
/// pub.dev, which embeds the editor in another Flutter app, and as the
/// standalone fPaint app for Android, iOS, macOS, Windows, Linux and Web. The
/// standalone app (`lib/main.dart`) is built on this library too, so an
/// embedding app gets the same editor.
///
/// To embed it, create the editor's controllers, wrap [MainScreen] in their
/// scopes with [provideEditorControllerScopes], and add [AppLocalizations] to
/// the app's localization delegates:
///
/// ```dart
/// final AppPreferences preferences = AppPreferences();
/// final UndoProvider undo = UndoProvider();
/// final LayersProvider layers = LayersProvider(undoProvider: undo);
///
/// MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: provideEditorControllerScopes(
///     shell: ShellProvider(),
///     preferences: preferences,
///     app: AppProvider(preferences: preferences, layersProvider: layers),
///     layers: layers,
///     undo: undo,
///     child: const MainScreen(),
///   ),
/// );
/// ```
///
/// The editor's icons, images and Inter font come with the package; the app
/// declares nothing. [shortCutsForMainApp] adds the editor's keyboard
/// shortcuts. The file helpers open, render and export documents outside the
/// editor. Opening files from the operating system, draft recovery, desktop
/// auto-update and the Settings and Platforms pages belong to the standalone
/// app and are not part of this library.
library;

export 'package:fpaint/files/export_prepare.dart';
export 'package:fpaint/files/file_ora.dart' show readOraFileFromBytes;
export 'package:fpaint/files/import_file_format.dart' show ImportFileFormat;
export 'package:fpaint/helpers/image_helper.dart' hide clearSessionClipboardImage;
export 'package:fpaint/l10n/app_localizations.dart';
export 'package:fpaint/providers/app_preferences.dart';
export 'package:fpaint/providers/app_provider.dart';
export 'package:fpaint/providers/editor_scopes.dart' show provideEditorControllerScopes;
export 'package:fpaint/providers/inherited_provider.dart';
export 'package:fpaint/providers/layers_provider.dart';
export 'package:fpaint/providers/shell_provider.dart';
export 'package:fpaint/providers/undo_provider.dart';
export 'package:fpaint/views/main_screen.dart';
export 'package:fpaint/widgets/shortcuts.dart';
export 'package:fpaint/workflows/import_files.dart' hide openDocument;
