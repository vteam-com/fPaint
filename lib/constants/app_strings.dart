/// The application display name.
const String appName = 'fPaint';

/// Flutter package that bundles the app's images, icons and fonts.
const String appAssetsPackage = 'fpaint';

/// Path of the app logo image inside [appAssetsPackage].
const String appLogoAssetPath = 'assets/app_icon.png';

/// Default font family used throughout the app.
///
/// Inter is an open-source sans-serif designed for screens, visually close to
/// Apple San Francisco. Licensed under the SIL Open Font License 1.1
/// (lib/assets/fonts/OFL.txt). The same name works standalone and embedded:
/// see registerAppFont in lib/helpers/app_font_loader.dart.
const String appFontFamily = 'packages/$appAssetsPackage/Inter';

/// Barrier label used by [showGeneralDialog] overlays to dismiss on tap outside.
const String barrierLabelDismiss = 'Dismiss';

/// Non-user-facing key prefix for identifying SVG icons in widget tests.
const String appIconKeyPrefix = 'app_icon_';
