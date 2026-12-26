import 'package:fpaint/fpaint.dart';
import 'package:material_ui/material_ui.dart';

/// Embeds the fPaint editor in a host Flutter app, using only the public
/// `package:fpaint/fpaint.dart` library.
///
/// From the package root, run it with `flutter run -t example/main.dart`.
/// The standalone fPaint app is `lib/main.dart`, run with plain
/// `flutter run`; it is built on the same library.
void main() => runApp(const HostApp());

/// A host app whose home screen is the fPaint editor.
class HostApp extends StatefulWidget {
  /// Creates the host app.
  const HostApp({super.key});

  @override
  State<HostApp> createState() => _HostAppState();
}

class _HostAppState extends State<HostApp> {
  final AppPreferences _preferences = AppPreferences();
  final ShellProvider _shell = ShellProvider();
  final UndoProvider _undo = UndoProvider();
  late final LayersProvider _layers = LayersProvider(undoProvider: _undo);
  late final AppProvider _app = AppProvider(
    preferences: _preferences,
    layersProvider: _layers,
  );

  @override
  void dispose() {
    _app.dispose();
    _layers.dispose();
    _undo.dispose();
    _shell.dispose();
    _preferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: provideEditorControllerScopes(
        shell: _shell,
        preferences: _preferences,
        app: _app,
        layers: _layers,
        undo: _undo,
        child: const MainScreen(),
      ),
    );
  }
}
