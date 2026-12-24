/// Embeds the fPaint editor in a Flutter app.
///
/// Place [MainScreen] inside the providers it reads ([AppProvider],
/// [LayersProvider], [ShellProvider], [UndoProvider] and [AppPreferences]),
/// with [AppLocalizations] among the app's localization delegates, as
/// fPaint's own `lib/main.dart` does: the standalone app is built on this
/// library too. The file helpers open, render and
/// export documents outside the editor.
library;

export 'package:fpaint/files/export_prepare.dart';
export 'package:fpaint/files/file_ora.dart' show readOraFileFromBytes;
export 'package:fpaint/files/import_files.dart';
export 'package:fpaint/helpers/image_helper.dart';
export 'package:fpaint/l10n/app_localizations.dart';
export 'package:fpaint/providers/app_preferences.dart';
export 'package:fpaint/providers/app_provider.dart';
export 'package:fpaint/providers/inherited_provider.dart';
export 'package:fpaint/providers/layers_provider.dart';
export 'package:fpaint/providers/shell_provider.dart';
export 'package:fpaint/providers/undo_provider.dart';
export 'package:fpaint/views/main_screen.dart';
export 'package:fpaint/widgets/shortcuts.dart';
