import 'package:fpaint/constants/constants.dart';
import 'package:path/path.dart' as p;

/// Path context that accepts both `/` and `\` as separators, whatever the host
/// platform, so a Windows path pasted on macOS (or a recent-file entry synced
/// across platforms) still splits correctly.
final p.Context _anySeparatorPath = p.windows;
const String _tiffExportExtension = '.${FileExtensions.tif}';

/// Base name used for exported files, before the format extension.
const String exportBaseFileName = 'image';

/// Default filename used when exporting layered TIFF files.
const String defaultTiffExportFileName = '$exportBaseFileName$_tiffExportExtension';

/// Ensures TIFF exports always use the canonical `.tif` suffix.
String normalizeTiffExportFileName(String fileNameOrPath) {
  if (fileNameOrPath.isEmpty) {
    return defaultTiffExportFileName;
  }
  return '${_anySeparatorPath.withoutExtension(fileNameOrPath)}$_tiffExportExtension';
}

/// Returns the lower-case extension of [fileNameOrPath], without the dot.
///
/// Returns an empty string when the last path segment has no extension (or
/// ends with a dot), so a dot in a parent directory name is never mistaken for
/// one.
String fileExtensionOf(String fileNameOrPath) {
  final String extension = _anySeparatorPath.extension(fileNameOrPath);
  if (extension.length <= AppMath.one) {
    return '';
  }
  return extension.substring(AppMath.one).toLowerCase();
}

/// Returns the last segment of [path] (its file name), accepting both `/` and
/// `\` as separators.
String fileNameOf(String path) => _anySeparatorPath.basename(path);
