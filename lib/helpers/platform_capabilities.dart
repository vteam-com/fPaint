import 'package:flutter/foundation.dart';

/// Whether the app runs on a desktop operating system, in a browser included:
/// a keyboard and a mouse or trackpad are at hand.
bool get isDesktopPlatform => switch (defaultTargetPlatform) {
  TargetPlatform.linux || TargetPlatform.macOS || TargetPlatform.windows => true,
  TargetPlatform.android || TargetPlatform.fuchsia || TargetPlatform.iOS => false,
};

/// Whether [platform] can have a touchscreen for multi-finger tap gestures.
///
/// Macs have none: a trackpad never reports finger touches to apps (its
/// two-finger tap arrives as a right-click, which opens the quick menu). The
/// web build may run on a tablet, so it always qualifies.
bool supportsFingerTapGesturesFor(TargetPlatform platform, {bool isWeb = kIsWeb}) {
  return isWeb || platform != TargetPlatform.macOS;
}

/// Whether this platform supports multi-finger tap gestures (see
/// [supportsFingerTapGesturesFor]).
bool get supportsFingerTapGestures => supportsFingerTapGesturesFor(defaultTargetPlatform);
