import 'dart:io';

import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/updates/app_updater.dart';
import 'package:fpaint/updates/release_updater.dart';
import 'package:http/http.dart' as http;

/// The updater of the running operating system and executable, or null where
/// fPaint does not update itself.
ReleaseUpdater? createPlatformUpdater() {
  return AppUpdater.forOperatingSystem(
    Platform.operatingSystem,
    client: http.Client(),
    executable: Platform.resolvedExecutable,
    processId: pid,
  );
}

/// Quits the app, so the staged replacer can swap the new build in.
void exitApp() => exit(AppMath.zero);
