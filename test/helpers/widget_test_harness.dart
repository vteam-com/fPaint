import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/editor_scopes.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/main_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loaded preferences over empty mocked shared-preferences storage.
Future<AppPreferences> createTestPreferences() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final AppPreferences preferences = AppPreferences();
  await preferences.getPref();
  return preferences;
}

Widget buildLocalizedTestApp({
  required Widget home,
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

Widget buildLocalizedScaffoldTestApp({
  required Widget Function(BuildContext context) bodyBuilder,
  MediaQueryData? mediaQueryData,
}) {
  return buildLocalizedTestApp(
    home: Scaffold(
      body: Builder(
        builder: (BuildContext context) {
          final Widget body = bodyBuilder(context);
          if (mediaQueryData == null) {
            return body;
          }
          return MediaQuery(
            data: mediaQueryData,
            child: body,
          );
        },
      ),
    ),
  );
}

/// A full-screen [MainView] inside the editor scopes: the harness the canvas
/// widget tests (pen eraser, pressure, quick menu, brush size) pump.
Widget buildMainViewHarness({
  required AppPreferences preferences,
  required AppProvider appProvider,
  required ShellProvider shellProvider,
}) {
  return provideEditorControllerScopes(
    shell: shellProvider,
    preferences: preferences,
    app: appProvider,
    layers: appProvider.layers,
    child: buildLocalizedTestApp(
      home: const Scaffold(body: SizedBox.expand(child: MainView())),
    ),
  );
}
