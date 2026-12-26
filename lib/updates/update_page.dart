import 'package:flutter/foundation.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/updates/app_update_constants.dart';

/// Where a build that does not update itself gets its newer versions: the
/// store it came from on mobile, GitHub's latest release on desktop.
///
/// Null on the web, which always serves the latest version.
Uri? updatePageFor(TargetPlatform platform, {bool isWeb = kIsWeb}) {
  if (isWeb) {
    return null;
  }
  return Uri.parse(
    switch (platform) {
      TargetPlatform.iOS => AppConfig.appStoreUrl,
      TargetPlatform.android => AppConfig.googlePlayUrl,
      _ => AppUpdates.latestReleasePage,
    },
  );
}
