import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/files/draft_recovery_encoder.dart';
import 'package:fpaint/files/quit_confirmation.dart';
import 'package:fpaint/fpaint.dart';
import 'package:fpaint/helpers/app_font_loader.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/helpers/trackpad_pressure.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/menu_model.dart';
import 'package:fpaint/pages/platforms_page.dart';
import 'package:fpaint/pages/settings_page.dart';
import 'package:fpaint/panels/side_panel/menu.dart';
import 'package:fpaint/providers/security_scoped_file_service.dart';
import 'package:fpaint/recovery/draft_recovery_controller.dart';
import 'package:fpaint/updates/app_update_controller.dart';
import 'package:fpaint/welcome/welcome_controller.dart';
import 'package:fpaint/widgets/confirm_discard_dialog.dart';
import 'package:fpaint/widgets/inherited_scope.dart';
import 'package:fpaint/widgets/material_free.dart';

const String _clearPendingFileMethod = 'clearPendingFile';
const String _editChannelName = 'com.vteam.fpaint/edit';
const String _editRedoMethod = 'redo';
const String _editUndoMethod = 'undo';
const String _fileChannelName = 'com.vteam.fpaint/file';
const String _fileOpenedMethod = 'fileOpened';
const String _fileUrlPrefix = 'file://';
const String _getPendingFileMethod = 'getPendingFile';
const String _menuChannelName = 'com.vteam.fpaint/menu';
const MethodChannel _editChannel = MethodChannel(_editChannelName);
const MethodChannel _fileChannel = MethodChannel(_fileChannelName);
const MethodChannel _menuChannel = MethodChannel(_menuChannelName);

/// The global instance of the [MyApp] widget.
///
/// This variable is initialized in the [main] function and used to access the app's providers.
late MyApp mainApp;

final List<String> _queuedPlatformFilePaths = <String>[];
bool _isOpeningPlatformFile = false;
bool _isProcessingQueuedPlatformFile = false;
bool _platformFileHandlingReady = false;

/// Queues a file the platform asked the app to open (Finder, Explorer, share
/// sheet), so several files opened at once are processed one at a time.
///
/// A path already waiting is not queued again: at launch the same file can
/// arrive both as a `fileOpened` call and as the pending file.
void queuePlatformFileForProcessing(String filePath) {
  if (_queuedPlatformFilePaths.contains(filePath)) {
    return;
  }
  _queuedPlatformFilePaths.add(filePath);
}

/// Removes and returns the oldest queued platform file path, or null when the
/// queue is empty.
String? dequeueQueuedPlatformFile() {
  if (_queuedPlatformFilePaths.isEmpty) {
    return null;
  }

  return _queuedPlatformFilePaths.removeAt(0);
}

/// The main function is the entry point of the Flutter application.
///
/// It initializes the Flutter widgets, sets up the system UI mode,
/// handles file opening events, and runs the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initLogging();
  await registerAppFont();

  mainApp = MyApp();
  await mainApp.draftRecoveryController.initialize();

  // Platform channel for file opening.
  _fileChannel.setMethodCallHandler((MethodCall call) async {
    if (call.method == _fileOpenedMethod) {
      final String filePath = _normalizePlatformFilePath(call.arguments as String);
      await _queueOrHandlePlatformFile(filePath);
      return null;
    }

    if (call.method == quitRequestedMethod) {
      return confirmQuitWithUnsavedChanges(
        layers: mainApp.appProvider.layers,
        context: mainApp.navigatorKey.currentContext,
      );
    }

    return null;
  });
  _editChannel.setMethodCallHandler(handlePlatformEditMethodCall);
  _menuChannel.setMethodCallHandler(handlePlatformMenuMethodCall);
  TrackpadPressure.instance.listen();

  runApp(mainApp);
  mainApp.appUpdateController.start();

  // After the app is running, check for a file that was pending at launch.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    String? pendingFile;

    try {
      pendingFile = await _fileChannel.invokeMethod<String>(_getPendingFileMethod);
    } on MissingPluginException {
      pendingFile = null;
    } on PlatformException {
      pendingFile = null;
    }

    final String? startupFilePath = pendingFile == null ? null : _normalizePlatformFilePath(pendingFile);

    if (startupFilePath != null && startupFilePath.isNotEmpty) {
      queuePlatformFileForProcessing(startupFilePath);
    }

    _platformFileHandlingReady = true;

    if (_queuedPlatformFilePaths.isEmpty) {
      await mainApp.draftRecoveryController.restoreDraftIfAvailable(
        appProvider: mainApp.appProvider,
      );
      // A file can arrive while the draft is checked: it takes the canvas, and
      // the welcome waits for a launch that starts empty.
      if (!_isOpeningPlatformFile && _queuedPlatformFilePaths.isEmpty) {
        mainApp.welcomeController.start();
      }
    }

    _scheduleQueuedPlatformFileHandling();
  });
}

Future<void> _queueOrHandlePlatformFile(String filePath) async {
  if (_platformFileHandlingReady == false || mainApp.navigatorKey.currentContext == null) {
    queuePlatformFileForProcessing(filePath);
    _scheduleQueuedPlatformFileHandling();
    return;
  }

  await _consumePlatformFile(filePath);
}

/// Schedules queued platform file handling for the next frame.
///
/// This defers file processing until the navigator context exists and ensures
/// only one queued file is being processed at a time.
void _scheduleQueuedPlatformFileHandling() {
  if (_queuedPlatformFilePaths.isEmpty || _isProcessingQueuedPlatformFile) {
    return;
  }

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (_queuedPlatformFilePaths.isEmpty || _isProcessingQueuedPlatformFile) {
      return;
    }

    if (_platformFileHandlingReady == false || mainApp.navigatorKey.currentContext == null) {
      _scheduleQueuedPlatformFileHandling();
      return;
    }

    final String? filePath = dequeueQueuedPlatformFile();
    if (filePath == null) {
      return;
    }
    _isProcessingQueuedPlatformFile = true;

    try {
      await _consumePlatformFile(filePath);
    } finally {
      _isProcessingQueuedPlatformFile = false;
      if (_queuedPlatformFilePaths.isNotEmpty) {
        _scheduleQueuedPlatformFileHandling();
      }
    }
  });
}

/// Processes a platform-provided file path and clears the native pending state.
///
/// This keeps the Flutter and native sides in sync so repeated launches do not
/// reuse a path that has already been handled.
Future<void> _consumePlatformFile(String filePath) async {
  _isOpeningPlatformFile = true;
  try {
    await _handleFileOpened(filePath);
  } finally {
    _isOpeningPlatformFile = false;
    await _clearPendingPlatformFile();
  }
}

Future<void> _clearPendingPlatformFile() async {
  try {
    await _fileChannel.invokeMethod<void>(_clearPendingFileMethod);
  } on MissingPluginException {
    return;
  } on PlatformException {
    return;
  }
}

/// Handles native platform edit commands that need to trigger Flutter actions.
@visibleForTesting
Future<void> handlePlatformEditMethodCall(MethodCall call) async {
  switch (call.method) {
    case _editUndoMethod:
      await mainApp.appProvider.undoAction();
      return;
    case _editRedoMethod:
      await mainApp.appProvider.redoAction();
      return;
    default:
      throw MissingPluginException('Unhandled edit command: ${call.method}');
  }
}

/// Runs the [MainMenuCommand] a native menu item names (the macOS menu bar).
///
/// Does nothing while a dialog, sheet or page covers the editor: the native
/// menu stays reachable then, and would stack a second one over it.
@visibleForTesting
Future<void> handlePlatformMenuMethodCall(MethodCall call) async {
  final MainMenuCommand? command = MainMenuCommand.values.asNameMap()[call.method];
  if (command == null) {
    throw MissingPluginException('Unhandled menu command: ${call.method}');
  }
  final BuildContext? context = mainApp.navigatorKey.currentContext;
  if (context == null || Navigator.canPop(context)) {
    return;
  }
  await runMainMenuCommand(context, command);
}

/// Converts a platform-supplied file URL into a local file path when needed.
///
/// Finder and other macOS entry points may send a `file://` URL instead of a
/// plain path, so this normalizes both representations for the file loaders.
String _normalizePlatformFilePath(String filePathOrUrl) {
  if (filePathOrUrl.startsWith(_fileUrlPrefix) == false) {
    return filePathOrUrl;
  }

  try {
    return Uri.parse(filePathOrUrl).toFilePath();
  } on FormatException {
    return filePathOrUrl;
  }
}

/// Handles a file opened from the platform (e.g. double-click in Finder).
Future<void> _handleFileOpened(String filePath) async {
  // Check if there are unsaved changes before clearing
  if (mainApp.appProvider.layers.hasChanged) {
    final BuildContext promptContext = mainApp.navigatorKey.currentContext!;
    final AppLocalizations l10n = promptContext.l10n;
    final bool shouldProceed = await confirmDestructiveAction(
      context: promptContext,
      title: l10n.unsavedChanges,
      message: l10n.unsavedChangesDiscardAndOpenPrompt,
      confirmLabel: l10n.discardAndOpen,
    );

    if (!shouldProceed) {
      return;
    }
  }

  // An iOS document opened in place from the Files app comes with a bookmark;
  // opening through it grants access, and keeping it lets Save write back.
  final String? bookmark = await SecurityScopedFileService.openedFileBookmark(filePath);
  final BuildContext context = mainApp.navigatorKey.currentContext!;
  final AppPreferences preferences = mainApp.appPreferences;
  final LayersProvider layers = mainApp.appProvider.layers;
  // The reader replaces the document itself, so a failed open leaves the
  // current one in place, as the other open paths do.
  final bool success = await SecurityScopedFileService.withResolvedBookmark<bool>(
    bookmarkBase64: bookmark,
    fallbackPath: filePath,
    action: (String resolvedPath) => openFileFromPath(
      context: context,
      layers: layers,
      path: resolvedPath,
      preferences: preferences,
    ),
  );

  // Same finish as every other open: file name, clean state, canvas fit and
  // the recent-files entry.
  if (success) {
    await finishDocumentOpen(
      shellProvider: mainApp.shellProvider,
      layers: layers,
      preferences: preferences,
      path: filePath,
      bookmark: bookmark,
    );
  }
}

/// The main entry point for the Flutter Paint App.
///
/// This class sets up the app's theme, keyboard shortcuts, and actions for undo, redo, and saving the file.
/// The [MainScreen] widget is the root of the app's UI.
class MyApp extends StatelessWidget {
  /// Creates a [MyApp] widget.
  MyApp({super.key});

  /// Provides application preferences and persisted UI settings.
  final AppPreferences appPreferences = AppPreferences();

  /// Provides application-level functionalities and states.
  late final AppProvider appProvider = AppProvider(
    preferences: appPreferences,
    layersProvider: layersProvider,
  );

  /// Finds and installs newer desktop releases; inert outside published builds.
  final AppUpdateController appUpdateController = AppUpdateController.forThisBuild();

  /// Manages autosave snapshots and startup draft recovery.
  late final DraftRecoveryController draftRecoveryController = DraftRecoveryController(
    preferences: appPreferences,
    layers: layersProvider,
    shellProvider: shellProvider,
    encoder: createRecoveryDraft,
    restorer: restoreRecoveryDraft,
  );

  /// Provides functionalities and states for managing layers.
  late final LayersProvider layersProvider = LayersProvider(undoProvider: undoProvider);

  /// Global navigator key to access context from outside of the widget tree
  final GlobalKey<NavigatorState> navigatorKey = appSnackBarNavigatorKey;

  /// Provides shell-level functionalities and states.
  final ShellProvider shellProvider = ShellProvider();

  /// Provides functionalities for undo and redo operations.
  final UndoProvider undoProvider = UndoProvider();

  /// Greets new users with a painting that makes itself on the empty canvas.
  late final WelcomeController welcomeController = WelcomeController(
    layers: layersProvider,
    shell: shellProvider,
    preferences: appPreferences,
  );
  @override
  Widget build(BuildContext context) {
    return InheritedScope<DraftRecoveryController>(
      controller: draftRecoveryController,
      child: InheritedControllerScope<AppUpdateController>(
        controller: appUpdateController,
        child: InheritedControllerScope<WelcomeController>(
          controller: welcomeController,
          child: provideEditorControllerScopes(
            shell: shellProvider,
            preferences: appPreferences,
            app: appProvider,
            layers: layersProvider,
            undo: undoProvider,
            // Only the locale is read here: listening to AppProvider too
            // rebuilt the whole app shell on every editor notification.
            child: ListenableBuilder(
              listenable: appPreferences,
              builder: (BuildContext _, Widget? _) {
                return RepaintBoundary(
                  key: Keys.appScreenshotBoundary,
                  child: WidgetsApp(
                    debugShowCheckedModeBanner: false,
                    navigatorKey: navigatorKey,
                    title: appName,
                    color: AppColors.primary,
                    pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) {
                      return PageRouteBuilder<T>(
                        settings: settings,
                        pageBuilder: (
                          BuildContext context,
                          Animation<double> _,
                          Animation<double> _,
                        ) => builder(context),
                      );
                    },
                    localizationsDelegates: AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    locale: appPreferences.preferredLocale,
                    localeResolutionCallback: (Locale? locale, Iterable<Locale> supportedLocales) {
                      if (locale == null) {
                        return const Locale('en');
                      }

                      for (final Locale supportedLocale in supportedLocales) {
                        if (supportedLocale.languageCode == locale.languageCode) {
                          return supportedLocale;
                        }
                      }

                      return const Locale('en');
                    },
                    routes: <String, WidgetBuilder>{
                      '/': (BuildContext context) => shortCutsForMainApp(
                        context,
                        shellProvider,
                        appProvider,
                        const MainScreen(),
                        onSave: () => runMainMenuCommand(context, MainMenuCommand.save),
                        onOpen: () => runMainMenuCommand(context, MainMenuCommand.openFile),
                        onNewFromClipboard: () => newDocumentFromClipboardGuarded(
                          context,
                          appProvider: appProvider,
                          shellProvider: shellProvider,
                        ),
                      ),
                      '/settings': (_) => const SettingsPage(),
                      '/platforms': (_) => const PlatformsPage(),
                    },
                    // Control density comes from the editor scopes above
                    // WidgetsApp, so pages, dialogs, and popups follow it too.
                    builder: (BuildContext _, Widget? child) => DefaultTextStyle(
                      style: const TextStyle(fontFamily: appFontFamily),
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
