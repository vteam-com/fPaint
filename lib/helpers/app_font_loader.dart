import 'package:flutter/services.dart';
import 'package:fpaint/constants/app_strings.dart';

/// The Inter faces fPaint bundles, as paths inside [appAssetsPackage].
///
/// All four are registered, not just Regular: a [FontLoader] family only
/// resolves the weights it was given, so bold text against a Regular-only
/// family silently falls back to another font.
const List<String> appFontAssetPaths = <String>[
  'assets/fonts/Inter-Regular.otf',
  'assets/fonts/Inter-Medium.otf',
  'assets/fonts/Inter-SemiBold.otf',
  'assets/fonts/Inter-Bold.otf',
];

/// Registers [appFontFamily] from the font files fPaint bundles.
///
/// Flutter names the pubspec's `Inter` family `packages/fpaint/Inter` when
/// fPaint is a dependency of another app, but plain `Inter` when fPaint is the
/// app itself. fPaint's own `main()` and the test harness call this so the one
/// [appFontFamily] name resolves in both cases; an app embedding fPaint needs
/// nothing. The font files have the same asset keys either way.
Future<void> registerAppFont([AssetBundle? bundle]) async {
  final AssetBundle source = bundle ?? rootBundle;
  final FontLoader loader = FontLoader(appFontFamily);
  for (final String path in appFontAssetPaths) {
    loader.addFont(source.load('packages/$appAssetsPackage/$path'));
  }
  await loader.load();
}
