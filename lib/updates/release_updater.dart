import 'package:fpaint/updates/app_release.dart';

/// Finds fPaint's latest release and installs it over the running app.
///
/// [AppUpdateController] depends on this interface rather than on the
/// desktop `AppUpdater`, which needs `dart:io`, so the controller (and the
/// editor showing its button) also builds for the web, WebAssembly included.
abstract interface class ReleaseUpdater {
  /// The latest release, or null when it has no build of this operating system.
  Future<AppRelease?> latestRelease();

  /// Downloads [release]'s build, unpacks it, then starts the replacer; the
  /// app must quit for the replacer to go on.
  Future<void> stage(AppRelease release);
}
