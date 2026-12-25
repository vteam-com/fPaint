import 'package:fpaint/updates/release_updater.dart';

/// Returns null: the web build never updates itself; the browser always loads
/// the deployed version.
ReleaseUpdater? createPlatformUpdater() => null;

/// Does nothing: a web page can't quit, and the web build never installs an
/// update.
void exitApp() {}
